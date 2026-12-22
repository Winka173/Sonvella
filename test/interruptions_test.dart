import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/audio_backend.dart';
import 'package:sonvella/audio_transport.dart';
import 'package:sonvella/session.dart';

import 'harness.dart';

/// TUNG35-sonvella-01: a missed call or a voice note ended the sleep sound.
void main() {
  group('what the platform reports', () {
    late List<String> log;
    Interruptions rules({required bool ios}) => Interruptions(
      ios: ios,
      lost: ({bool temporary = false}) => log.add(temporary ? 'hold' : 'stop'),
      back: () => log.add('back'),
    );
    AudioInterruptionEvent event(bool begin, AudioInterruptionType type) =>
        AudioInterruptionEvent(begin, type);
    setUp(() => log = []);

    test('Android: a transient loss holds and comes back', () {
      for (final type in [
        AudioInterruptionType.pause,
        AudioInterruptionType.duck,
      ]) {
        log.clear();
        final r = rules(ios: false)..handle(event(true, type));
        expect(r.waiting, isTrue);
        r.handle(event(false, type));
        expect(r.waiting, isFalse);
        expect(log, ['hold', 'back']);
      }
    });

    test('Android: a permanent loss stops, also during a call', () {
      final r = rules(ios: false)
        ..handle(event(true, AudioInterruptionType.pause))
        ..handle(event(true, AudioInterruptionType.unknown))
        ..handle(event(false, AudioInterruptionType.pause));
      expect(log, ['hold', 'stop']);
      expect(r.waiting, isFalse);
    });

    test('iOS: only an end with shouldResume comes back', () {
      rules(ios: true)
        ..handle(event(true, AudioInterruptionType.unknown))
        ..handle(event(false, AudioInterruptionType.pause));
      expect(log, ['hold', 'back']);
      log.clear();
      rules(ios: true)
        ..handle(event(true, AudioInterruptionType.unknown))
        ..handle(event(false, AudioInterruptionType.unknown));
      expect(log, ['hold', 'stop']);
      log.clear();
      // An end without a beginning is not ours.
      rules(ios: true).handle(event(false, AudioInterruptionType.pause));
      expect(log, isEmpty);
    });

    test('headphones unplugged during a call: no coming back', () {
      rules(ios: false)
        ..handle(event(true, AudioInterruptionType.pause))
        ..unplugged()
        ..handle(event(false, AudioInterruptionType.pause));
      expect(log, ['hold', 'stop']);
    });
  });

  group('the session', () {
    late FakeAudio audio;
    late ListeningSession session;
    late DateTime now;
    setUp(() async {
      now = DateTime(2026, 12, 22, 23);
      audio = FakeAudio();
      session = ListeningSession(audio, MemoryStore(), now: () => now);
      await session.start();
    });
    tearDown(() => session.dispose());

    test('keeps the audio focus through a call and plays again', () async {
      audio.interrupted!(temporary: true);
      // A second loss (the call is answered) changes nothing.
      audio.interrupted!(temporary: true);
      await pumpEventQueue();
      expect(session.playing, isFalse);
      expect(audio.pauses, [true]);
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isTrue);
    });

    test('an end that overtakes the fade still plays again', () async {
      audio.interrupted!(temporary: true);
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isTrue);
    });

    test('another player stops it and the focus is let go', () async {
      audio.interrupted!(temporary: true);
      await pumpEventQueue();
      audio.interrupted!();
      await pumpEventQueue();
      expect(audio.pauses, [true, false]);
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isFalse);
    });

    test('Pause pressed during the call lasts', () async {
      audio.interrupted!(temporary: true);
      await pumpEventQueue();
      await session.pause();
      expect(audio.pauses, [true, false], reason: 'the focus is let go');
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isFalse);
    });

    test('paused before the call: stays paused', () async {
      await session.pause();
      audio.interrupted!(temporary: true);
      await pumpEventQueue();
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isFalse);
    });

    test('the sleep timer runs on during the call', () async {
      session.setSleep(const Duration(minutes: 10));
      audio.interrupted!(temporary: true);
      await pumpEventQueue();
      now = now.add(const Duration(minutes: 4));
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isTrue);
      expect(session.remaining, const Duration(minutes: 6));

      audio.interrupted!(temporary: true);
      await pumpEventQueue();
      // The time is up before a clock tick ran (a suspended iPhone app).
      now = now.add(const Duration(minutes: 7));
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isFalse);
      expect(session.sleepFinished, isTrue);
      expect(audio.pauses.last, isFalse);
    });

    // TUNG36-sonvella-02: Resume during a call said "Could not play".
    for (final waiting in [true, false]) {
      test(
        'Play during a call plays after it (was playing: $waiting)',
        () async {
          if (waiting) {
            audio.interrupted!(temporary: true);
          } else {
            await session.pause();
          }
          await pumpEventQueue();
          audio.held = true;
          await session.togglePlayback();
          expect(session.issue, isNull);
          expect(session.playing, isFalse);
          expect(session.busy, isFalse);
          expect(session.playPending, isTrue);
          audio.held = false;
          audio.interruptionEnded!();
          await pumpEventQueue();
          expect(session.playing, isTrue);
          expect(session.playPending, isFalse);
          // The next call is a new one: Resume shows again, not Pause.
          audio.interrupted!(temporary: true);
          await pumpEventQueue();
          expect(session.playPending, isFalse);
        },
      );
    }

    test('Play, then Pause during the call: stays paused', () async {
      audio.interrupted!(temporary: true);
      await pumpEventQueue();
      audio.held = true;
      await session.togglePlayback();
      await session.togglePlayback();
      expect(session.waitingToResume, isFalse);
      expect(audio.pauses.last, isFalse, reason: 'the focus is let go');
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isFalse);
    });
  });

  group('asking for the sound', () {
    late List<String> log;
    late bool granted, call;
    setUp(() {
      log = [];
      granted = false;
      call = true;
    });
    (AudioFocus, Interruptions) make({required bool ios, String? error}) {
      final rules = Interruptions(
        ios: ios,
        lost: ({bool temporary = false}) => log.add('lost'),
        back: () => log.add('back'),
      );
      final focus = AudioFocus(
        ios: ios,
        interruptions: rules,
        retry: const Duration(milliseconds: 10),
        inCall: () async => call,
        setActive: (active) async {
          log.add(active ? 'ask' : 'drop');
          if (active && !granted && error != null) {
            throw PlatformException(code: error);
          }
          return granted;
        },
      );
      return (focus, rules);
    }

    Future<void> tick() =>
        Future<void>.delayed(const Duration(milliseconds: 40));
    const held = TypeMatcher<AudioHeld>();
    AudioInterruptionEvent event(bool begin, AudioInterruptionType type) =>
        AudioInterruptionEvent(begin, type);

    test('Android keeps the request that hears the call end', () async {
      final (focus, rules) = make(ios: false);
      rules.handle(event(true, AudioInterruptionType.pause));
      await expectLater(focus.take(), throwsA(held));
      expect(log, ['lost']);
      rules.handle(event(false, AudioInterruptionType.pause));
      expect(log, ['lost', 'back']);
    });

    test('Android: no call, so Play takes the sound at once', () async {
      final (focus, rules) = make(ios: false);
      rules.handle(event(true, AudioInterruptionType.pause));
      call = false;
      granted = true;
      await focus.take();
      expect(log, ['lost', 'drop', 'ask']);
      expect(rules.waiting, isFalse);
    });

    test('Android: refused without a request, asks until it is free', () async {
      final (focus, _) = make(ios: false);
      await expectLater(focus.take(), throwsA(held));
      expect(log, ['ask', 'drop'], reason: 'a refused request is forgotten');
      await tick();
      expect(log, isNot(contains('back')));
      granted = true;
      await tick();
      expect(log.last, 'back');
      expect(log.where((l) => l == 'back'), hasLength(1));
    });

    test('Pause ends the asking', () async {
      final (focus, _) = make(ios: false);
      await expectLater(focus.take(), throwsA(held));
      await focus.release();
      granted = true;
      log.clear();
      await tick();
      expect(log, isEmpty);
    });

    test('iOS: Play in a call needs no shouldResume', () async {
      final (focus, rules) = make(ios: true, error: '561017449');
      rules.handle(event(true, AudioInterruptionType.unknown));
      await expectLater(focus.take(), throwsA(held));
      rules.handle(event(false, AudioInterruptionType.unknown));
      expect(log.last, 'back');
      expect(log, isNot(contains('drop')));
      await focus.release();
    });

    test('iOS: another error is still an error', () async {
      final (focus, _) = make(ios: true, error: '-50');
      await expectLater(focus.take(), throwsA(isA<PlatformException>()));
    });
  });
}
