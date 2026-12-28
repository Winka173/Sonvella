import 'dart:io';

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/main.dart';
import 'package:sonvella/downloaded_layers.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/sync/drive_sync.dart';
import 'package:sonvella/ui/common.dart';
import 'package:sonvella/ui/player.dart';
import 'package:sonvella/ui/settings.dart';

import 'harness.dart';

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  const sizes = {
    'phone': Size(390, 844),
    'tablet': Size(840, 1100),
    'desktop': Size(1280, 800),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('screens at $name width', (tester) async {
      await boot(tester, size: size, route: '/listen');
      await shot(tester, '$name-1-stage');
      if (name == 'phone') {
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -620),
        );
        await settle(tester);
        await shot(tester, '$name-2-stage-mixer');
      }
      await tester.tap(find.byTooltip('Close player'));
      await settle(tester);
      await shot(tester, '$name-3-library');
      await tester.tap(find.text('Rituals').last);
      await settle(tester);
      await shot(tester, '$name-4-rituals');
      await tester.tap(find.text('Settings').last);
      await settle(tester);
      final sync = tester.widget<Sonvella>(find.byType(Sonvella)).sync;
      sync
        ..phase = DriveSyncPhase.ready
        ..account = 'listener@example.com'
        ..lastSync = DateTime.now().subtract(const Duration(minutes: 4));
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      sync.notifyListeners();
      await settle(tester);
      await shot(tester, '$name-5-settings');
    });
  }

  testWidgets('breathing patterns stack at 2x and remain selectable', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await boot(tester, size: const Size(360, 800), route: '/rituals');
    await tester.tap(find.text('Breathe').last);
    await settle(tester);

    final slow = find.text('Gentle · 4 in, 6 out');
    final box = find.text('Box · 4–4–4–4');
    expect(slow, findsOneWidget);
    expect(box, findsOneWidget);
    expect(
      tester.getTopLeft(box).dy,
      greaterThan(tester.getBottomLeft(slow).dy),
    );
    await tester.ensureVisible(box);
    await tester.tap(box);
    await settle(tester);
    expect(
      tester
          .widget<Segmented<bool>>(
            find.ancestor(of: box, matching: find.byType(Segmented<bool>)),
          )
          .value,
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Settings has no disabled downloads action', (tester) async {
    await boot(tester, size: const Size(360, 800), route: '/settings');
    expect(find.text('Downloads & Storage'), findsNothing);
    expect(find.text('Manage downloads and subscription'), findsNothing);
  });

  testWidgets('Vietnamese stage', (tester) async {
    final session = sampleSession()..changeLocale('vi');
    await boot(
      tester,
      size: sizes['phone']!,
      route: '/listen',
      session: session,
    );
    await shot(tester, 'phone-6-stage-vi');
  });

  testWidgets('nature panel browses sounds and opens the required download', (
    tester,
  ) async {
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/library',
      content: fakeDelivery(null, true),
    );
    await tester.ensureVisible(find.text('Listen to nature'));
    await tester.pump();
    await tester.tap(find.text('Listen to nature'));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(ExpansionTile),
        matching: find.text('Window'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Thunder'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Thunder'));
    await settle(tester);
    expect(find.text('First distant rumbles'), findsOneWidget);
    // The ready mixes left for Scenes (29/12); the recordings stay.
    expect(find.text('Before the storm'), findsNothing);
    await shot(tester, 'phone-nature-thunder');
    await tester.ensureVisible(find.text('First distant rumbles'));
    await tester.tap(find.text('First distant rumbles'));
    await settle(tester);
    expect(find.text('Weather recordings'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sleep timer sheet', (tester) async {
    final session = sampleSession();
    await boot(
      tester,
      size: sizes['phone']!,
      route: '/listen',
      session: session,
    );
    await tester.tap(find.byTooltip('Sleep timer').last);
    await settle(tester);
    expect(find.text('Nothing is playing.'), findsOneWidget);
    expect(
      tester
          .widget<OutlinedButton>(find.widgetWithText(OutlinedButton, '45 min'))
          .onPressed,
      isNull,
    );
    await session.start();
    await settle(tester);
    await shot(tester, 'phone-7-timer-sheet');
    await tester.tap(find.text('45 min'));
    await settle(tester);
    expect(session.sleepEnd, isNotNull);
    await shot(tester, 'phone-8-timer-running');
    session.setSleep(null);
  });

  testWidgets('the stage collapses and back walks home', (tester) async {
    final session = sampleSession();
    await boot(
      tester,
      size: sizes['phone']!,
      route: '/listen',
      session: session,
    );
    expect(find.byTooltip('Close player'), findsOneWidget);
    // Android back: collapse the stage, then leave Rituals for Library.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Collection'), findsOneWidget);
    await tester.tap(find.text('Rituals').last);
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Collection'), findsOneWidget);
    // Opening a row plays it and brings the stage back.
    await tester.ensureVisible(find.text('Field wind').first);
    await tester.pump();
    await tester.tap(find.text('Field wind').first);
    await settle(tester);
    expect(session.selectedLayer, 1);
    expect(find.byTooltip('Close player'), findsOneWidget);
  });

  testWidgets(
    'system Back collapses the player opened at /listen before exiting',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final backHandling = <bool>[];
      var exits = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
            backHandling.add(call.arguments as bool);
          } else if (call.method == 'SystemNavigator.pop') {
            exits++;
          }
          return null;
        },
      );
      await boot(
        tester,
        size: sizes['phone']!,
        route: '/listen',
        session: ListeningSession(FakeAudio(), MemoryStore()),
      );

      expect(backHandling, isNotEmpty);
      expect(backHandling.last, isTrue);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await settle(tester);
      expect(find.text('White noise').hitTestable(), findsOneWidget);
      expect(exits, 0);
      expect(backHandling.last, isFalse);

      expect(await tester.binding.handlePopRoute(), isFalse);
      expect(exits, 1);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  testWidgets(
    'the player opened at /listen hides Library semantics until collapsed',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        final session = ListeningSession(FakeAudio(), MemoryStore());
        await boot(
          tester,
          size: sizes['phone']!,
          route: '/listen',
          session: session,
        );

        List<String> semanticLabels() {
          final labels = <String>[];
          void visit(SemanticsNode node) {
            if (node.label.isNotEmpty) labels.add(node.label);
            node.visitChildren((child) {
              visit(child);
              return true;
            });
          }

          visit(tester.getSemantics(find.byType(Sonvella)));
          return labels;
        }

        final openLabels = semanticLabels();
        expect(openLabels, isNot(contains('Collection')));
        expect(openLabels, isNot(contains('Library')));
        expect(openLabels, isNot(contains('Rituals')));
        expect(openLabels, isNot(contains('Settings')));
        // Only the Stage's primary PlayControl and its 3 "Also here" rows are in
        // the accessibility tree — none of the 4 Library rows behind the sheet.
        expect(openLabels.where((l) => l == 'Listen now'), hasLength(4));
        expect(find.text('Collection'), findsNothing);

        await tester.tap(find.bySemanticsLabel('Listen now').first);
        await settle(tester);
        expect(session.playing, isTrue);

        await tester.tap(find.byTooltip('Close player'));
        await settle(tester);
        expect(semanticLabels(), contains('Collection'));
        expect(find.bySemanticsLabel('Collection'), findsOneWidget);
      } finally {
        semantics.dispose();
      }
    },
  );

  for (final width in [840.0, 1280.0]) {
    testWidgets('the mini-player clears the system bar at width $width', (
      tester,
    ) async {
      const height = 700.0;
      const bottomInset = 96.0;
      tester.view.padding = const FakeViewPadding(bottom: bottomInset);
      tester.view.viewPadding = const FakeViewPadding(bottom: bottomInset);
      final session = sampleSession();
      await boot(
        tester,
        size: Size(width, height),
        route: '/library',
        session: session,
      );
      final play = find
          .descendant(
            of: find.byType(PlayerPanel),
            matching: find.byWidgetPredicate(
              (widget) => widget is PlayControl && widget.round,
            ),
          )
          .hitTestable();
      const safeBottom = height - bottomInset;
      expect(tester.getBottomRight(play).dy, lessThanOrEqualTo(safeBottom));
      await tester.tap(play);
      await settle(tester);
      expect(session.playing, isTrue);

      for (final section in ['Rituals', 'Settings']) {
        await tester.tap(find.text(section).first);
        await settle(tester);
        expect(tester.getBottomRight(play).dy, lessThanOrEqualTo(safeBottom));
      }
      await tester.tap(play);
      await settle(tester);
      expect(session.playing, isFalse);
    });
  }

  testWidgets('a strand is the slider and a saved mix reloads', (tester) async {
    final session = sampleSession();
    await boot(
      tester,
      size: sizes['desktop']!,
      route: '/listen',
      session: session,
    );
    final rain = find.bySemanticsLabel('Rainfall');
    expect(rain, findsWidgets);
    final strand = find.byType(Slider).first;
    await tester.tapAt(tester.getTopLeft(strand) + const Offset(30, 22));
    await settle(tester);
    expect(session.gains[0], lessThan(.2));
    await tester.tap(find.byIcon(Icons.volume_off_rounded).first);
    await settle(tester);
    expect(session.muted.contains(0), isTrue);
    await tester.tap(find.text('Reset levels'));
    await settle(tester);
    expect(session.gains, defaultGains);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    await tester.tap(find.text('Reading at the desk'));
    await settle(tester);
    expect(session.gains[1], closeTo(.52, .001));
  });

  testWidgets('reduced motion opens and closes without travel', (tester) async {
    await boot(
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
    final session = sampleSession()..changeLocale('vi');
    await boot(
      tester,
      size: sizes['phone']!,
      route: '/library',
      session: session,
    );
    await tester.enterText(find.byType(TextField), 'mua');
    await settle(tester);
    await shot(tester, 'phone-9-library-search-vi');
    await tester.enterText(find.byType(TextField), 'zzz');
    await settle(tester);
    expect(find.text('Hiện tất cả'), findsOneWidget);
  });

  testWidgets('library search finds a rain variant by name', (tester) async {
    final session = sampleSession();
    await boot(
      tester,
      size: sizes['phone']!,
      route: '/library',
      session: session,
    );
    await tester.enterText(find.byType(TextField), 'gut');
    await settle(tester);
    expect(find.text('Rain'), findsWidgets);
    expect(find.text('Show all'), findsNothing);
  });

  testWidgets('downloads and storage', (tester) async {
    await boot(
      tester,
      size: sizes['phone']!,
      route: '/library',
      content: fakeDelivery(),
    );
    await tester.ensureVisible(find.text('Collections to download'));
    await settle(tester);
    // The Library lists every collection with its access and size.
    expect(find.text('Harbour at night'), findsOneWidget);
    expect(find.text('Premium'), findsOneWidget);
    expect(find.text('Free'), findsNWidgets(2));
    expect(find.textContaining('3 collections · 4 recordings'), findsOneWidget);
    // A pack row shows the pack's own cover painting.
    expect(harbourCover, findsOneWidget);
    await tester.tap(find.text('Collections to download'));
    await settle(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await settle(tester);
    await tester.tap(find.text('Show recordings').last);
    await settle(tester);
    await shot(tester, 'phone-10-downloads');
    expect(find.text('Offline'), findsOneWidget);
    // Each pack card shows its own cover.
    expect(harbourCover, findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    expect(find.text('Collection'), findsOneWidget);
  });

  testWidgets('a full disk says so where the listener is looking', (
    tester,
  ) async {
    FakePacks.space = 1000;
    FakePacks.subscribed = true;
    addTearDown(() {
      FakePacks.space = null;
      FakePacks.subscribed = false;
    });
    await boot(
      tester,
      size: sizes['phone']!,
      route: '/library',
      content: fakeDelivery(),
    );
    await tester.ensureVisible(find.text('Collections to download'));
    await settle(tester);
    await tester.tap(find.text('Collections to download'));
    await settle(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await settle(tester);
    // The premium pack sits below the fold, away from the page's result line.
    final download = find.byKey(const ValueKey('download-harbour'));
    await tester.ensureVisible(download);
    await settle(tester);
    await tester.tap(download);
    await settle(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.textContaining('Not enough free storage'),
      ),
      findsOneWidget,
    );
    // No size dialog was opened: the store was never asked.
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('downloaded recordings in the mixer and the Library', (
    tester,
  ) async {
    final session = sampleSession();
    // A mix synced from a device that had these collections downloaded.
    final synced = SavedMix(
      'Synced',
      [.5, .3, .1],
      downloads: const [
        MixDownload('rain_terrace', .5),
        MixDownload('harbour_bell', .4),
      ],
    );
    session.mixes.add(synced);
    await session.loadMix(synced);
    session.toggleFavoriteDownload('harbour_bell');
    await boot(
      tester,
      size: sizes['desktop']!,
      route: '/listen',
      session: session,
      content: fakeDelivery(),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await settle(tester);
    // Each layer keeps its level and says what it needs here.
    expect(find.text('Summer rain on concrete'), findsOneWidget);
    expect(find.text('Harbour bell and rigging'), findsOneWidget);
    expect(
      find.text('Not downloaded here. Download it again.'),
      findsOneWidget,
    );
    expect(find.text('Needs Premium'), findsOneWidget);
    expect(find.text('Add a downloaded recording'), findsOneWidget);
    await shot(tester, 'desktop-11-downloaded-layers');
    await tester.tap(
      find.bySemanticsLabel(RegExp('Remove from the mix · Harbour')),
    );
    await settle(tester);
    expect(find.text('Harbour bell and rigging'), findsNothing);
    expect(session.downloadLayers.map((l) => l.id), ['rain_terrace']);
    expect(session.mixes.last.downloads, hasLength(2));

    // The picker lists recordings whose collections are installed.
    await tester.tap(find.text('Add a downloaded recording'));
    await settle(tester);
    expect(find.text('Summer rain on concrete'), findsNWidgets(2));
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);

    // Favourites in the Library include downloaded recordings.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    await tester.tap(find.text('Favorites'));
    await settle(tester);
    expect(find.text('Harbour bell and rigging'), findsOneWidget);
  });

  testWidgets('downloaded strands fit a 320 px phone', (tester) async {
    final session = sampleSession();
    await session.loadMix(
      SavedMix(
        'Synced',
        [.5, .3, .1],
        downloads: const [
          MixDownload('rain_terrace', .5),
          MixDownload('harbour_bell', .4),
        ],
      ),
    );
    await boot(
      tester,
      size: const Size(320, 760),
      route: '/listen',
      session: session,
      content: fakeDelivery(),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await settle(tester);
    await tester.ensureVisible(find.text('Harbour bell and rigging'));
    await settle(tester);
    await shot(tester, 'phone-12-downloaded-layers');
    expect(tester.takeException(), isNull);
  });

  test('Settings names the version pubspec builds', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final name = RegExp(
      r'^version: ([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(appVersion, name);
  });
}

/// The fake premium pack's cover, decoded at thumbnail size.
final harbourCover = find.byWidgetPredicate((widget) {
  final image = widget is Image ? widget.image : null;
  final source = image is ResizeImage ? image.imageProvider : image;
  return source is AssetImage &&
      source.assetName == 'assets/art/pack_nature_rain.webp';
});
