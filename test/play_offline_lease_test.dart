import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonvella/content/catalog.dart';
import 'package:sonvella/content/delivery.dart';
import 'package:sonvella/content/shelf.dart';
import 'package:sonvella/downloaded_layers.dart';
import 'package:sonvella/session.dart';

import 'download_layers_test.dart' show LayerAudio;
import 'harness.dart';

Uint8List flacFixture() {
  final data = Uint8List(128)
    ..setAll(0, 'fLaC'.codeUnits)
    ..setAll(4, [0x80, 0, 0, 34]);
  ByteData.sublistView(data, 18, 26)
    ..setUint32(0, (48000 << 12) | (1 << 9) | (15 << 4))
    ..setUint32(4, 48000);
  return data;
}

ContentCatalog premiumCatalog(Uint8List data, String product) {
  final raw = jsonEncode({
    'schema': 2,
    'mode': 'store',
    'version': 1,
    'minAppVersion': '0.1.0',
    'packs': [
      {
        'id': 'window',
        'title': 'Window rain',
        'bytes': data.length,
        'android': 'rain_window',
        'dependencies': [],
        'productId': product,
      },
    ],
    'assets': [
      {
        'id': 'rain_window',
        'pack': 'window',
        'title': 'Rain',
        'category': 'Nature',
        'sha256': sha256.convert(data).toString(),
        'version': 1,
        'bytes': data.length,
        'sampleRate': 48000,
        'frames': 48000,
        'codec': 'flac',
        'mime': 'audio/flac',
        'channels': 2,
        'source': 'https://example.com/rain',
        'author': 'Author',
        'credit': 'Author',
        'license': 'CC0-1.0',
      },
    ],
  });
  return ContentCatalog.parse(
    Uint8List.fromList(utf8.encode(raw)),
    'android',
    false,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Play offline subscription lease', () {
    const product = 'sonvella.premium';
    const key = 'play_entitlement_lease.$product';
    final verifiedAt = DateTime.utc(2026, 12, 19);
    final data = flacFixture();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late DateTime now;
    late bool? billingActive;
    late bool billingError;
    late ContentCatalog parsed;

    ContentDelivery open() => ContentDelivery(
      parsed,
      StoreContentProvider('android', clock: () => now),
    );
    Future<String?> saved() => SharedPreferencesAsync().getString(key);

    setUp(() {
      resetForTest();
      now = verifiedAt;
      billingActive = true;
      billingError = false;
      parsed = premiumCatalog(data, product);
      messenger.setMockMethodCallHandler(StoreContentProvider.channel, (
        call,
      ) async {
        switch (call.method) {
          case 'entitled':
            if (billingError) {
              throw PlatformException(code: 'service-disconnected');
            }
            return billingActive;
          case 'status':
            expect(call.arguments['online'], isFalse);
            return {
              for (final id in call.arguments['packs'] as List)
                id: {'state': 'ready'},
            };
          case 'read':
            return data;
          default:
            return null;
        }
      });
    });
    tearDown(
      () => messenger.setMockMethodCallHandler(
        StoreContentProvider.channel,
        null,
      ),
    );

    test(
      'online active saves a lease, and fresh verification renews it',
      () async {
        final delivery = open();
        final pack = parsed.packs['window']!;
        expect(await delivery.allowed(pack), isTrue);
        expect(jsonDecode((await saved())!), {
          'verifiedAt': verifiedAt.millisecondsSinceEpoch,
          'productId': product,
          'plan': null,
        });
        now = verifiedAt.add(const Duration(days: 2));
        expect(await delivery.allowed(pack), isTrue);
        expect(
          jsonDecode((await saved())!)['verifiedAt'],
          now.millisecondsSinceEpoch,
        );
      },
    );

    test(
      'offline restart can play a downloaded pack without renewing the lease',
      () async {
        expect(await open().allowed(parsed.packs['window']!), isTrue);
        final lease = await saved();
        billingActive = null;
        now = verifiedAt.add(const Duration(days: 6));
        final shelf = DownloadShelf(open());
        addTearDown(shelf.dispose);
        final result = await shelf.lookup(parsed.assets.first.id);
        expect(result.availability, DownloadAvailability.ready);
        expect(result.track!.bytes, orderedEquals(data));
        expect(await result.track!.canPlay!(), isTrue);
        final audio = LayerAudio();
        final session = ListeningSession(audio, MemoryStore());
        addTearDown(session.dispose);
        expect(await session.playDownload(result.track!), isTrue);
        expect(audio.alone?.id, parsed.assets.first.id);

        billingError = true;
        expect(await result.track!.canPlay!(), isTrue);
        expect(await saved(), lease);

        now = verifiedAt.add(playOfflineLeaseWindow);
        expect(await result.track!.canPlay!(), isFalse);
        expect(
          (await shelf.lookup(parsed.assets.first.id)).availability,
          DownloadAvailability.locked,
        );
      },
    );

    test(
      'online no subscription clears the lease before another outage',
      () async {
        final delivery = open();
        final pack = parsed.packs['window']!;
        expect(await delivery.allowed(pack), isTrue);
        billingActive = false;
        expect(await delivery.allowed(pack), isFalse);
        expect(await saved(), isNull);
        billingActive = null;
        expect(await open().allowed(pack), isFalse);
      },
    );

    test('an online refund locks an installed premium recording', () async {
      final shelf = DownloadShelf(open());
      addTearDown(shelf.dispose);
      final id = parsed.assets.first.id;
      final result = await shelf.lookup(id);
      expect(result.availability, DownloadAvailability.ready);
      billingActive = false;
      expect(await result.track!.canPlay!(), isFalse);
      expect(
        (await shelf.lookup(id)).availability,
        DownloadAvailability.locked,
      );
      expect(await saved(), isNull);
    });

    test(
      'a clock set before verification cannot revive offline access',
      () async {
        final delivery = open();
        final pack = parsed.packs['window']!;
        expect(await delivery.allowed(pack), isTrue);
        billingActive = null;
        now = verifiedAt.subtract(const Duration(minutes: 1));
        expect(await delivery.allowed(pack), isFalse);
        expect(await saved(), isNull);
      },
    );
  });
}
