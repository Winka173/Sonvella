import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

/// Mac session T11 / P11: at the largest Dynamic Type (accessibility XXXL,
/// about 3.1x) the stage title broke mid-word, the bottom bar and the mini
/// player overflowed by 63 px and the iPad rail labels ran over. Every
/// screen must lay out without an overflow at that size.
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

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
    await boot(tester, size: const Size(390, 844), route: '/listen');
    await tester.drag(
      find.byType(SingleChildScrollView).last,
      const Offset(0, -620),
    );
    await settle(tester);
    final level = find.text('77%');
    expect(level, findsWidgets);
    final box = tester.renderObject<RenderBox>(level.first);
    expect(box.size.height, lessThan(80), reason: '77% on one line');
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
}
