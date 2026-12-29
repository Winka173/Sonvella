import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonvella/content/delivery.dart';
import 'package:sonvella/content/subscription_sheet.dart';
import 'package:sonvella/design.dart';
import 'package:sonvella/strings.dart';

import 'harness.dart';

/// Play's answer for `sonvella_premium_monthly` in one country.
Map<String, Object?> playOffer({
  String monthly = r'US$4.99',
  int monthlyMicros = 4990000,
  String yearly = r'US$29.99',
  int yearlyMicros = 29990000,
  String currency = 'USD',
  String yearlyCurrency = 'USD',
}) => {
  'title': 'Sonvella Premium',
  'plans': [
    {
      'id': 'monthly',
      'price': monthly,
      'micros': monthlyMicros,
      'currency': currency,
      'period': 'P1M',
    },
    {
      'id': 'yearly',
      'price': yearly,
      'micros': yearlyMicros,
      'currency': yearlyCurrency,
      'period': 'P1Y',
    },
  ],
};

void main() {
  setUpAll(loadFonts);

  group('plans from the store', () {
    test('yearly leads and its saving comes from the two prices', () {
      final offer = SubscriptionOffer.fromMap(playOffer())!;
      expect(offer.plans.map((p) => p.id), ['yearly', 'monthly']);
      expect(offer.preselected.id, 'yearly');
      // 29.99 against 12 x 4.99 = 59.88 saves 49.9 %, shown as 49 %.
      expect(offer.yearlySaving, 49);
    });

    test('Vietnam: 599.000 đ a year against 99.000 đ a month', () {
      final offer = SubscriptionOffer.fromMap(
        playOffer(
          monthly: '99.000 ₫',
          monthlyMicros: 99000000000,
          yearly: '599.000 ₫',
          yearlyMicros: 599000000000,
          currency: 'VND',
          yearlyCurrency: 'VND',
        ),
      )!;
      expect(offer.yearly!.price, '599.000 ₫');
      expect(offer.yearlySaving, 49);
    });

    test('a price change changes the saving; nothing is typed in', () {
      final offer = SubscriptionOffer.fromMap(
        playOffer(yearlyMicros: 39990000, yearly: r'US$39.99'),
      )!;
      // 39.99 / 59.88 saves 33.2 %.
      expect(offer.yearlySaving, 33);
    });

    test('no saving across currencies, without a monthly plan or above it', () {
      expect(
        SubscriptionOffer.fromMap(playOffer(yearlyCurrency: 'EUR'))!
            .yearlySaving,
        isNull,
      );
      expect(
        SubscriptionOffer.fromMap(playOffer(yearlyMicros: 70000000))!
            .yearlySaving,
        isNull,
      );
      final yearlyOnly = SubscriptionOffer.fromMap({
        'title': 'Sonvella Premium',
        'plans': [(playOffer()['plans']! as List)[1]],
      })!;
      expect(yearlyOnly.yearlySaving, isNull);
      expect(yearlyOnly.preselected.id, 'yearly');
    });

    test('unreadable plans are dropped; an offer with none is null', () {
      final offer = SubscriptionOffer.fromMap({
        'title': 'Sonvella Premium',
        'plans': [
          {'id': 'monthly', 'price': '', 'micros': 1, 'currency': 'USD'},
          (playOffer()['plans']! as List)[0],
        ],
      })!;
      expect(offer.plans.single.id, 'monthly');
      expect(offer.preselected.id, 'monthly');
      expect(SubscriptionOffer.fromMap({'title': 'x', 'plans': []}), isNull);
      expect(SubscriptionOffer.fromMap(null), isNull);
    });
  });

  group('the store bridge', () {
    final calls = <MethodCall>[];
    setUp(() {
      resetForTest();
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(StoreContentProvider.channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'offer' => playOffer(),
              'purchase' => 'active',
              'entitled' => true,
              _ => null,
            };
          });
    });
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(StoreContentProvider.channel, null),
    );

    test('offer reads every plan; purchase sends the chosen one', () async {
      final store = StoreContentProvider('android');
      final pack = fakeDelivery().catalog.packs['harbour']!;
      final offer = await store.offer(pack);
      expect(offer!.plans.length, 2);
      expect(calls.single.arguments, {
        'product': 'sonvella_premium_monthly',
        'basePlan': 'monthly',
      });
      expect(await store.purchase(pack, plan: 'yearly'), 'active');
      expect(calls.last.arguments, {
        'product': 'sonvella_premium_monthly',
        'basePlan': 'yearly',
      });
      expect(await store.entitled(pack.productId!), isTrue);
      final lease = await SharedPreferencesAsync().getString(
        'play_entitlement_lease.${pack.productId}',
      );
      expect(jsonDecode(lease!)['plan'], 'yearly');
      await store.purchase(pack);
      expect((calls.last.arguments as Map)['basePlan'], 'monthly');
    });
  });

  group('the sheet', () {
    /// Opens the sheet; the returned list receives the chosen plan id (or
    /// null) once the sheet closes.
    Future<List<String?>> open(
      WidgetTester tester,
      Map<String, Object?> raw,
    ) async {
      final result = <String?>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: makeTheme(),
          localizationsDelegates: const [
            Strings.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: const [Locale('en'), Locale('vi')],
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async => result.add(
                  await showSubscriptionOffer(
                    context,
                    SubscriptionOffer.fromMap(raw)!,
                    terms: subscriptionTermsKey('android'),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      // Strings load from the asset bundle on a real async gap.
      for (var i = 0; i < 50 && find.text('open').evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('yearly is chosen first, with its saving and terms', (
      tester,
    ) async {
      var result = await open(tester, playOffer());
      expect(find.text('Save 49%'), findsOneWidget);
      expect(find.text(r'US$29.99 per year'), findsOneWidget);
      expect(find.text(r'US$4.99 per month'), findsOneWidget);
      expect(
        find.textContaining(
          r'US$29.99 per year. Renews automatically each year',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('subscription-continue')));
      await tester.pumpAndSettle();
      expect(result, ['yearly']);

      // Choosing monthly buys monthly; cancel buys nothing. (One test: the
      // strings load once per run.)
      result = await open(tester, playOffer());
      await tester.tap(find.byKey(const ValueKey('plan-monthly')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          r'US$4.99 per month. Renews automatically each month',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('subscription-continue')));
      await tester.pumpAndSettle();
      expect(result, ['monthly']);

      result = await open(tester, playOffer());
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(result, [null]);
    });
  });
}
