import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/session.dart';

import 'harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(resetForTest);

  test('the fade length is chosen, kept and used', () async {
    final store = MemoryStore();
    final audio = FakeAudio();
    var now = DateTime(2026, 12, 5, 22);
    final session = ListeningSession(audio, store, now: () => now);
    session.setSleepFade(180);
    session.setSleep(const Duration(minutes: 30));
    // Far from the end: full volume.
    session.checkSleep();
    expect(audio.master, closeTo(session.master, .001));
    // Ninety seconds before the end, half way down a three minute fade.
    now = now.add(const Duration(minutes: 28, seconds: 30));
    session.checkSleep();
    expect(audio.master, closeTo(session.master * .5, .02));
    session.setSleep(null);
    await session.flush();

    final again = ListeningSession(FakeAudio(), store);
    await again.restore();
    expect(again.sleepFadeSeconds, 180);
    again.setSleepFade(7);
    expect(again.sleepFadeSeconds, 180, reason: 'only the offered lengths');
  });

  test('the timer ends playback, and closes the app when asked', () async {
    var now = DateTime(2026, 12, 5, 22);
    final session = ListeningSession(
      FakeAudio(),
      MemoryStore(),
      now: () => now,
    );
    var closed = 0;
    session.onSleepDone = () => closed++;
    await session.start();
    session.setSleep(const Duration(minutes: 1));
    now = now.add(const Duration(minutes: 2));
    session.checkSleep();
    await pumpEventQueue();
    expect(session.playing, isFalse);
    expect(session.sleepFinished, isTrue);
    expect(closed, 0, reason: 'not asked to close');

    session.setCloseWhenDone(true);
    await session.start();
    expect(session.sleepFinished, isFalse);
    session.setSleep(const Duration(minutes: 1));
    now = now.add(const Duration(minutes: 2));
    session.checkSleep();
    await pumpEventQueue();
    expect(closed, 1);
  });

  test(
    'sound comes back after a call, not after unplugging headphones',
    () async {
      final audio = FakeAudio();
      final session = ListeningSession(audio, MemoryStore());
      await session.start();
      expect(session.playing, isTrue);

      audio.interrupted!(temporary: true);
      await pumpEventQueue();
      expect(session.playing, isFalse);
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isTrue, reason: 'resumed when the call ended');

      // Paused by the person: an interruption ending changes nothing.
      await session.pause();
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isFalse);
    },
  );
}
