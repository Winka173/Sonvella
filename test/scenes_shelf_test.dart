/// The Library's noise and scene shelves, the scene sheet, the bedside clock
/// and the welcome film on screen. Writes pictures to SHOTS_DIR.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/content/catalog.dart';
import 'package:sonvella/content/delivery.dart';
import 'package:sonvella/content/noise.dart';
import 'package:sonvella/content/sound_scenes.dart';
import 'package:sonvella/design.dart' show makeTheme;
import 'package:sonvella/main.dart';
import 'package:sonvella/scene/art.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/strings.dart';
import 'package:sonvella/sync/drive_sync.dart';
import 'package:sonvella/ui/bed_clock.dart';
import 'package:sonvella/ui/shelves.dart';
import 'package:sonvella/ui/welcome.dart';

import 'download_layers_test.dart' show LayerAudio;
import 'harness.dart';

/// A store with the scenes' packs. [ready] holds installed native ids.
class ScenePacks extends FakePacks {
  final ready = <String>{};
  final requested = <String>[];
  bool premium = false;

  @override
  Future<Map<String, PackStatus>> status(
    List<String> ids, {
    bool online = false,
  }) async => {
    for (final id in ids)
      id: requested.contains(id) && !ready.contains(id)
          ? const PackStatus(
              PackState.downloading,
              received: 40000000,
              total: 158000000,
            )
          : PackStatus(
              ready.contains(id) ? PackState.ready : PackState.missing,
            ),
  };
  @override
  Future<void> request(List<String> ids) async => requested.addAll(ids);
  @override
  Future<bool> entitled(String productId) async => premium;
}

const _packs = {
  'free_cozy_1': ('Cozy Essentials I', 158, ['hearth_fire']),
  'free_cozy_2': ('Cozy Essentials II', 143, ['bsb-2727']),
  'cozy_library': ('Libraries', 25, ['fs-686442']),
  'cozy_fireplace': ('Fireplaces', 45, ['hearth_pagdev']),
  'worlds_medieval_2': ('Medieval Worlds II', 116, ['fs-695295']),
  'worlds_science_fiction': (
    'Science Fiction',
    119,
    ['fs-715175', 'oga-space-flight-sound-effects-spaceflight12'],
  ),
  'worlds_cyberpunk': ('Cyberpunk', 95, ['fs-744003']),
  'cozy_transportation': ('Trains and Boats', 93, ['anchored_cabin']),
  'nature_rain': ('Rain', 92, ['rain_on_tent']),
  'nature_thunder_storm': ('Thunder', 41, ['fs-107518']),
};

/// Each recording's share of its pack, a whole number of PCM frames.
int _bytes(int size, int count) => size * 1000000 ~/ count ~/ 4 * 4;

ContentDelivery sceneDelivery(ContentDeliveryProvider provider) {
  var n = 0;
  return ContentDelivery(
    ContentCatalog.parse(
      Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'schema': 2,
            'mode': 'development',
            'version': 1,
            'minAppVersion': '0.1.0',
            'packs': [
              for (final MapEntry(key: id, value: (title, size, ids))
                  in _packs.entries)
                {
                  'id': id,
                  'title': title,
                  'bytes': _bytes(size, ids.length) * ids.length,
                  'android': id,
                  'apple': 'sonvella.$id',
                  'dependencies': <String>[],
                  'family': 'cozy',
                  'art': 'pack.${id.replaceAll('_', '-')}',
                  if (!id.startsWith('free')) ...{
                    'productId': 'sonvella_premium_monthly',
                    'basePlanId': 'monthly',
                  },
                },
            ],
            'assets': [
              for (final MapEntry(key: pack, value: (_, size, ids))
                  in _packs.entries)
                for (final id in ids)
                  {
                    'id': id,
                    'pack': pack,
                    'title': 'Recording $id',
                    'category': 'Nature',
                    'sha256': '${n++}'.padLeft(64, 'a'),
                    'version': 1,
                    'bytes': _bytes(size, ids.length),
                    'sampleRate': 48000,
                    'frames': (_bytes(size, ids.length) - 44) ~/ 4,
                    'codec': 'flac',
                    'mime': 'audio/flac',
                    'channels': 2,
                    'source': 'https://example.com/$id',
                    'author': 'Field recordist',
                    'credit': 'Field recordist',
                    'license': 'CC0-1.0',
                  },
            ],
          }),
        ),
      ),
      'android',
      true,
    ),
    provider,
  );
}

