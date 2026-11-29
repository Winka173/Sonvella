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
}
