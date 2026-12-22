/// Shared by the UI tests: fake audio and packs, fonts, boot and shots.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/audio_transport.dart';
import 'package:sonvella/content/catalog.dart';
import 'package:sonvella/content/delivery.dart';
import 'package:sonvella/design.dart';
import 'package:sonvella/main.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/scene/art.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/sync/drive_sync.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class FakeAudio implements AudioBackend {
  void Function({bool temporary})? interrupted;
  void Function()? interruptionEnded;

  /// Every pause the session asked for: true kept the audio focus.
  final pauses = <bool>[];

  /// A call has the sound: Play is turned down.
  bool held = false;
  @override
  Future<void> resume(
    void Function({bool temporary}) interrupted, [
    void Function()? interruptionEnded,
  ]) async {
    this.interrupted = interrupted;
    this.interruptionEnded = interruptionEnded;
    if (held) throw const AudioHeld();
  }

  @override
  Future<void> pause({bool keepFocus = false}) async => pauses.add(keepFocus);
  @override
  void setLayer(int index, double gain) {}
  double? master;
  @override
  void setMaster(double gain) => master = gain;
  @override
  void setSheltered(bool sheltered) {}
  @override
  Future<void> useRain(RainEdition edition) async {}
  @override
  Duration position(int index) => const Duration(seconds: 47);
  @override
  Duration duration(int index) =>
      index == 2 ? const Duration(minutes: 3, seconds: 48) : Duration.zero;
  @override
  void seek(int index, Duration position) {}
  @override
  Future<void> close() async {}
}

class FakePacks implements ContentDeliveryProvider {
  /// Free device storage the fake store reports; null when unknown.
  static int? space;

  /// Whether the fake store account holds the premium subscription.
  static bool subscribed = false;

  @override
  Future<int?> availableBytes() async => space;
  @override
  bool get canCancel => true;
  @override
  bool get canConfirm => false;
  @override
  Future<Map<String, PackStatus>> status(
    List<String> ids, {
    bool online = false,
  }) async => {
    for (final id in ids)
      id: switch (id) {
        'rain_terrace' => const PackStatus(PackState.ready),
        'rain_window' => const PackStatus(
          PackState.downloading,
          received: 820000,
          total: 1920044,
          cancellable: true,
        ),
        _ => const PackStatus(PackState.missing),
      },
  };
  @override
  Future<void> request(List<String> ids) async {}
  @override
  Future<void> cancel(List<String> ids) async {}
  @override
  Future<void> confirm() async {}
  @override
  Future<void> remove(String id) async {}
  @override
  Future<Uint8List?> read(String pack, String path, int maxBytes) async => null;
  @override
  Future<String?> path(String pack, String path, int bytes) async => null;
  @override
  Future<bool> entitled(String productId) async => subscribed;
}

ContentDelivery fakeDelivery([
  ContentDeliveryProvider? provider,
  bool nature = false,
]) {
  Map<String, Object> pack(
    String id,
    String title,
    int bytes,
    List<String> deps,
  ) => {
    'id': id,
    'title': title,
    'bytes': bytes,
    'android': 'rain_$id',
    'apple': 'sonvella.rain.$id',
    'dependencies': deps,
    'family': 'natural',
  };
  Map<String, Object> asset(String id, String pack, String title, int bytes) =>
      {
        'id': id,
        'pack': pack,
        'title': title,
        'category': 'Nature',
        'sha256': id.codeUnits
            .fold('', (h, c) => h + c.toRadixString(16))
            .padRight(64, '0')
            .substring(0, 64),
        'version': 1,
        'bytes': bytes,
        'sampleRate': 48000,
        'frames': (bytes - 44) ~/ 4,
        'codec': 'pcm_s16le',
        'mime': 'audio/wav',
        'channels': 2,
        'source': 'https://example.com/$id',
        'author': 'Field recordist',
        'credit': 'Field recordist',
        'license': 'CC0-1.0',
      };
  final data = {
    'schema': 2,
    'mode': 'development',
    'version': 1,
    'minAppVersion': '0.1.0',
    'packs': [
      pack('terrace', 'Terrace rain', 10560044, []),
      pack('window', 'Window rain', 1920044, ['terrace']),
      if (nature) pack('weather', 'Weather recordings', 1920044, []),
      {
        ...pack('harbour', 'Harbour at night', 24800088, []),
        'titles': {'en': 'Harbour at night', 'vi': 'Bến cảng về đêm'},
        'art': 'pack.nature-rain',
        'family': 'cozy',
        'productId': 'sonvella_premium_monthly',
        'basePlanId': 'monthly',
      },
    ],
    'assets': [
      asset('rain_terrace', 'terrace', 'Summer rain on concrete', 10560044),
      asset('rain_window', 'window', 'Rain against a windowpane', 1920044),
      if (nature) asset('fs-717845', 'weather', 'Dry rolling thunder', 1920044),
      asset('harbour_bell', 'harbour', 'Harbour bell and rigging', 12400044),
      asset('harbour_rain', 'harbour', 'Rain on the quay', 12400044),
    ],
  };
  return ContentDelivery(
    ContentCatalog.parse(
      Uint8List.fromList(utf8.encode(jsonEncode(data))),
      'android',
      true,
    ),
    provider ?? FakePacks(),
  );
}

class MemoryStore implements SettingsStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async => this.value = value;
}

Future<void> loadFonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  final root = Platform.environment['FLUTTER_ROOT'];
  await load('Be Vietnam Pro', [
    for (final w in ['Regular', 'Medium', 'SemiBold'])
      'assets/fonts/BeVietnamPro-$w.ttf',
  ]);
  await load('Spectral', [
    'assets/fonts/Spectral-Light.ttf',
    'assets/fonts/Spectral-Regular.ttf',
  ]);
  if (root != null) {
    await load('MaterialIcons', [
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    ]);
  }
}

ListeningSession sampleSession() {
  final session = ListeningSession(FakeAudio(), MemoryStore());
  session.saveMix('Evening, window open');
  session.changeGain(1, .52);
  session.saveMix('Reading at the desk');
  session.toggleFavorite();
  return session;
}

final shotsDir = Directory(
  Platform.environment['SHOTS_DIR'] ?? 'build/ui-shots',
);

Future<void> boot(
  WidgetTester tester, {
  required Size size,
  required String route,
  ListeningSession? session,
  DriveSyncController? sync,
  ContentDelivery? content,
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reduceMotion);
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('app'),
      child: Sonvella(
        session: session ?? sampleSession(),
        sync: sync ?? DriveSyncController(),
        content: content,
        initialRoute: route,
      ),
    ),
  );
  // Localizations load from the asset bundle on a real async gap.
  for (var i = 0; i < 50 && find.byType(Shell).evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.runAsync(() async {
    await ArtShelf.instance.load(rootBundle);
    final context = tester.element(find.byType(Shell));
    await precacheImage(const AssetImage(artPath), context);
    await precacheImage(const AssetImage(ariaArtPath), context);
  });
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    // Let image decodes finish, then paint once more.
    await Future<void>.delayed(const Duration(milliseconds: 60));
  });
  await tester.pump(const Duration(milliseconds: 16));
  final boundary = tester.renderObject(
    find.byKey(const ValueKey('app')),
  ) as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    shotsDir.createSync(recursive: true);
    File('${shotsDir.path}/$name.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// Fresh preferences, asset futures and image cache for each test.
void resetForTest() {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  // Cached asset futures belong to the previous test's fake clock.
  rootBundle.clear();
  PaintingBinding.instance.imageCache.clear();
}
