import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/settings.dart';

import 'harness.dart';

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  for (final (locale, message) in const [
    (
      'en',
      "Sound packs can't be downloaded right now. The included collection still plays offline.",
    ),
    (
      'vi',
      'Hiện không thể tải gói âm thanh. Bạn vẫn có thể nghe bộ sưu tập có sẵn khi không có mạng.',
    ),
  ]) {
    testWidgets('Settings explains pack downloads in $locale', (tester) async {
      await boot(
        tester,
        size: const Size(390, 844),
        route: '/settings',
        session: sampleSession()..changeLocale(locale),
      );
      final copy = find.text(message);
      expect(copy, findsOneWidget);
      await tester.ensureVisible(copy);
      expect(copy.hitTestable(), findsOneWidget);
    });
  }

  testWidgets('Settings opens a language picker at 2x text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final session = sampleSession()..changeLocale('en');
    await boot(
      tester,
      size: const Size(360, 800),
      route: '/settings',
      session: session,
    );

    final language = find.widgetWithText(ListTile, 'English');
    expect(find.text('Backup & sync').hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('About Sonvella')).dy,
      lessThan(tester.getTopLeft(language).dy),
    );
    expect(find.text('Deutsch'), findsNothing);
    expect(find.text('Device language'), findsNothing);
    await tester.ensureVisible(language);
    await tester.tap(language);
    await tester.pumpAndSettle();

    final picker = find.byType(BottomSheet);
    final english = find.descendant(of: picker, matching: find.text('English'));
    expect(english, findsOneWidget);
    final lastLanguage = find.descendant(
      of: picker,
      matching: find.text('繁體中文'),
    );
    expect(lastLanguage.hitTestable(), findsNothing);
    await tester.ensureVisible(lastLanguage);
    expect(lastLanguage.hitTestable(), findsOneWidget);
    final vietnamese = find.descendant(
      of: picker,
      matching: find.text('Tiếng Việt'),
    );
    await tester.ensureVisible(vietnamese);
    await tester.tap(vietnamese);
    await tester.pumpAndSettle();
    expect(session.locale, 'vi');
    expect(picker, findsNothing);
    expect(find.widgetWithText(ListTile, 'Tiếng Việt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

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