Future<void> warm(WidgetTester tester) async {
  await tester.runAsync(() async {
    final context = tester.element(find.byType(Shell));
    for (final scene in soundScenes) {
      await precacheImage(AssetImage(sceneCover(scene.art).path), context);
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
  });
  await settle(tester);
}

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);
  final haveNoise = File(NoiseColor.white.file).existsSync();

  for (final (name, size, scale, code) in [
    ('phone', const Size(390, 844), 1.0, 'en'),
    ('small-vi', const Size(320, 640), 1.0, 'vi'),
    ('small-de-large', const Size(320, 640), 2.0, 'de'),
    ('phone-ar', const Size(390, 844), 1.0, 'ar'),
    ('landscape', const Size(740, 360), 1.0, 'en'),
    ('tablet', const Size(840, 1100), 1.0, 'en'),
    ('desktop', const Size(1440, 900), 1.0, 'en'),
  ]) {
    testWidgets('the shelves lay out at $name', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final session = sampleSession()..changeLocale(code);
      await boot(
        tester,
        size: size,
        route: '/library',
        session: session,
        content: sceneDelivery(ScenePacks()),
      );
      await warm(tester);
      expect(find.byType(NoiseShelf), findsOneWidget);
      await shot(tester, 'shelves-$name');
      if (name == 'landscape' || scale > 1) {
        await tester.ensureVisible(find.byType(SceneShelf));
        await settle(tester);
        await shot(tester, 'shelves-$name-2');
      }
      await tester.ensureVisible(find.byKey(const ValueKey('all-scenes')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('all-scenes')));
      await settle(tester);
      await shot(tester, 'scenes-$name');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('without store packs only the scenes in the app show', (
    tester,
  ) async {
    await boot(tester, size: const Size(390, 844), route: '/library');
    expect(find.byKey(const ValueKey('scene-attic_rain')), findsOneWidget);
    expect(find.byKey(const ValueKey('scene-piano_window')), findsOneWidget);
    expect(find.byKey(const ValueKey('scene-winter_hearth')), findsNothing);
    expect(find.byKey(const ValueKey('all-scenes')), findsNothing);
  });

  testWidgets('a scene plays on the stage; Play there pauses and resumes it', (
    tester,
  ) async {
    final session = ListeningSession(FakeAudio(), MemoryStore());
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/library',
      session: session,
    );
    await warm(tester);
    await tester.tap(find.byKey(const ValueKey('scene-attic_rain')));
    await settle(tester);
    expect(session.playing, isTrue);
    expect(find.byTooltip('Close player'), findsOneWidget);
    expect(find.text('Rain on the attic roof'), findsWidgets);
    await shot(tester, 'stage-scene');
    await tester.tap(find.widgetWithText(FilledButton, 'Pause'));
    await settle(tester);
    expect(session.playing, isFalse);
    await tester.tap(find.widgetWithText(FilledButton, 'Resume'));
    await settle(tester);
    expect(session.playing, isTrue);
    expect(session.playingScene?.id, 'attic_rain');
    // Kept under Favourites as itself, not as the Rain Observatory.
    await tester.tap(find.byTooltip('Save to favorites').hitTestable().first);
    await settle(tester);
    expect(session.isFavorite(null), isFalse);
    expect(session.isFavoriteDownload('scene-attic_rain'), isTrue);
    await tester.tap(find.byTooltip('Close player'));
    await settle(tester);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Favorites'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Favorites'));
    await settle(tester);
    expect(find.byKey(const ValueKey('row-attic_rain')), findsOneWidget);
  });

  testWidgets('a free scene downloads from its sheet and then plays', (
    tester,
  ) async {
    final packs = ScenePacks();
    final session = ListeningSession(FakeAudio(), MemoryStore());
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/library',
      session: session,
      content: sceneDelivery(packs),
    );
    await warm(tester);
    final card = find.byKey(const ValueKey('scene-winter_hearth'));
    await tester.ensureVisible(card);
    await settle(tester);
    await tester.tap(card);
    await settle(tester);
    await shot(tester, 'sheet-download');
    expect(find.textContaining('158.0\u00a0MB'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('scene-download')));
    await settle(tester);
    expect(packs.requested, ['free_cozy_1']);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await shot(tester, 'sheet-downloading');
    packs.ready.add('free_cozy_1');
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.byKey(const ValueKey('scene-play')), findsOneWidget);
    expect(session.playing, isFalse);
    Navigator.of(tester.element(find.byType(SceneSheet))).pop();
    await settle(tester);
  });

  testWidgets('a Premium scene says so and leads to its collection', (
    tester,
  ) async {
    final packs = ScenePacks();
    await boot(
      tester,
      size: const Size(320, 640),
      route: '/library',
      content: sceneDelivery(packs),
    );
    await warm(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('all-scenes')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('all-scenes')));
    await settle(tester);
    final card = find.byKey(const ValueKey('scene-storm_tent'));
    await tester.scrollUntilVisible(
      card,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(card);
    await settle(tester);
    await tester.tap(card);
    await settle(tester);
    await shot(tester, 'sheet-premium');
    expect(find.byKey(const ValueKey('scene-download')), findsNothing);
    final unlock = find.byKey(const ValueKey('scene-unlock'));
    await tester.ensureVisible(unlock);
    await tester.tap(unlock);
    await settle(tester);
    expect(packs.requested, isEmpty);
    expect(find.text('Rain'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('noise starts from the shelf with one touch and stops', (
    tester,
  ) async {
    final session = ListeningSession(LayerAudio(), MemoryStore());
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/library',
      session: session,
    );
    Future<void> touch() async {
      await tester.tap(find.byKey(const ValueKey('noise-white')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await settle(tester);
    }

    await touch();
    expect(session.playing, isTrue);
    expect(session.downloadedTrack?.id, 'noise-white');
    // It stays in the Library; the bar below names it.
    expect(find.byTooltip('Close player').hitTestable(), findsNothing);
    await shot(tester, 'noise-playing');
    await touch();
    expect(session.playing, isFalse);
  }, skip: !haveNoise);

  for (final (name, size) in [
    ('phone', const Size(390, 844)),
    ('small', const Size(320, 568)),
    ('landscape', const Size(844, 390)),
    ('desktop', const Size(1280, 800)),
  ]) {
    testWidgets('the bedside clock rests dim, wakes and closes at $name', (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        const BasicMessageChannel<Object?>(
          'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
          StandardMessageCodec(),
        ),
        (_) async => <Object?>[null],
      );
      final session = sampleSession();
      await session.start();
      session.setSleep(const Duration(minutes: 30));
      await boot(tester, size: size, route: '/library', session: session);
      openBedClock(tester.element(find.byType(NoiseShelf)), session);
      await settle(tester);
      await shot(tester, 'clock-$name-awake');
      double glow() => tester
          .widget<AnimatedOpacity>(find.byKey(const ValueKey('clock-glow')))
          .opacity;
      expect(glow(), greaterThan(.6));
      await tester.pump(const Duration(seconds: 7));
      await settle(tester);
      expect(glow(), bedClockGlow[1]);
      await shot(tester, 'clock-$name');
      // The first touch only wakes it: nothing hidden is pressed.
      await tester.tapAt(tester.getCenter(find.byType(BedClock)));
      await settle(tester);
      expect(session.playing, isTrue);
      await tester.tap(find.byKey(const ValueKey('close-clock')));
      await settle(tester);
      expect(find.byType(BedClock), findsNothing);
      session.setSleep(null);
      expect(tester.takeException(), isNull);
    });
  }

  test('the clock never rests in one place', () {
    final places = {for (var m = 0; m < 60; m++) bedClockDrift(m)};
    expect(places, hasLength(60));
    expect(places.every((p) => p.dx.abs() <= 26 && p.dy.abs() <= 34), isTrue);
  });

  Future<void> film(
    WidgetTester tester, {
    required Size size,
    String code = 'en',
    double scale = 1,
    bool still = false,
    VoidCallback? onDone,
    bool packs = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() => ArtShelf.instance.load(rootBundle));
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('app'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: makeTheme(),
          locale: localeOf(code),
          supportedLocales: [
            for (final code in sonvellaLanguages) localeOf(code),
          ],
          localizationsDelegates: const [
            Strings.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: still,
              textScaler: TextScaler.linear(scale),
            ),
            child: child!,
          ),
          home: WelcomePage(onDone: onDone ?? () {}, packs: packs),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump();
    }
  }

  testWidgets('the film plays itself to its last page and only then waits', (
    tester,
  ) async {
    var done = 0;
    await film(tester, size: const Size(390, 844), onDone: () => done++);
    for (var i = 0; i <= 52; i++) {
      if (i % 2 == 0) {
        await shot(tester, 'film-${'$i'.padLeft(2, '0')}');
      }
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.text('Open Sonvella'), findsOneWidget);
    expect(done, 0);
    await tester.pump(const Duration(seconds: 20));
    expect(done, 0);
    await tester.tap(find.byKey(const ValueKey('welcome-next')));
    expect(done, 1);
  });

  testWidgets('a hand on it stops the film turning; Skip closes it', (
    tester,
  ) async {
    var done = 0;
    await film(tester, size: const Size(390, 844), onDone: () => done++);
    await tester.tap(find.byKey(const ValueKey('welcome-next')));
    // The second half of a double tap is not another page.
    await tester.tap(find.byKey(const ValueKey('welcome-next')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 20));
    await tester.pump(const Duration(seconds: 20));
    expect(find.text('Mix it the way you like'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('welcome-skip')));
    expect(done, 1);
  });

  for (final (name, size, code, scale) in [
    ('small-de', const Size(320, 568), 'de', 1.0),
    ('small-ur', const Size(320, 568), 'ur', 1.0),
    ('large-text', const Size(360, 640), 'uk', 2.0),
    ('landscape', const Size(844, 390), 'fr', 1.0),
    ('desktop', const Size(1280, 800), 'en', 1.0),
  ]) {
    testWidgets('the film rests whole without motion at $name', (tester) async {
      await film(tester, size: size, code: code, scale: scale, still: true);
      for (var page = 1; page <= 4; page++) {
        await shot(tester, 'film-$name-$page');
        if (page < 4) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 420)),
          );
          await tester.tap(find.byKey(const ValueKey('welcome-next')));
          await tester.pump(const Duration(milliseconds: 400));
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the app opens on the film once, then on the Library', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Sonvella(
        session: ListeningSession(FakeAudio(), MemoryStore()),
        sync: DriveSyncController(),
        welcome: true,
      ),
    );
    for (
      var i = 0;
      i < 20 && find.byType(WelcomePage).evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    expect(await welcomeSeen(), isFalse);
    await tester.tap(find.byKey(const ValueKey('welcome-skip')));
    await settle(tester);
    expect(find.byType(WelcomePage), findsNothing);
    expect(find.byType(NoiseShelf), findsOneWidget);
    expect(await welcomeSeen(), isTrue);
  });
}
