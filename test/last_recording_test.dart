import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/downloaded_layers.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/session.dart';

import 'download_layers_test.dart' show LayerAudio, Resolver, track;
import 'harness.dart';

/// TUNG42-sonvella-01: a recording heard alone comes back after the app was
/// closed, and Play starts that one.
void main() {
  Future<MemoryStore> heardAlone(Resolver resolver) async {
    final store = MemoryStore();
    final session = ListeningSession(LayerAudio(), store)..downloads = resolver;
    session.saveMix('Office noise');
    expect(await session.playDownload(track('terrace_rain')), isTrue);
    await session.pause();
    await session.flush();
    session.dispose();
    return store;
  }

  test(
    'a nature recording heard last keeps its name; then the mix does',
    () async {
      final store = MemoryStore();
      final session = ListeningSession(LayerAudio(), store);
      session.saveMix('Class');
      expect(await session.chooseRain(RainEdition.terrace), isTrue);
      await session.listenTo(0);
      await session.pause();
      await session.flush();
      session.dispose();

      final again = ListeningSession(LayerAudio(), store);
      await again.restore();
      expect(again.rain, RainEdition.terrace);
      expect(again.selectedLayer, 0);
      expect(again.playingMix, isNull);
      await again.start();
      expect(again.selectedLayer, 0);
      await again.loadMix(again.mixes.single);
      await again.flush();
      again.dispose();

      final mix = ListeningSession(LayerAudio(), store);
      await mix.restore();
      expect(mix.selectedLayer, isNull);
      expect(mix.playingMix?.name, 'Class');
      mix.dispose();
    },
  );

  test('the last recording comes back and Play waits for it', () async {
    final resolver = Resolver()
      ..states['terrace_rain'] = DownloadAvailability.ready;
    final store = await heardAlone(resolver);
    final audio = LayerAudio();
    final session = ListeningSession(audio, store);
    await session.restore();
    // A widget's tap comes before the store packs are known.
    final play = session.start();
    await Future<void>.delayed(Duration.zero);
    expect(session.playing, isFalse);
    session.downloads = resolver;
    await play;
    expect(session.downloadedTrack?.id, 'terrace_rain');
    expect(audio.alone?.id, 'terrace_rain');
    expect(session.playing, isTrue);
    session.dispose();
  });

  test(
    'a removed recording gives way to the mix; so does another choice',
    () async {
      final ready = Resolver()
        ..states['terrace_rain'] = DownloadAvailability.ready;
      final store = await heardAlone(ready);
      final gone = ListeningSession(LayerAudio(), store);
      await gone.restore();
      gone.downloads = Resolver()
        ..states['terrace_rain'] = DownloadAvailability.missing;
      await gone.settled;
      expect(gone.downloadedTrack, isNull);
      await gone.start();
      expect(gone.playing, isTrue);
      gone.dispose();

      final other = ListeningSession(LayerAudio(), store);
      await other.restore();
      expect(await other.loadMix(other.mixes.single), isTrue);
      other.downloads = ready;
      await other.settled;
      expect(other.downloadedTrack, isNull);
      await other.flush();
      expect(store.value, isNot(contains('lastDownload')));
      other.dispose();
    },
  );
}
