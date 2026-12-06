import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/settings.dart';

import 'harness.dart';

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  testWidgets('Settings About shows feedback, rate, and share in English', (
    tester,
  ) async {
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/settings',
      session: sampleSession()..changeLocale('en'),
    );

    final settings = find.byType(SettingsView);
    for (final (label, icon) in const [
      ('Send feedback', Icons.mail_outline),
      ('Rate Sonvella', Icons.star_outline),
      ('Share Sonvella', Icons.ios_share),
    ]) {
      final row = find.descendant(
        of: settings,
        matching: find.widgetWithText(ListTile, label),
      );
      expect(row, findsOneWidget);
      await tester.ensureVisible(row);
      expect(
        find.descendant(of: row, matching: find.byIcon(icon)),
        findsOneWidget,
      );
    }
  }, variant: const TargetPlatformVariant({TargetPlatform.android}));
}
