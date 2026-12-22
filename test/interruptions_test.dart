import 'package:audio_session/audio_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/audio_backend.dart';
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
  });
}
