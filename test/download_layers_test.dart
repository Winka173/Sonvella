import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/audio_transport.dart';
import 'package:sonvella/downloaded_layers.dart';
import 'package:sonvella/mix_code.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/session.dart';

import 'harness.dart';

/// Records what the session asks of the engine's downloaded layers.
class LayerAudio extends FakeAudio implements DownloadedAudioBackend {
  final attached = <String, String>{};
  final gains = <String, double>{};
  final log = <String>[];
  DownloadedTrack? alone;
  bool failAttach = false;

  @override
  Future<void> useDownloadedTrack(DownloadedTrack track) async {
    alone = track;
    log.add('alone ${track.id}');
  }

  @override
  Future<void> useRain(RainEdition edition) async {
    if (alone != null) log.add('release ${alone!.id}');
    alone = null;
  }

  @override
  Future<void> attachDownloadLayer(DownloadedTrack track) async {
    if (failAttach) throw StateError('decoder');
    attached[track.id] = track.hash;
    log.add('attach ${track.id}');
  }

  @override
  void setDownloadLayer(String id, double gain) => gains[id] = gain;

  @override
  Future<void> detachDownloadLayer(String id) async {
    if (attached.remove(id) != null) log.add('detach $id');
    gains.remove(id);
  }

  @override
  Future<void> close() async {
    attached.clear();
    alone = null;
  }
}

DownloadedTrack track(String id) =>
    DownloadedTrack(id, '$id-hash', 'Title $id', 'Recordist', null, path: '/p');

/// Answers like the store: ready, not downloaded, or premium without access.
class Resolver implements DownloadResolver {
  final states = <String, DownloadAvailability>{};
  int lookups = 0;

  @override
  String? title(String id) => states.containsKey(id) ? 'Title $id' : null;

  @override
  Future<DownloadLookup> lookup(String id) async {
    lookups++;
    final state = states[id] ?? DownloadAvailability.unknown;
    return DownloadLookup(
      state,
      title: title(id),
      track: state == DownloadAvailability.ready ? track(id) : null,
    );
  }
}

Future<ListeningSession> playing(LayerAudio audio, Resolver resolver) async {
  final session = ListeningSession(audio, MemoryStore())..downloads = resolver;
  await session.start();
  return session;
}

