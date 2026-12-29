import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/content/catalog.dart';
import 'package:sonvella/content/delivery.dart';
import 'package:sonvella/content/windows_packs.dart';

/// A file server that can drop connections, spoil files and count requests.
class Files {
  Files(this.server, this.files) {
    server.listen(_answer);
  }
  final HttpServer server;
  final Map<String, Uint8List> files;
  final ranges = <String?>[];

  /// Connections still to be cut after half of what was asked.
  int cuts = 0;
  bool spoil = false;
  bool stop = false;

  Future<void> _answer(HttpRequest request) async {
    final range = request.headers.value('range');
    ranges.add(range);
    final name = request.uri.pathSegments.last;
    final body = files[name];
    final response = request.response;
    if (body == null || stop) {
      response.statusCode = 404;
      return response.close();
    }
    final from = range == null
        ? 0
        : int.parse(range.substring('bytes='.length, range.length - 1));
    if (range != null) {
      response.statusCode = 206;
      response.headers.set(
        'content-range',
        'bytes $from-${body.length - 1}/${body.length}',
      );
    }
    var data = body.sublist(from);
    if (spoil) data = Uint8List.fromList(data)..[data.length ~/ 2] ^= 1;
    response.contentLength = data.length;
    if (cuts > 0) {
      cuts--;
      final socket = await response.detachSocket();
      socket.add(data.sublist(0, data.length ~/ 2));
      await socket.flush();
      socket.destroy();
      return;
    }
    response.add(data);
    await response.close();
  }
}

Uint8List sound(int seed) => Uint8List.fromList([
  0xff, 0xfb, 0xe4, 0x44, //
  for (var i = 0; i < 200000 + seed; i++) (i * 31 + seed) % 256,
]);
String hashOf(Uint8List bytes) => sha256.convert(bytes).toString();

