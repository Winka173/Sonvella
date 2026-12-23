import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/common.dart';
import 'package:sonvella/ui/player.dart';

import 'harness.dart';

/// Mac session T11 / P11: at the largest Dynamic Type (accessibility XXXL,
/// about 3.1x) the stage title broke mid-word, the bottom bar and the mini
/// player overflowed by 63 px and the iPad rail labels ran over. Every
/// screen must lay out without an overflow at that size.
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  testWidgets('Library row actions have 44 dp targets at 2x text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await boot(tester, size: const Size(390, 844), route: '/library');
    final row = find.byType(EntryRow).first;
    for (final control in [
      find.byType(PlayControl),
      find.byType(FavoriteToggle),
    ]) {
      final size = tester.getSize(find.descendant(of: row, matching: control));
      expect(size.width, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(44));
    }
  });

  const sizes = {'phone': Size(390, 844), 'tablet landscape': Size(1366, 1024)};

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('largest text on the $name lays out', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3.1;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await boot(tester, size: size, route: '/listen');
      await tester.tap(find.byTooltip('Close player'));
      await settle(tester);
      await tester.tap(find.text('Settings').last);
      await settle(tester);
    });
  }

  // Mac session T11 (iPhone simulator, largest text): "77" and "%" split over
  // two lines, and the timer sheet's field label was cut to "Other lengt...".
  testWidgets('mix levels stay on one line and the timer field is whole', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 3.1;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/listen',
      session: sampleSession()..changeGain(1, .28),
    );
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -620),
    );
    await settle(tester);
    for (final value in ['77%', '68%', '28%']) {
      _expectWholeText(tester, value);
    }
    await tester.tap(find.byTooltip('Sleep timer').last);
    await settle(tester);
    final label = find.text('Other length (minutes)');
    expect(label, findsOneWidget);
    expect(
      tester.renderObject<RenderBox>(label).size.width,
      greaterThan(150),
      reason: 'the label is not squeezed',
    );
  });

  testWidgets('large Rituals intervals and mini-player are readable', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await boot(tester, size: const Size(360, 800), route: '/rituals');
    _expectWholeText(tester, 'Focus interval', oneLine: false);
    _expectWholeText(tester, '25 min', oneLine: false);
    final barTitle = find
        .descendant(
          of: find.byType(PlayerPanel),
          matching: find.text('Reading at the desk'),
        )
        .last;
    final title = tester.renderObject<RenderParagraph>(barTitle);
    expect(title.textScaler.scale(15), greaterThan(20));
    expect(tester.takeException(), isNull);
  });

  // TUNG37-sonvella-03: "Tập tru...", "Hành trì..." and the rail's "Nếp ng...".
  for (final (size, scale) in [
    (const Size(411, 914), 2.0),
    (const Size(360, 800), 2.0),
    (const Size(320, 640), 3.1),
    (const Size(914, 411), 2.0),
  ]) {
    testWidgets('Vietnamese Rituals tabs are whole at $scale on $size', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await boot(
        tester,
        size: size,
        route: '/rituals',
        session: sampleSession()..changeLocale('vi'),
      );
      final tabs = find.byWidgetPredicate((w) => w is Segmented).first;
      final outer = tester.getRect(tabs);
      for (final label in ['Tập trung', 'Hít thở', 'Hành trình']) {
        final text = find.descendant(of: tabs, matching: find.text(label));
        final paragraph = tester.renderObject<RenderParagraph>(text);
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
        final shown = tester.getRect(text);
        expect(shown.height, closeTo(paragraph.size.height, .5));
        expect(outer.contains(shown.topLeft), isTrue, reason: label);
        expect(outer.contains(shown.bottomRight), isTrue, reason: label);
        await tester.tap(text);
        await settle(tester);
      }
      for (final nav in find.text('Nếp nghe').evaluate()) {
        final paragraph = nav.renderObject! as RenderParagraph;
        // The page's own title may wrap between its words.
        if (paragraph.text.style?.fontSize != 12) continue;
        expect(
          paragraph.size.width,
          greaterThanOrEqualTo(paragraph.getMaxIntrinsicWidth(double.infinity)),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('idle breathing has no cue and journey labels have a gap', (
    tester,
  ) async {
    await boot(tester, size: const Size(390, 844), route: '/rituals');
    await tester.tap(find.text('Breathe'));
    await settle(tester);
    expect(find.textContaining('Breathe in'), findsNothing);
    await tester.tap(find.text('Journey'));
    await settle(tester);
    final dome = tester.getRect(find.text('Under the dome'));
    final clearing = tester.getRect(find.text('The clearing'));
    expect(clearing.left - dome.right, closeTo(8, .1));
  });

  testWidgets('root shows Library and search gives the keyboard its space', (
    tester,
  ) async {
    final session = sampleSession()..changeLocale('vi');
    await session.start();
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/',
      session: session,
    );
    expect(find.byTooltip('Đóng trình phát').hitTestable(), findsNothing);
    final panel = find.byType(PlayerPanel);
    expect(panel, findsOneWidget);
    final field = find.byType(TextField).first;
    await tester.enterText(field, 'mua');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await settle(tester);
    expect(panel, findsNothing);
    final rows = find.byType(EntryRow);
    expect(rows, findsExactly(2));
    await tester.ensureVisible(rows.last);
    expect(tester.getBottomLeft(rows.last).dy, lessThanOrEqualTo(544));
    tester.view.resetViewInsets();
    await settle(tester);
    expect(panel, findsOneWidget);
  });
}

void _expectWholeText(WidgetTester tester, String text, {bool oneLine = true}) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text).first);
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: 0, extentOffset: text.length),
  );
  expect(boxes, isNotEmpty, reason: text);
  if (oneLine) expect(boxes, hasLength(1), reason: text);
  for (final box in boxes) {
    expect(
      box.right,
      lessThanOrEqualTo(paragraph.size.width + .5),
      reason: text,
    );
    expect(
      box.bottom,
      lessThanOrEqualTo(paragraph.size.height + .5),
      reason: text,
    );
  }
}