void main() {
  test('a mix keeps downloaded ids and levels through version 3', () async {
    final store = MemoryStore();
    final resolver = Resolver()
      ..states['harbour_bell'] = DownloadAvailability.ready;
    final audio = LayerAudio();
    final session = ListeningSession(audio, store)..downloads = resolver;
    await session.start();
    expect(await session.addDownloadLayer('harbour_bell'), LayerResult.added);
    session.changeDownloadGain('harbour_bell', .35);
    session.saveMix('Harbour');
    session.toggleFavoriteDownload('harbour_bell');
    await session.flush();

    final data = jsonDecode(store.value!) as Map<String, dynamic>;
    expect(data['version'], 3);
    // Drive syncs this value: ids and levels only, never audio or paths.
    expect(data['downloads'], [
      {'id': 'harbour_bell', 'level': .35},
    ]);
    expect(data['mixes'].last['downloads'], [
      {'id': 'harbour_bell', 'level': .35},
    ]);
    expect(store.value, isNot(contains('/p')));
    expect(store.value, isNot(contains('hash')));

    final again = ListeningSession(
      FakeAudio(),
      MemoryStore()..value = store.value,
    );
    await again.restore();
    expect(again.issue, isNull);
    expect(again.mixes.single.downloads, [
      const MixDownload('harbour_bell', .35),
    ]);
    expect(again.downloadLayers.single.id, 'harbour_bell');
    expect(again.downloadLayers.single.level, .35);
    expect(again.isFavoriteDownload('harbour_bell'), isTrue);
    // A second restore (Drive brought newer data) replaces, never duplicates.
    await again.restore();
    expect(again.mixes, hasLength(1));
    expect(again.downloadLayers, hasLength(1));
  });

  test('version 2 data restores without downloaded layers', () async {
    final store = MemoryStore()
      ..value = jsonEncode({
        'version': 2,
        'levels': [.5, .2, .1],
        'master': .6,
        'mixes': [
          {
            'name': 'Old',
            'levels': [.4, .3, .2],
            'rain': 'rain_roof',
          },
        ],
      });
    final session = ListeningSession(FakeAudio(), store);
    await session.restore();
    expect(session.issue, isNull);
    expect(session.mixes.single.downloads, isEmpty);
    expect(session.downloadLayers, isEmpty);
    expect(session.gains, [.5, .2, .1]);
  });

  test('stored downloads are validated', () {
    expect(MixDownload.parseList(null), isEmpty);
    for (final bad in [
      [
        {'id': '../etc', 'level': .5},
      ],
      [
        {'id': 'a', 'level': 1.5},
      ],
      [
        {'id': 'a', 'level': .5},
        {'id': 'a', 'level': .2},
      ],
      [
        for (var i = 0; i < 5; i++) {'id': 'a$i', 'level': .1},
      ],
      'harbour_bell',
    ]) {
      expect(() => MixDownload.parseList(bad), throwsFormatException);
    }
  });

  test(
    'a recording added while playing joins the engine at its level',
    () async {
      final audio = LayerAudio();
      final resolver = Resolver()
        ..states.addAll({
          'a': DownloadAvailability.ready,
          'b': DownloadAvailability.ready,
          'c': DownloadAvailability.ready,
          'd': DownloadAvailability.ready,
          'e': DownloadAvailability.ready,
          'gone': DownloadAvailability.missing,
          'paid': DownloadAvailability.locked,
        });
      final session = await playing(audio, resolver);
      expect(await session.addDownloadLayer('a'), LayerResult.added);
      expect(audio.attached.keys, ['a']);
      expect(audio.gains['a'], downloadLayerLevel);
      expect(await session.addDownloadLayer('a'), LayerResult.present);
      expect(await session.addDownloadLayer('gone'), LayerResult.missing);
      expect(await session.addDownloadLayer('paid'), LayerResult.locked);
      for (final id in ['b', 'c', 'd']) {
        expect(await session.addDownloadLayer(id), LayerResult.added);
      }
      expect(await session.addDownloadLayer('e'), LayerResult.full);
      expect(session.downloadLayers.map((l) => l.id), ['a', 'b', 'c', 'd']);

      session.changeDownloadGain('b', .2);
      expect(audio.gains['b'], .2);
      // Soloing a built-in strand silences the downloaded ones too.
      session.toggleSolo(1);
      expect(audio.gains['b'], 0);
      session.toggleSolo(1);
      expect(audio.gains['b'], .2);

      await session.removeDownloadLayer('c');
      expect(audio.attached.containsKey('c'), isFalse);
      // Pausing keeps the layers; the next start checks them again.
      await session.pause();
      final before = resolver.lookups;
      await session.start();
      expect(resolver.lookups, greaterThan(before));
      expect(audio.attached.keys, unorderedEquals(['a', 'b', 'd']));
    },
  );

  test(
    'a saved mix with a missing or premium recording opens without it',
    () async {
      final audio = LayerAudio();
      final resolver = Resolver()
        ..states.addAll({
          'here': DownloadAvailability.ready,
          'gone': DownloadAvailability.missing,
          'paid': DownloadAvailability.locked,
        });
      final session = await playing(audio, resolver);
      final mix = SavedMix(
        'Night',
        [.4, .3, .2],
        rain: RainEdition.roof,
        downloads: const [
          MixDownload('here', .5),
          MixDownload('gone', .7),
          MixDownload('paid', .3),
          MixDownload('retired', .1),
        ],
      );
      session.mixes.add(mix);
      expect(await session.loadMix(mix), isTrue);
      expect(session.playing, isTrue);
      expect(session.gains, [.4, .3, .2]);
      expect(session.issue, 'downloadLayersSkipped');
      expect(
        {for (final l in session.downloadLayers) l.id: l.availability},
        {
          'here': DownloadAvailability.ready,
          'gone': DownloadAvailability.missing,
          'paid': DownloadAvailability.locked,
          'retired': DownloadAvailability.unknown,
        },
      );
      expect(audio.attached.keys, ['here']);
      expect(audio.gains['gone'], isNull);
      // The mix itself is untouched, and saving again keeps every id.
      expect(session.mixes.single, same(mix));
      session.saveMix('Night again');
      expect(session.mixes.last.downloads.map((d) => d.id), [
        'here',
        'gone',
        'paid',
        'retired',
      ]);

      // The subscription ends: the next start skips the layer, never fails.
      resolver.states['here'] = DownloadAvailability.locked;
      await session.pause();
      await session.start();
      expect(session.playing, isTrue);
      expect(audio.attached, isEmpty);
      expect(session.issue, 'downloadLayersSkipped');

      // Downloaded again and subscribed: every layer joins, the notice goes.
      resolver.states.updateAll((_, _) => DownloadAvailability.ready);
      resolver.states['retired'] = DownloadAvailability.ready;
      await session.refreshDownloadLayers();
      expect(audio.attached, hasLength(4));
      expect(session.issue, isNull);
    },
  );

  test('a layer that fails to load is skipped, playback continues', () async {
    final audio = LayerAudio()..failAttach = true;
    final resolver = Resolver()..states['a'] = DownloadAvailability.ready;
    final session = await playing(audio, resolver);
    expect(await session.addDownloadLayer('a'), LayerResult.failed);
    expect(session.playing, isTrue);
    expect(
      session.downloadLayers.single.availability,
      DownloadAvailability.missing,
    );
  });

  test('without store packs a synced mix still opens', () async {
    final session = ListeningSession(LayerAudio(), MemoryStore());
    final mix = SavedMix(
      'Synced',
      [.5, .5, .5],
      downloads: const [MixDownload('harbour_bell', .4)],
    );
    expect(await session.loadMix(mix), isTrue);
    expect(
      session.downloadLayers.single.availability,
      DownloadAvailability.unknown,
    );
    expect(session.issue, 'downloadLayersSkipped');
    expect(await session.addDownloadLayer('harbour_bell'), LayerResult.present);
  });

  test(
    'a recording played alone keeps playing; adding it returns to the mix',
    () async {
      final audio = LayerAudio();
      final resolver = Resolver()..states['a'] = DownloadAvailability.ready;
      final session = ListeningSession(audio, MemoryStore())
        ..downloads = resolver;
      expect(await session.playDownload(track('a')), isTrue);
      expect(session.downloadedTrack?.id, 'a');
      expect(session.playing, isTrue);
      expect(await session.addDownloadLayer('a'), LayerResult.added);
      expect(session.downloadedTrack, isNull);
      expect(session.playing, isTrue);
      expect(audio.attached.keys, ['a']);
      expect(audio.gains['a'], downloadLayerLevel);

      expect(await session.playDownload(track('a')), isTrue);
      // Alone, the mix's copy of it stays silent.
      expect(audio.gains['a'], 0);
      session.selectMix();
      await session.refreshDownloadLayers();
      expect(session.downloadedTrack, isNull);
      expect(audio.gains['a'], downloadLayerLevel);
    },
  );

  test('removing a pack stops and drops its recordings first', () async {
    final audio = LayerAudio();
    final resolver = Resolver()
      ..states.addAll({
        'a': DownloadAvailability.ready,
        'b': DownloadAvailability.ready,
      });
    final session = await playing(audio, resolver);
    await session.addDownloadLayer('a');
    await session.addDownloadLayer('b');
    session.saveMix('Kept');
    expect(await session.playDownload(track('a')), isTrue);

    await session.releaseDownloads({'a', 'x'});
    expect(session.downloadedTrack, isNull);
    expect(audio.alone, isNull);
    expect(audio.log, containsAllInOrder(['release a', 'detach a']));
    expect(session.downloadLayers.map((l) => l.id), ['b']);
    expect(audio.attached.keys, ['b']);
    // The saved mix still names it and will ask for a download.
    expect(session.mixes.single.downloads.map((d) => d.id), ['a', 'b']);
  });

  test('mix codes carry downloaded ids; older codes still decode', () {
    final code = MixCode.encode(
      [.1, .2, .3],
      downloads: const [MixDownload('harbour_bell', .4)],
    );
    expect(MixCode.decodeSettings(code).downloads, [
      const MixDownload('harbour_bell', .4),
    ]);
    final old = MixCode.encode([.1, .2, .3]);
    expect(MixCode.decodeSettings(old).downloads, isEmpty);
    expect(MixCode.decode(code), [.1, .2, .3]);
  });
}