void main() {
  final rain = [sound(1), sound(2), sound(3), sound(4)];
  final wind = [sound(5)];
  late Directory root;
  late Files files;

  ContentCatalog catalog() => ContentCatalog.parse(
    Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'schema': 2,
          'mode': 'store',
          'version': 1,
          'minAppVersion': '0.1.0',
          'packs': [
            for (final (id, sounds, product) in [
              ('rain', rain, null),
              ('wind', wind, 'sonvella_premium_monthly'),
            ])
              {
                'id': id,
                'windows': id,
                'title': id,
                'bytes': sounds.fold(0, (sum, s) => sum + s.length),
                'dependencies': <String>[],
                'productId': product,
                'basePlanId': product == null ? null : 'monthly',
              },
          ],
          'assets': [
            for (final (pack, sounds) in [('rain', rain), ('wind', wind)])
              for (final (i, bytes) in sounds.indexed)
                {
                  'id': '$pack-$i',
                  'version': 1,
                  'pack': pack,
                  'title': '$pack $i',
                  'category': 'natural',
                  'sha256': hashOf(bytes),
                  'bytes': bytes.length,
                  'codec': 'mp3',
                  'mime': 'audio/mpeg',
                  'channels': 2,
                  'sampleRate': 48000,
                  'frames': 48000,
                  'author': 'Someone',
                  'credit': 'Someone',
                  'license': 'CC0-1.0',
                  'source': 'https://example.com/',
                },
          ],
        }),
      ),
    ),
    'windows',
    false,
  );

  WindowsContentProvider provider() => WindowsContentProvider(
    catalog: catalog(),
    root: Directory('${root.path}/packs'),
    source: Uri.parse('http://127.0.0.1:${files.server.port}/sonvella/x/'),
    wait: (_) => const Duration(milliseconds: 5),
    stall: const Duration(seconds: 5),
  );

  Future<PackStatus> settled(WindowsContentProvider store, String id) async {
    for (var i = 0; i < 1000; i++) {
      final status = (await store.status([id]))[id]!;
      if (!status.active) return status;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    throw StateError('still downloading');
  }

  setUp(() async {
    root = Directory.systemTemp.createTempSync('sonvella-packs');
    files = Files(await HttpServer.bind(InternetAddress.loopbackIPv4, 0), {
      for (final bytes in [...rain, ...wind]) '${hashOf(bytes)}.mp3': bytes,
    });
  });
  tearDown(() async {
    await files.server.close(force: true);
    root.deleteSync(recursive: true);
  });

  test('a collection downloads, then plays without the network', () async {
    final store = provider();
    final delivery = ContentDelivery(store.catalog, store);
    final track = store.catalog.assets.first;
    expect((await store.status(['rain']))['rain']!.state, PackState.missing);
    expect(await delivery.local(track), isNull);
    await delivery.request([store.catalog.packs['rain']!]);
    expect((await store.status(['rain']))['rain']!.active, true);
    expect((await settled(store, 'rain')).state, PackState.ready);
    // A second try would answer 404.
    files.stop = true;

    final again = provider();
    final file = await ContentDelivery(again.catalog, again).local(track);
    expect(File(file!.path!).readAsBytesSync(), rain.first);
    expect(File('${root.path}/packs/rain/wanted').existsSync(), false);
  });

  test('a cut connection goes on from the bytes already here', () async {
    files.cuts = 3;
    final store = provider();
    await store.request(['wind']);
    expect((await settled(store, 'wind')).state, PackState.ready);
    final size = wind.first.length;
    expect(files.ranges.first, isNull);
    expect(files.ranges[1], 'bytes=${size ~/ 2}-');
    expect(files.ranges, hasLength(4));
  });

  test('a closed app goes on with the same collection next time', () async {
    files.cuts = 1;
    files.stop = false;
    final folder = Directory('${root.path}/packs/wind')
      ..createSync(recursive: true);
    File('${folder.path}/wanted').writeAsStringSync('');
    File('${folder.path}/${hashOf(wind.first)}.mp3.part')
        .writeAsBytesSync(wind.first.sublist(0, 1000));
    final locked = provider();
    await locked.resume((_) async => false);
    expect((await locked.status(['wind']))['wind']!.state, PackState.missing);
    final open = await locked.status(['wind'], online: true);
    expect(open['wind']!.total, wind.first.length - 1000);
    final store = provider();
    await store.resume((_) async => true);
    expect((await settled(store, 'wind')).state, PackState.ready);
    expect(files.ranges.first, 'bytes=1000-');
  });

  test('a spoiled file never becomes a recording', () async {
    files.spoil = true;
    final store = provider();
    await store.request(['wind']);
    expect((await settled(store, 'wind')).state, PackState.failed);
    expect(
      Directory('${root.path}/packs/wind').listSync().where(
        (file) => file.path.endsWith('.mp3') || file.path.endsWith('ready'),
      ),
      isEmpty,
    );
    files.spoil = false;
    await store.request(['wind']);
    expect((await settled(store, 'wind')).state, PackState.ready);
  });

  test('files the server lacks end as a failure, not a wait', () async {
    files.stop = true;
    final store = provider();
    await store.request(['rain']);
    expect((await settled(store, 'rain')).state, PackState.failed);
  });

  test('cancel leaves nothing behind; remove frees the space', () async {
    final store = provider();
    await store.request(['rain', 'wind']);
    expect((await store.status(['wind']))['wind']!.cancellable, true);
    await store.cancel(['rain', 'wind']);
    for (final id in ['rain', 'wind']) {
      expect((await store.status([id]))[id]!.state, PackState.cancelled);
      expect(Directory('${root.path}/packs/$id').existsSync(), false);
    }
    await store.request(['rain']);
    expect((await settled(store, 'rain')).state, PackState.ready);
    await store.remove('rain');
    expect((await store.status(['rain']))['rain']!.state, PackState.missing);
    expect(Directory('${root.path}/packs').listSync(), isEmpty);
  });

  test('a recording in use keeps its whole collection', () async {
    final store = provider();
    await store.request(['wind']);
    await settled(store, 'wind');
    final path = await store.path(
      'wind',
      store.catalog.assets.last.path,
      wind.first.length,
    );
    final playing = File(path!).openSync();
    await expectLater(
      store.remove('wind'),
      throwsA(isA<FileSystemException>()),
    );
    playing.closeSync();
    expect((await settled(store, 'wind')).state, PackState.ready);
    await store.remove('wind');
  }, skip: !Platform.isWindows);

  test('Windows asks the Microsoft Store and keeps no lease', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final calls = <MethodCall>[];
    Object? owned;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(StoreContentProvider.channel, (
      call,
    ) async {
      calls.add(call);
      return switch (call.method) {
        'entitled' => owned,
        'offer' => {
          'title': 'Sonvella Premium',
          'plans': [
            {
              'id': 'monthly',
              'price': r'US$4.99',
              'micros': 4990000,
              'currency': 'USD',
              'period': 'P1M',
            },
            {
              'id': 'yearly',
              'price': r'US$29.99',
              'micros': 29990000,
              'currency': 'USD',
              'period': 'P1Y',
            },
          ],
        },
        'purchase' => 'active',
        _ => null,
      };
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        StoreContentProvider.channel,
        null,
      ),
    );
    final store = provider();
    final pack = store.catalog.packs['wind']!;
    // Offline and unknown: locked, and Restore says the store was not reached.
    expect(await store.subscriptionAccess(pack.productId!), (
      active: false,
      storeReached: false,
    ));
    owned = false;
    expect(await store.subscriptionAccess(pack.productId!), (
      active: false,
      storeReached: true,
    ));
    await expectLater(
      ContentDelivery(store.catalog, store).request([pack]),
      throwsA(isA<ContentLocked>()),
    );
    final offer = await store.offer(pack);
    expect(offer!.preselected.id, 'yearly');
    expect(offer.yearlySaving, 49);
    expect(await store.purchase(pack, plan: 'yearly'), 'active');
    expect((calls.last.arguments as Map)['basePlan'], 'yearly');
    owned = true;
    expect(await store.entitled(pack.productId!), true);
  });
}
