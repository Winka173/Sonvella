import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/content/catalog.dart';
import 'package:sonvella/content/delivery.dart';
import 'package:sonvella/content/shelf.dart';
import 'package:sonvella/downloaded_layers.dart';

Uint8List encode(Map<String, dynamic> data) =>
    Uint8List.fromList(utf8.encode(jsonEncode(data)));

/// Ten seconds of 48 kHz stereo PCM. The bundled recordings are not in git, so
/// the check brings its own file and never depends on a local master.
final windowWav = () {
  const size = 1920044;
  final data = ByteData(size);
  void text(int at, String value) {
    for (var i = 0; i < value.length; i++) {
      data.setUint8(at + i, value.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, size - 8, Endian.little);
  text(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 2, Endian.little)
    ..setUint32(24, 48000, Endian.little)
    ..setUint32(28, 192000, Endian.little)
    ..setUint16(32, 4, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, size - 44, Endian.little);
  for (var at = 44; at < size; at += 2) {
    data.setInt16(at, (at * 37) % 2000 - 1000, Endian.little);
  }
  return data.buffer.asUint8List();
}();
final windowHash = sha256.convert(windowWav).toString();

Map<String, dynamic> catalog() => {
  'schema': 2,
  'mode': 'development',
  'version': 1,
  'minAppVersion': '0.1.0',
  'packs': [
    {
      'id': 'window',
      'title': 'Window rain',
      'bytes': 1920044,
      'android': 'rain_window',
      'apple': 'sonvella-rain-window',
      'dependencies': ['terrace'],
    },
    {
      'id': 'terrace',
      'title': 'Terrace rain',
      'bytes': 10560044,
      'android': 'rain_terrace',
      'apple': 'sonvella.rain.terrace',
      'dependencies': [],
    },
  ],
  'assets': [
    asset('rain_window', 'window', windowHash, 1920044),
    asset(
      'rain_terrace',
      'terrace',
      '3bfca95603a290619d1c6c1837e6e325b72439ce6ce1ccf0259b097338d8e86b',
      10560044,
    ),
  ],
};

Map<String, dynamic> asset(String id, String pack, String hash, int bytes) => {
  'id': id,
  'pack': pack,
  'title': 'Rain',
  'category': 'Nature',
  'sha256': hash,
  'version': 1,
  'bytes': bytes,
  'sampleRate': 48000,
  'frames': (bytes - 44) ~/ 4,
  'codec': 'pcm_s16le',
  'mime': 'audio/wav',
  'channels': 2,
  'source': 'https://example.com/rain',
  'author': 'Author',
  'credit': 'Author',
  'license': 'CC0-1.0',
};

class FakeStore implements ContentDeliveryProvider {
  final installed = <String>{};
  List<String> requested = [];
  Uint8List? data;
  bool premium = false;
  bool usedNetwork = false;
  String? filePath;

  @override
  bool get canCancel => false;
  @override
  bool get canConfirm => false;
  @override
  Future<Map<String, PackStatus>> status(
    List<String> ids, {
    bool online = false,
  }) async {
    usedNetwork |= online;
    return {
      for (final id in ids)
        id: PackStatus(
          installed.contains(id) ? PackState.ready : PackState.missing,
        ),
    };
  }

  @override
  Future<void> request(List<String> ids) async => requested = ids;
  @override
  Future<void> cancel(List<String> ids) async {}
  @override
  Future<void> confirm() async {}
  @override
  Future<void> remove(String id) async => installed.remove(id);
  @override
  Future<Uint8List?> read(String pack, String path, int maxBytes) async => data;
  @override
  Future<String?> path(String pack, String path, int bytes) async => filePath;
  @override
  Future<bool> entitled(String productId) async => premium;
  @override
  Future<int?> availableBytes() async => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a failed collection download names the collection', () {
    // Seen on the Play build: a pack download that failed when Wi-Fi dropped
    // said "Could not save this recording".
    for (final (file, word) in [
      ('assets/l10n/en.json', 'collection'),
      ('assets/l10n/vi.json', 'bộ sưu tập'),
    ]) {
      final strings =
          jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;
      expect(strings['contentDownloadError'], contains(word));
    }
  });

  test('independent catalog only extends the last valid mapping', () {
    final initial = ContentCatalog.parse(encode(catalog()), 'apple', true);
    final changed = catalog()..['version'] = 2;
    expect(
      ContentCatalog.parse(
        encode(changed),
        'apple',
        true,
      ).extendsCatalog(initial),
      isTrue,
    );
    changed['assets'][0]['version'] = 2;
    expect(
      ContentCatalog.parse(
        encode(changed),
        'apple',
        true,
      ).extendsCatalog(initial),
      isFalse,
    );
  });

  test(
    'logical assets resolve deterministic dependency order and native IDs',
    () {
      final android = ContentCatalog.parse(encode(catalog()), 'android', true);
      final apple = ContentCatalog.parse(encode(catalog()), 'apple', true);
      expect(android.requiredPacks('window').map((pack) => pack.nativeId), [
        'rain_terrace',
        'rain_window',
      ]);
      expect(apple.requiredPacks('window').map((pack) => pack.nativeId), [
        'sonvella.rain.terrace',
        'sonvella-rain-window',
      ]);
      expect(apple.assets.first.id, android.assets.first.id);
    },
  );

  test(
    'rejects a dependency cycle, incompatible app, and development release',
    () {
      final raw = catalog();
      raw['packs'][1]['dependencies'] = ['window'];
      expect(
        () => ContentCatalog.parse(encode(raw), 'android', true),
        throwsFormatException,
      );
      expect(
        () => ContentCatalog.parse(
          encode(catalog()..['minAppVersion'] = '200.0.0'),
          'android',
          true,
        ),
        throwsFormatException,
      );
      expect(
        () => ContentCatalog.parse(encode(catalog()), 'android', false),
        throwsFormatException,
      );
    },
  );

  test(
    'pack playback depends on local availability and verifies exact WAV bytes',
    () async {
      final store = FakeStore();
      final delivery = ContentDelivery(
        ContentCatalog.parse(encode(catalog()), 'android', true),
        store,
      );
      final rain = delivery.assets.first;
      store.installed.add('rain_window');
      expect(await delivery.local(rain), isNull);
      store.installed.add('rain_terrace');
      store.data = Uint8List.fromList(windowWav);
      expect((await delivery.local(rain))?.bytes?.length, store.data!.length);
      expect(store.usedNetwork, false);
      store.data![100] ^= 1;
      expect(await delivery.local(rain), isNull);
    },
  );

  test(
    'premium gate applies before store fetch and every local read',
    () async {
      final raw = catalog();
      raw['mode'] = 'store';
      raw['packs'][0]['productId'] = 'sonvella.premium';
      final parsed = ContentCatalog.parse(encode(raw), 'android', false);
      final store = FakeStore();
      final delivery = ContentDelivery(parsed, store);
      final plan = parsed.requiredPacks('window');
      await expectLater(delivery.request(plan), throwsA(isA<ContentLocked>()));
      await expectLater(
        delivery.local(delivery.assets.first),
        throwsA(isA<ContentLocked>()),
      );
      expect(store.requested, isEmpty);
      store.premium = true;
      await delivery.request(plan);
      expect(store.requested, ['rain_terrace', 'rain_window']);
    },
  );

  /// A FLAC stream head: magic, STREAMINFO for stereo 16-bit audio, padding.
  Uint8List flacBytes(int frames, int size) {
    final bytes = Uint8List(size);
    bytes.setAll(0, 'fLaC'.codeUnits);
    bytes.setAll(4, [0x80, 0, 0, 34]);
    final info = ByteData.sublistView(bytes, 18, 26);
    info.setUint32(0, (48000 << 12) | (1 << 9) | (15 << 4) | (frames >> 32));
    info.setUint32(4, frames & 0xffffffff);
    for (var i = 42; i < size; i++) {
      bytes[i] = i % 251;
    }
    return bytes;
  }

  test('long FLAC beds stream from the verified pack file', () async {
    const frames = 48000 * 60 * 20;
    final data = flacBytes(frames, 4096);
    final raw = catalog();
    raw['packs'][0]['titles'] = {'en': 'Window rain', 'vi': 'Mưa bên cửa sổ'};
    raw['packs'][0]['family'] = 'natural';
    raw['packs'][0]['bytes'] = data.length;
    raw['assets'][0]
      ..['codec'] = 'flac'
      ..['mime'] = 'audio/flac'
      ..['bytes'] = data.length
      ..['frames'] = frames
      ..['role'] = 'loop'
      ..['sha256'] = sha256.convert(data).toString();
    final parsed = ContentCatalog.parse(encode(raw), 'android', true);
    final pack = parsed.packs['window']!;
    expect(pack.titleIn('vi'), 'Mưa bên cửa sổ');
    expect(pack.titleIn('fr'), 'Window rain');
    expect(pack.family, 'natural');
    expect(pack.premium, isFalse);
    final rain = parsed.assets.first;
    expect(rain.flac, isTrue);
    expect(rain.path, endsWith('.flac'));
    expect(rain.duration, const Duration(minutes: 20));
    expect(rain.readableFlacHeader(data), isTrue);
    expect(rain.readable(data), isTrue);

    final folder = Directory.systemTemp.createTempSync('sonvella_flac');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/${rain.hash}.flac')
      ..writeAsBytesSync(data);
    final store = FakeStore()
      ..installed.addAll({'rain_window', 'rain_terrace'})
      ..filePath = file.path;
    final local = await ContentDelivery(parsed, store).local(rain);
    expect(local?.path, file.path);
    expect(local?.bytes, isNull);

    data[100] ^= 1;
    file.writeAsBytesSync(data);
    expect(await ContentDelivery(parsed, store).local(rain), isNull);
    data[100] ^= 1;
    data[21] ^= 0x10; // a different bit depth in STREAMINFO
    file.writeAsBytesSync(data);
    expect(rain.readableFlacHeader(data), isFalse);
    expect(await ContentDelivery(parsed, store).local(rain), isNull);
  });

  test('a full disk reads as a storage problem, not a network one', () {
    // The text the Android bridge sends for Play's INSUFFICIENT_STORAGE.
    expect(
      storageShortage(
        PlatformException(
          code: 'store_content',
          message: 'b3',
          details:
              '-10: Asset Pack Download Error(-10): Asset pack download '
              'failed due to insufficient storage.',
        ),
      ),
      isTrue,
    );
    expect(storageShortage(const ContentStorageShort()), isTrue);
    expect(
      storageShortage(
        PlatformException(
          code: 'store_content',
          details: '-6: Asset Pack Download Error(-6): network error.',
        ),
      ),
      isFalse,
    );
    expect(storageShortage(StateError('other')), isFalse);
  });

  test('a FLAC row may exceed the in-memory WAV bound, a WAV row may not', () {
    final raw = catalog();
    raw['packs'][0]['bytes'] = 64 * 1024 * 1024;
    raw['assets'][0]
      ..['codec'] = 'flac'
      ..['mime'] = 'audio/flac'
      ..['bytes'] = 64 * 1024 * 1024;
    expect(
      ContentCatalog.parse(encode(raw), 'android', true).assets.first.bytes,
      64 * 1024 * 1024,
    );
    raw['assets'][0]
      ..['codec'] = 'pcm_s16le'
      ..['mime'] = 'audio/wav';
    expect(
      () => ContentCatalog.parse(encode(raw), 'android', true),
      throwsFormatException,
    );
  });

  test('the shelf hands the mixer only verified, allowed recordings', () async {
    final raw = catalog();
    raw['mode'] = 'store';
    raw['packs'][0]['productId'] = 'sonvella.premium';
    final store = FakeStore();
    final shelf = DownloadShelf(
      ContentDelivery(
        ContentCatalog.parse(encode(raw), 'android', false),
        store,
      ),
    );
    expect(
      (await shelf.lookup('retired')).availability,
      DownloadAvailability.unknown,
    );
    expect(
      (await shelf.lookup('rain_terrace')).availability,
      DownloadAvailability.missing,
    );
    expect(
      (await shelf.lookup('rain_window')).availability,
      DownloadAvailability.locked,
    );
    store
      ..premium = true
      ..installed.addAll(['rain_window', 'rain_terrace'])
      ..data = Uint8List.fromList(windowWav);
    await shelf.refresh();
    expect(shelf.downloaded.map((a) => a.id), contains('rain_window'));
    final ready = await shelf.lookup('rain_window');
    expect(ready.availability, DownloadAvailability.ready);
    expect(ready.track!.bytes!.length, store.data!.length);
    // The premium check runs again when the layer starts playing.
    expect(await ready.track!.canPlay!(), isTrue);
    store.premium = false;
    expect(await ready.track!.canPlay!(), isFalse);
    // A corrupted file is never handed over.
    store
      ..premium = true
      ..data![100] ^= 1;
    expect(
      (await shelf.lookup('rain_window')).availability,
      DownloadAvailability.missing,
    );
    final terrace = shelf.catalog.packs['terrace']!;
    expect(shelf.assetsNeeding(terrace), {'rain_window', 'rain_terrace'});
  });
}
