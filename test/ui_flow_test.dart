import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/main.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/sync/drive_sync.dart';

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
    await tester.tap(find.text('Field wind').first);
    await settle(tester);
    expect(session.selectedLayer, 1);
    expect(find.byTooltip('Close player'), findsOneWidget);
  });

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
    await tester.tap(find.text('Mute').first);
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
    await tester.tap(find.text('Collections to download'));
    await settle(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await settle(tester);
    await tester.tap(find.text('Show recordings').last);
    await settle(tester);
    await shot(tester, 'phone-10-downloads');
    expect(find.text('Available offline'), findsOneWidget);
    await tester.pageBack();
    await settle(tester);
    expect(find.text('Collection'), findsOneWidget);
  });
}
