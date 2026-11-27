import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/content/catalog.dart';
import 'package:sonvella/content/delivery.dart';

Uint8List encode(Map<String, dynamic> data) =>
    Uint8List.fromList(utf8.encode(jsonEncode(data)));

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
      'apple': 'sonvella.rain.window',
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
    asset(
      'rain_window',
      'window',
      '593b56db15ed40010633c46bdbfa517b28c4becf7135adb3b637b7e309fd0551',
      1920044,
    ),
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
  Future<bool> entitled(String productId) async => premium;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
        'sonvella.rain.window',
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
      store.data = File('assets/audio/rain_window.wav').readAsBytesSync();
      expect((await delivery.local(rain))?.length, store.data!.length);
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
}
