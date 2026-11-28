/// UI audit pictures: every screen at phone, tablet and desktop width.
/// Runs only with AUDIT_SHOTS set (and SHOTS_DIR for the folder), e.g.
/// `AUDIT_SHOTS=1 SHOTS_DIR=build/audit flutter test test/audit_shots_test.dart`.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/content/catalog.dart';
import 'package:sonvella/content/delivery.dart';

import 'harness.dart';

/// A store build without the platform channel: offer, entitlement, status.
class AuditStore extends StoreContentProvider {
  const AuditStore() : super('android', catalogUpdates: true);
  @override
  Future<Map<String, PackStatus>> status(
    List<String> ids, {
    bool online = false,
  }) => FakePacks().status(ids, online: online);
  @override
  Future<bool> entitled(String productId) async => false;
  @override
  Future<int?> availableBytes() async => null;
  @override
  Future<SubscriptionOffer?> offer(ContentPack pack) async =>
      const SubscriptionOffer(
        title: 'Sonvella Premium',
        plans: [
          PlanOffer(
            id: 'yearly',
            price: r'US$29.99',
            micros: 29990000,
            currency: 'USD',
            period: 'P1Y',
          ),
          PlanOffer(
            id: 'monthly',
            price: r'US$4.99',
            micros: 4990000,
            currency: 'USD',
            period: 'P1M',
          ),
        ],
      );
  @override
  Future<void> syncPurchases() async {}
}

final skip = Platform.environment['AUDIT_SHOTS'] == null;

Future<void> step(
  WidgetTester tester,
  String name,
  Future<void> Function() action,
) async {
  try {
    await action();
    await settle(tester);
    await shot(tester, name);
  } catch (error) {
    // A missing control is itself an audit finding; keep going.
    stderr.writeln('audit step $name failed: $error');
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
}

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  const sizes = {
    'phone': Size(390, 844),
    'tablet': Size(840, 1100),
    'desktop': Size(1280, 800),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    testWidgets('audit $name', skip: skip, (tester) async {
      final session = sampleSession();
      await boot(
        tester,
        size: size,
        route: '/listen',
        session: session,
        content: fakeDelivery(const AuditStore()),
      );
      await shot(tester, '$name-01-stage');
      await step(tester, '$name-02-stage-lower', () async {
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -700),
        );
      });
      await step(tester, '$name-03-timer-sheet', () async {
        // The first visible match: on a desktop the bar's timer is hidden
        // under the open stage.
        await tester.tap(find.byTooltip('Sleep timer').hitTestable().first);
      });
      await step(tester, '$name-04-timer-running', () async {
        await tester.tap(find.text('45 min'));
      });
      await step(tester, '$name-05-save-mix', () async {
        await tapText(tester, 'Save mix');
      });
      await step(tester, '$name-06-mix-code', () async {
        await tester.tapAt(const Offset(4, 4));
        await settle(tester);
        await tapText(tester, 'Mix code');
      });
      await step(tester, '$name-07-library', () async {
        await tester.tapAt(const Offset(4, 4));
        await settle(tester);
        await tester.tap(find.byTooltip('Close player'));
      });
      await step(tester, '$name-08-library-music', () async {
        await tapText(tester, 'Music');
      });
      await step(tester, '$name-09-library-favorites', () async {
        await tapText(tester, 'Favorites');
      });
      await step(tester, '$name-10-library-empty-search', () async {
        await tester.enterText(find.byType(TextField), 'zzz');
      });
      await step(tester, '$name-11-library-packs', () async {
        await tester.enterText(find.byType(TextField), '');
        await settle(tester);
        await tapText(tester, 'All');
        await settle(tester);
        await tester.ensureVisible(find.text('Collections to download'));
      });
      await step(tester, '$name-12-downloads', () async {
        await tester.tap(find.text('Collections to download'));
        await settle(tester);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      });
      await step(tester, '$name-13-downloads-recordings', () async {
        await tester.tap(find.text('Show recordings').first);
      });
      await step(tester, '$name-14-subscription', () async {
        final premium = find.byKey(const ValueKey('premium-harbour'));
        await tester.ensureVisible(premium);
        await settle(tester);
        await tester.tap(premium);
        await settle(tester);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      });
      await step(tester, '$name-15-rituals-focus', () async {
        await tester.tap(find.text('Cancel').last);
        await settle(tester);
        await tester.pageBack();
        await settle(tester);
        await tester.tap(find.text('Rituals').last);
      });
      await step(tester, '$name-16-rituals-running', () async {
        await tapText(tester, 'Start focus');
      });
      await step(tester, '$name-17-rituals-breathe', () async {
        await tapText(tester, 'End session');
        await settle(tester);
        await tapText(tester, 'Breathe');
      });
      await step(tester, '$name-18-rituals-journey', () async {
        await tapText(tester, 'Journey');
      });
      await step(tester, '$name-19-settings', () async {
        await tester.tap(find.text('Settings').last);
      });
      await step(tester, '$name-20-credits', () async {
        await tapText(tester, 'Sound credits');
        await settle(tester);
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 80)),
        );
      });
      await step(tester, '$name-21-credits-search', () async {
        await tester.enterText(find.byType(TextField).last, 'rain');
      });
      await step(tester, '$name-22-credit-detail', () async {
        await tester.tap(
          find.bySemanticsLabel(RegExp('^Credit and licence')).first,
        );
      });
      // End the sleep timer and the pages' polls before the test returns.
      session.setSleep(null);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }

  testWidgets('audit Vietnamese phone', skip: skip, (tester) async {
    final session = sampleSession()..changeLocale('vi');
    await boot(
      tester,
      size: sizes['phone']!,
      route: '/listen',
      session: session,
      content: fakeDelivery(const AuditStore()),
    );
    await shot(tester, 'vi-01-stage');
    await step(tester, 'vi-02-library', () async {
      await tester.tap(find.byTooltip('Đóng trình phát'));
    });
    await step(tester, 'vi-03-rituals', () async {
      await tester.tap(find.text('Nếp nghe').last);
    });
    await step(tester, 'vi-04-settings', () async {
      await tester.tap(find.text('Cài đặt').last);
    });
  });
}
