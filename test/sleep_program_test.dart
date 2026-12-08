import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/audio_transport.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/scene/sleep_moon.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/sleep_program.dart';

import 'harness.dart';

class _Clock {
  DateTime now = DateTime.utc(2026, 12, 8, 22, 0);
}

class _RecordingAudio implements AudioBackend {
  final layers = <int, double>{};
  double master = 1.0;
  bool sheltered = true;
  RainEdition rain = RainEdition.rainfall;
  bool paused = false;

  @override
  Future<void> resume(
    void Function() interrupted, [
    void Function()? interruptionEnded,
  ]) async {
    paused = false;
  }

  @override
  Future<void> pause() async {
    paused = true;
  }

  @override
  void setLayer(int index, double gain) => layers[index] = gain;

  @override
  void setMaster(double gain) => master = gain;

  @override
  void setSheltered(bool value) => sheltered = value;

  @override
  Future<void> useRain(RainEdition edition) async => rain = edition;

  @override
  Duration position(int index) => Duration.zero;

  @override
  Duration duration(int index) => Duration.zero;

  @override
  void seek(int index, Duration position) {}

  @override
  Future<void> close() async {}
}

void main() {
  group('SleepProgram pure schedule math', () {
    test('fadeOnly holds mix until fade window then smoothly fades to 0', () {
      final program = SleepProgram.fadeOnly(
        duration: const Duration(minutes: 30),
        fadeLength: const Duration(minutes: 10),
      );
      expect(program.totalDuration, const Duration(minutes: 30));
      expect(program.effectiveFadeLength, const Duration(minutes: 10));

      final start = program.evaluate(
        Duration.zero,
        initialLevels: const [0.7, 0.3, 0.1],
        initialRain: RainEdition.window,
        initialSheltered: true,
      );
      expect(start.masterFade, 1.0);
      expect(start.inFade, isFalse);
      expect(start.finished, isFalse);
      expect(start.levels, const [0.7, 0.3, 0.1]);
      expect(start.rain, RainEdition.window);
      expect(start.sheltered, isTrue);

      // Before fade window (elapsed 15m -> 15m remaining > 10m fade)
      final beforeFade = program.evaluate(
        const Duration(minutes: 15),
        initialLevels: const [0.7, 0.3, 0.1],
        initialRain: RainEdition.window,
        initialSheltered: true,
      );
      expect(beforeFade.masterFade, 1.0);
      expect(beforeFade.inFade, isFalse);

      // Midpoint of fade window (elapsed 25m -> 5m remaining of 10m fade)
      final midFade = program.evaluate(
        const Duration(minutes: 25),
        initialLevels: const [0.7, 0.3, 0.1],
        initialRain: RainEdition.window,
        initialSheltered: true,
      );
      expect(midFade.inFade, isTrue);
      expect(midFade.masterFade, closeTo(0.5, 1e-6));

      // Near end (elapsed 28m -> 2m remaining of 10m fade)
      final lateFade = program.evaluate(
        const Duration(minutes: 28),
        initialLevels: const [0.7, 0.3, 0.1],
        initialRain: RainEdition.window,
        initialSheltered: true,
      );
      expect(lateFade.masterFade, lessThan(midFade.masterFade));
      expect(lateFade.masterFade, greaterThan(0.0));

      // At completion
      final end = program.evaluate(
        const Duration(minutes: 30),
        initialLevels: const [0.7, 0.3, 0.1],
        initialRain: RainEdition.window,
        initialSheltered: true,
      );
      expect(end.finished, isTrue);
      expect(end.masterFade, 0.0);
      expect(end.remaining, Duration.zero);
    });

    test('fadeOnly clamps fadeLength to totalDuration', () {
      final program = SleepProgram.fadeOnly(
        duration: const Duration(minutes: 15),
        fadeLength: const Duration(minutes: 45),
      );
      expect(program.effectiveFadeLength, const Duration(minutes: 15));
      final half = program.evaluate(
        const Duration(minutes: 7, seconds: 30),
        initialLevels: const [0.5, 0.5, 0.0],
        initialRain: RainEdition.rainfall,
        initialSheltered: true,
      );
      expect(half.inFade, isTrue);
      expect(half.masterFade, closeTo(0.5, 1e-6));
    });

    test('multi-step schedule steps scenes with smoothstep crossfades', () {
      final program = builtInSleepPrograms.first; // Rain (20m) -> Wind (25m)
      expect(program.totalDuration, const Duration(minutes: 45));

      // Inside step 0 after crossfade completes
      final s0 = program.evaluate(
        const Duration(minutes: 5),
        initialLevels: const [0.5, 0.5, 0.5],
        initialRain: RainEdition.window,
        initialSheltered: true,
      );
      expect(s0.stepIndex, 0);
      expect(s0.stepCount, 2);
      expect(s0.rain, RainEdition.rainfall);
      expect(s0.sheltered, isFalse);
      expect(s0.levels, const [0.78, 0.25, 0.0]);
      expect(s0.masterFade, 1.0);

      // Halfway through 12s crossfade into step 1 (at 20m06s)
      final transition = program.evaluate(
        const Duration(minutes: 20, seconds: 6),
        initialLevels: const [0.5, 0.5, 0.5],
        initialRain: RainEdition.window,
        initialSheltered: true,
      );
      expect(transition.stepIndex, 1);
      expect(transition.sheltered, isTrue);
      expect(transition.rain, RainEdition.rainfall); // inherited from step 0
      expect(transition.levels[0], closeTo(0.39, 1e-6));
      expect(transition.levels[1], closeTo(0.415, 1e-6));
      expect(transition.levels[2], closeTo(0.0, 1e-6));

      // Settled into step 1, before final 10m fade (at 25m)
      final s1 = program.evaluate(
        const Duration(minutes: 25),
        initialLevels: const [0.5, 0.5, 0.5],
        initialRain: RainEdition.window,
        initialSheltered: true,
      );
      expect(s1.stepIndex, 1);
      expect(s1.levels, const [0.0, 0.58, 0.0]);
      expect(s1.masterFade, 1.0);

      // 5 minutes left (mid-fade)
      final fading = program.evaluate(
        const Duration(minutes: 40),
        initialLevels: const [0.5, 0.5, 0.5],
        initialRain: RainEdition.window,
        initialSheltered: true,
      );
      expect(fading.inFade, isTrue);
      expect(fading.masterFade, closeTo(0.5, 1e-6));
    });

    test('JSON roundtrip and strict validation', () {
      final original = SleepProgram(
        id: 'night-wind',
        name: 'Custom night wind',
        fadeLength: const Duration(minutes: 12),
        crossfade: const Duration(seconds: 15),
        steps: [
          SleepStep(
            duration: const Duration(minutes: 15),
            label: 'Rain',
            levels: const [0.8, 0.2, 0.0],
            rain: RainEdition.roof,
            sheltered: true,
          ),
          SleepStep(
            duration: const Duration(minutes: 30),
            label: 'Wind',
            levels: const [0.0, 0.6, 0.0],
          ),
        ],
      );
      final parsed = SleepProgram.parse(original.toJson());
      expect(parsed.id, original.id);
      expect(parsed.name, original.name);
      expect(parsed.fadeLength, original.fadeLength);
      expect(parsed.crossfade, original.crossfade);
      expect(parsed.steps.length, 2);
      expect(parsed.steps[0].rain, RainEdition.roof);
      expect(parsed.steps[0].sheltered, isTrue);
      expect(parsed.steps[1].rain, isNull);
      expect(parsed.steps[1].levels, const [0.0, 0.6, 0.0]);

      // Invalid payloads must throw FormatException
      for (final bad in [
        null,
        'nope',
        {'id': '', 'name': 'x', 'fadeSeconds': 60, 'steps': []},
        {
          'id': 'a',
          'name': 'b',
          'fadeSeconds': -1,
          'steps': [
            {'minutes': 10},
          ],
        },
        {
          'id': 'a',
          'name': 'b',
          'fadeSeconds': 60,
          'steps': [
            {'minutes': 0},
          ],
        },
        {
          'id': 'a',
          'name': 'b',
          'fadeSeconds': 60,
          'steps': [
            {
              'minutes': 10,
              'levels': [1.5, 0.0, 0.0],
            },
          ],
        },
        {
          'id': 'a',
          'name': 'b',
          'fadeSeconds': 60,
          'steps': [
            {'minutes': 10, 'rain': 'unknown_rain'},
          ],
        },
      ]) {
        expect(() => SleepProgram.parse(bad), throwsFormatException);
      }
    });
  });

  group('ListeningSession sleep program runtime', () {
    test(
      'advances by real clock, updates audio/moon, pauses on finish',
      () async {
        final clock = _Clock();
        final audio = _RecordingAudio();
        final session = ListeningSession(
          audio,
          MemoryStore(),
          now: () => clock.now,
        );
        var closed = 0;
        session.onSleepDone = () => closed++;
        session.setCloseWhenDone(true);
        await session.start();
        session.updateGains(const [0.6, 0.2, 0.0]);

        final program =
            builtInSleepPrograms.first; // 20m rain -> 25m wind, 10m fade
        session.startSleepProgram(program);
        expect(session.activeSleepProgram, program);
        expect(session.sleepEnd, clock.now.add(const Duration(minutes: 45)));
        expect(session.activeSleepFadeLength, const Duration(minutes: 10));

        // Advance 21 min: into step 1 (wind)
        clock.now = clock.now.add(const Duration(minutes: 21));
        session.checkSleep();
        expect(session.sleepProgramState?.stepIndex, 1);
        expect(audio.layers[0], closeTo(0.0, 1e-6));
        expect(audio.layers[1], closeTo(0.58, 1e-6));
        expect(audio.sheltered, isTrue);

        // Advance to 5 min before end: master faded by 50%, moon dims with 10m fade
        clock.now = clock.now.add(const Duration(minutes: 19));
        session.checkSleep();
        expect(audio.master, closeTo(session.master * 0.5, 1e-6));
        final phase = sleepPhaseFor(session);
        expect(phase.dim, greaterThan(0.3));

        // Advance past end: pauses playback, clears timer, restores user gains, closes app if set
        clock.now = clock.now.add(const Duration(minutes: 6));
        session.checkSleep();
        await Future<void>.delayed(Duration.zero);
        expect(session.sleepEnd, isNull);
        expect(session.activeSleepProgram, isNull);
        expect(audio.paused, isTrue);
        expect(closed, 1);
        expect(session.gains, const [0.6, 0.2, 0.0]);
        session.dispose();
      },
    );

    test(
      'plain free sleep timer still uses sleepFadeSeconds and cancels programs',
      () {
        final clock = _Clock();
        final audio = _RecordingAudio();
        final session = ListeningSession(
          audio,
          MemoryStore(),
          now: () => clock.now,
        );
        session.startSleepProgram(builtInSleepPrograms.first);
        expect(session.activeSleepProgram, isNotNull);

        session.setSleep(const Duration(minutes: 10));
        expect(session.activeSleepProgram, isNull);
        expect(
          session.activeSleepFadeLength,
          const Duration(milliseconds: 20000),
        );

        clock.now = clock.now.add(const Duration(minutes: 9, seconds: 50));
        session.checkSleep();
        expect(audio.master, closeTo(session.master * 0.5, 1e-6));
        session.dispose();
      },
    );
  });
}
