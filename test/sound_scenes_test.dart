/// The noise shelf, the sound scenes and "next": what plays, what comes back
/// and what stays the listener's own.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/audio_transport.dart';
import 'package:sonvella/content/noise.dart';
import 'package:sonvella/content/sound_scenes.dart';
import 'package:sonvella/downloaded_layers.dart';
import 'package:sonvella/now_playing.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/scene/art.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/strings.dart';

import 'download_layers_test.dart' show LayerAudio;
import 'harness.dart';

/// Ready recordings by pack.
class Store implements DownloadResolver, SiblingResolver {
  Store(this.packs);
  final List<List<String>> packs;

  @override
  Future<DownloadLookup> lookup(String id) async =>
      packs.any((pack) => pack.contains(id))
      ? DownloadLookup(
          DownloadAvailability.ready,
          track: DownloadedTrack(id, id, id, 'A', null, path: '/$id'),
        )
      : const DownloadLookup(DownloadAvailability.missing);
  @override
  String? title(String id) => id;
  @override
  List<String> after(String id) {
    final pack = packs.firstWhere((p) => p.contains(id), orElse: () => []);
    final at = pack.indexOf(id);
    return [...pack.skip(at + 1), ...pack.take(at < 0 ? 0 : at)];
  }
}

SoundScene scene(String id) => SoundScene.byId(id)!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Audio stays out of git; a clone without it skips what needs the files.
  final noAudio = !File(NoiseColor.white.file).existsSync();
  setUp(resetForTest);

  late LayerAudio audio;
  late MemoryStore store;
  ListeningSession open([List<List<String>> packs = const []]) {
    final session = ListeningSession(
      audio = LayerAudio(),
      store = MemoryStore(),
    )..downloads = BuiltInSounds(Store(packs));
    addTearDown(session.dispose);
    return session;
  }

  test('scenes use recordings the store really has, free ones only free', () {
    final plan = jsonDecode(
      File('content/release-plan.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final premium = <String, bool>{
      for (final pack in plan['packs'] as List)
        for (final asset in pack['assets'] as List)
          (asset is String ? asset : asset['id']) as String:
              pack['productId'] != null,
    };
    expect(soundScenes.map((s) => s.id).toSet(), hasLength(10));
    expect(soundScenes.where((s) => !s.premium), hasLength(4));
    for (final scene in soundScenes) {
      final paid = [
        for (final sound in scene.downloads)
          if (NoiseColor.byId(sound.id) == null)
            premium[sound.id] ?? fail('${sound.id} is in no pack'),
      ];
      expect(scene.premium, paid.contains(true), reason: scene.id);
      expect(
        scene.mix.toJson()['downloads'] ?? [],
        hasLength(scene.downloads.length),
      );
      expect(downloadIdPattern.hasMatch(scene.entryId), isTrue);
      expect(scene.downloads.length, lessThanOrEqualTo(maxDownloadLayers));
    }
  });

  test('every language names every scene, noise and sound', () {
    final keys = [
      for (final s in soundScenes) ...[s.titleKey, s.detailKey],
      for (final n in NoiseColor.values) ...[n.titleKey, n.detailKey],
      for (final s in soundScenes)
        for (final d in s.downloads) ?sceneSoundKey(d.id),
      'nextSound',
      'bedClock',
      'welcomeTitle1',
      'welcomeTitleBreathe',
      'welcomeLineBreathe',
      'welcomeLine3',
    ];
    for (final code in sonvellaLanguages) {
      final words =
          jsonDecode(File('assets/l10n/$code.json').readAsStringSync()) as Map;
      for (final key in keys) {
        expect(words[key], isNotNull, reason: '$code $key');
      }
    }
  });

  test(
    'noise plays alone at once, joins a mix and returns after a restart',
    skip: noAudio,
    () async {
      final session = open();
      await session.playDownload(await NoiseColor.brown.load());
      expect(session.playing, isTrue);
      expect(audio.alone?.id, 'noise-brown');
      // Forty seconds long, but nobody is told: it has no position bar.
      expect(session.duration, Duration.zero);
      expect(audio.alone!.bytes!.sublist(0, 4), utf8.encode('fLaC'));
      await session.flush();

      final again = ListeningSession(
        LayerAudio(),
        MemoryStore()..value = store.value,
      );
      addTearDown(again.dispose);
      await again.restore();
      // No store on this device: the noise is in the app all the same.
      again.downloads = BuiltInSounds();
      await again.settled;
      expect(again.downloadedTrack?.id, 'noise-brown');

      expect(await session.addDownloadLayer('noise-pink'), LayerResult.added);
      expect(session.downloadedTrack, isNull);
      expect(audio.attached, contains('noise-pink'));
    },
  );

  test(
    'a scene has its name and picture, and gives the own mix back',
    () async {
      final session = open([
        ['hearth_fire'],
      ]);
      ArtShelf.instance.debugBundled = {scene('winter_hearth').art};
      addTearDown(() => ArtShelf.instance.debugBundled = null);
      final words = Strings(
        Map<String, String>.from(
          jsonDecode(File('assets/l10n/en.json').readAsStringSync()) as Map,
        ),
      );
      await session.chooseRain(RainEdition.window);
      session.changeGain(1, .5);
      await session.openScene(scene('winter_hearth'));
      await session.start();
      expect(session.playingScene, scene('winter_hearth'));
      expect(session.gains, [0, .8, 0]);
      expect(audio.gains['hearth_fire'], 1);
      var now = nowPlaying(session, words);
      expect(now.title, 'Cabin in the snow');
      expect(now.art.path, scene('winter_hearth').art);

      // Its sounds are the listener's to move and to take out.
      session.changeGain(1, .1);
      await session.removeDownloadLayer('hearth_fire');
      expect(session.playingScene, isNotNull);
      session.resetMix();
      await session.refreshDownloadLayers();
      expect(session.gains, [0, .8, 0]);
      expect(session.downloadLayers.single.id, 'hearth_fire');

      // After a restart it is still the scene, with the mix from before it.
      await session.flush();
      final again = ListeningSession(
        LayerAudio(),
        MemoryStore()..value = store.value,
      );
      addTearDown(again.dispose);
      await again.restore();
      again.downloads = session.downloads;
      expect(again.playingScene, scene('winter_hearth'));
      for (final s in [session, again]) {
        await s.listenTo(null);
        expect(s.playingScene, isNull);
        expect(s.rain, RainEdition.window);
        expect(s.gains, [.77, .5, 0]);
        expect(s.downloadLayers, isEmpty);
        expect(nowPlaying(s, words).title, 'Rain Observatory');
      }
    },
  );

  test(
    'a scene to a scene keeps the first own mix; a saved mix ends it',
    () async {
      final session = open();
      session.changeGain(2, .33);
      session.saveMix('Mine');
      await session.openScene(scene('attic_rain'));
      await session.openScene(scene('piano_window'));
      await session.listenTo(1);
      expect(session.gains, [.77, .28, .33]);
      await session.openScene(scene('attic_rain'));
      await session.loadMix(session.mixes.single);
      expect(session.playingScene, isNull);
      expect(session.playingMix?.name, 'Mine');
    },
  );

  group('next', () {
    test('goes round the noise', skip: noAudio, () async {
      final session = open();
      await session.playDownload(await NoiseColor.white.load());
      final heard = [];
      for (var i = 0; i < 3; i++) {
        await session.playNext();
        heard.add(audio.alone?.id);
      }
      expect(heard, ['noise-pink', 'noise-brown', 'noise-white']);
      expect(session.playing, isTrue);
    });

    test('stays in the collection of a recording', () async {
      final session = open([
        ['a', 'b', 'c'],
        ['z'],
      ]);
      await session.playDownload((await session.downloads!.lookup('c')).track!);
      await session.playNext();
      expect(audio.alone?.id, 'a');
    });

    test('skips scenes whose recordings are not here', () async {
      final session = open([
        ['bsb-2727'],
      ]);
      await session.openScene(scene('piano_window'));
      await session.playNext();
      expect(session.playingScene, scene('night_train'));
      await session.playNext();
      expect(session.playingScene, scene('attic_rain'));
    });

    test('goes through the saved mixes', () async {
      final session = open();
      session
        ..changeGain(1, .1)
        ..saveMix('One')
        ..changeGain(1, .2)
        ..saveMix('Two');
      await session.playNext();
      expect(session.playingMix?.name, 'One');
    });

    test(
      'changes the rain and starts a paused player; two presses, two steps',
      () async {
        final session = open();
        expect(session.playing, isFalse);
        session.playNext();
        await session.playNext();
        expect(session.playing, isTrue);
        expect(session.rain, RainEdition.window);
        // The mix keeps its own rain.
        session.selectMix();
        await session.refreshDownloadLayers();
        expect(session.rain, RainEdition.rainfall);
      },
    );

    test(
      'with the rain turned down it goes to a scene, never to silence',
      () async {
        final session = open();
        session.changeGain(0, 0);
        await session.playNext();
        expect(session.playingScene, soundScenes.first);
      },
    );

    test('a journey keeps its levels', () async {
      final session = open();
      await session.start();
      session.applyJourneyGains([.5, .2, .1]);
      await session.playNext();
      expect(session.gains, [.5, .2, .1]);
      expect(session.rain, RainEdition.terrace);
    });
  });

  test('the noise files are the registered ones', skip: noAudio, () async {
    final registry =
        jsonDecode(
              File('assets/registry/audio.json').readAsStringSync(),
            )['assets']
            as List;
    for (final noise in NoiseColor.values) {
      expect(await rootBundle.load(noise.file), isNotNull);
      expect(
        sha256.convert(File(noise.file).readAsBytesSync()).toString(),
        registry.firstWhere((row) => row['file'] == noise.file)['sha256'],
      );
    }
  });
}
