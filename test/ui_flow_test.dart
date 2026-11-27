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
import 'package:sonvella/session.dart';
import 'package:sonvella/sync/drive_sync.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _Audio implements AudioBackend {
  @override
  Future<void> resume(void Function() interrupted) async {}
  @override
  Future<void> pause() async {}
  @override
  void setLayer(int index, double gain) {}
  @override
  void setMaster(double gain) {}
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

class _Packs implements ContentDeliveryProvider {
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
  Future<bool> entitled(String productId) async => false;
}

ContentDelivery _delivery() {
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
      pack('harbour', 'Harbour at night', 24800088, []),
    ],
    'assets': [
      asset('rain_terrace', 'terrace', 'Summer rain on concrete', 10560044),
      asset('rain_window', 'window', 'Rain against a windowpane', 1920044),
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
    _Packs(),
  );
}

class _Memory implements SettingsStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async => this.value = value;
}

Future<void> _fonts() async {
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    }
    await loader.load();
  }

  final root = Platform.environment['FLUTTER_ROOT'];
  await load('DM Sans', ['assets/fonts/DMSans.ttf']);
  await load('Baskervville', ['assets/fonts/Baskervville.ttf']);
  if (root != null) {
    await load('MaterialIcons', [
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    ]);
  }
}

ListeningSession _session() {
  final session = ListeningSession(_Audio(), _Memory());
  session.saveMix('Evening, window open');
  session.changeGain(1, .52);
  session.saveMix('Reading at the desk');
  session.toggleFavorite();
  return session;
}

final _shots = Directory(Platform.environment['SHOTS_DIR'] ?? 'build/ui-shots');

Future<void> _boot(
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
        session: session ?? _session(),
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
    final context = tester.element(find.byType(Shell));
    await precacheImage(const AssetImage(artPath), context);
    await precacheImage(const AssetImage(ariaArtPath), context);
  });
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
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
    _shots.createSync(recursive: true);
    File('${_shots.path}/$name.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(_fonts);
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // Cached asset futures belong to the previous test's fake clock.
    rootBundle.clear();
    PaintingBinding.instance.imageCache.clear();
  });

  const sizes = {
    'phone': Size(390, 844),
    'tablet': Size(840, 1100),
    'desktop': Size(1280, 800),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('screens at $name width', (tester) async {
      await _boot(tester, size: size, route: '/listen');
      await _shot(tester, '$name-1-stage');
      if (name == 'phone') {
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -620),
        );
        await _settle(tester);
        await _shot(tester, '$name-2-stage-mixer');
      }
      await tester.tap(find.byTooltip('Close player'));
      await _settle(tester);
      await _shot(tester, '$name-3-library');
      await tester.tap(find.text('Rituals').last);
      await _settle(tester);
      await _shot(tester, '$name-4-rituals');
      await tester.tap(find.text('Settings').last);
      await _settle(tester);
      final sync = tester.widget<Sonvella>(find.byType(Sonvella)).sync;
      sync
        ..phase = DriveSyncPhase.ready
        ..account = 'listener@example.com'
        ..lastSync = DateTime.now().subtract(const Duration(minutes: 4));
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      sync.notifyListeners();
      await _settle(tester);
      await _shot(tester, '$name-5-settings');
    });
  }

  testWidgets('Vietnamese stage', (tester) async {
    final session = _session()..changeLocale('vi');
    await _boot(
      tester,
      size: sizes['phone']!,
      route: '/listen',
      session: session,
    );
    await _shot(tester, 'phone-6-stage-vi');
  });

  testWidgets('sleep timer sheet', (tester) async {
    final session = _session();
    await _boot(
      tester,
      size: sizes['phone']!,
      route: '/listen',
      session: session,
    );
    await tester.tap(find.byTooltip('Sleep timer').last);
    await _settle(tester);
    await _shot(tester, 'phone-7-timer-sheet');
    await tester.tap(find.text('45 min'));
    await _settle(tester);
    expect(session.sleepEnd, isNotNull);
    await _shot(tester, 'phone-8-timer-running');
    session.setSleep(null);
  });

  testWidgets('the stage collapses and back walks home', (tester) async {
    final session = _session();
    await _boot(
      tester,
      size: sizes['phone']!,
      route: '/listen',
      session: session,
    );
    expect(find.byTooltip('Close player'), findsOneWidget);
    // Android back: collapse the stage, then leave Rituals for Library.
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('Collection'), findsOneWidget);
    await tester.tap(find.text('Rituals').last);
    await _settle(tester);
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('Collection'), findsOneWidget);
    // Opening a row plays it and brings the stage back.
    await tester.tap(find.text('Field wind').first);
    await _settle(tester);
    expect(session.selectedLayer, 1);
    expect(find.byTooltip('Close player'), findsOneWidget);
  });

  testWidgets('a strand is the slider and a saved mix reloads', (tester) async {
    final session = _session();
    await _boot(
      tester,
      size: sizes['desktop']!,
      route: '/listen',
      session: session,
    );
    final rain = find.bySemanticsLabel('Rainfall');
    expect(rain, findsWidgets);
    final strand = find.byType(Slider).first;
    await tester.tapAt(tester.getTopLeft(strand) + const Offset(30, 22));
    await _settle(tester);
    expect(session.gains[0], lessThan(.2));
    await tester.tap(find.text('Mute').first);
    await _settle(tester);
    expect(session.muted.contains(0), isTrue);
    await tester.tap(find.text('Reset levels'));
    await _settle(tester);
    expect(session.gains, defaultGains);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(tester);
    await tester.tap(find.text('Reading at the desk'));
    await _settle(tester);
    expect(session.gains[1], closeTo(.52, .001));
  });

  testWidgets('reduced motion opens and closes without travel', (tester) async {
    await _boot(
      tester,
      size: sizes['phone']!,
      route: '/library',
      reduceMotion: true,
    );
    expect(find.text('Collection'), findsOneWidget);
    final semantics = tester.ensureSemantics();
    await tester.tap(find.bySemanticsLabel(RegExp('Open player')).first);
    await tester.pump();
    semantics.dispose();
    expect(find.byTooltip('Close player'), findsOneWidget);
    await tester.tap(find.byTooltip('Close player'));
    await tester.pump();
    expect(
      tester
          .widget<IgnorePointer>(
            find
                .ancestor(
                  of: find.byTooltip('Close player'),
                  matching: find.byType(IgnorePointer),
                )
                .first,
          )
          .ignoring,
      isTrue,
    );
  });

  testWidgets('library search folds Vietnamese marks', (tester) async {
    final session = _session()..changeLocale('vi');
    await _boot(
      tester,
      size: sizes['phone']!,
      route: '/library',
      session: session,
    );
    await tester.enterText(find.byType(TextField), 'mua');
    await _settle(tester);
    await _shot(tester, 'phone-9-library-search-vi');
    await tester.enterText(find.byType(TextField), 'zzz');
    await _settle(tester);
    expect(find.text('Hiện tất cả'), findsOneWidget);
  });

  testWidgets('downloads and storage', (tester) async {
    await _boot(
      tester,
      size: sizes['phone']!,
      route: '/library',
      content: _delivery(),
    );
    await tester.ensureVisible(find.text('Collections to download'));
    await _settle(tester);
    await tester.tap(find.text('Collections to download'));
    await _settle(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await _settle(tester);
    await tester.tap(find.text('Show recordings').last);
    await _settle(tester);
    await _shot(tester, 'phone-10-downloads');
    expect(find.text('Available offline'), findsOneWidget);
    await tester.pageBack();
    await _settle(tester);
    expect(find.text('Collection'), findsOneWidget);
  });
}
