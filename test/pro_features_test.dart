import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/content/catalog.dart';
import 'package:sonvella/content/delivery.dart';
import 'package:sonvella/controls.dart';
import 'package:sonvella/pro/entitlement.dart';
import 'package:sonvella/pro/pro_sheet.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/sleep_program.dart';
import 'package:sonvella/sync/drive_folder.dart';
import 'package:sonvella/sync/drive_sync.dart';

import 'harness.dart';

class _PaidProvider implements ContentDeliveryProvider {
  _PaidProvider({this.isEntitled = false});
  bool isEntitled;

  @override
  bool get canCancel => true;
  @override
  bool get canConfirm => false;
  @override
  Future<Map<String, PackStatus>> status(
    List<String> ids, {
    bool online = false,
  }) async => const {};
  @override
  Future<void> request(List<String> ids) async {}
  @override
  Future<void> cancel(List<String> ids) async {}
  @override
  Future<void> confirm() async {}
  @override
  Future<void> remove(String id) async {}
  @override
  Future<Uint8List?> read(String pack, String path, int maxBytes) async => null;
  @override
  Future<String?> path(String pack, String path, int bytes) async => null;
  @override
  Future<bool> entitled(String productId) async => isEntitled;
  @override
  Future<int?> availableBytes() async => null;
}

ContentDelivery _paidDelivery(ContentDeliveryProvider provider) {
  final data = {
    'schema': 2,
    'mode': 'development',
    'version': 1,
    'minAppVersion': '0.1.0',
    'packs': [
      {
        'id': 'alpine',
        'title': 'Alpine Night',
        'bytes': 1044,
        'android': 'rain_alpine',
        'apple': 'sonvella.rain.alpine',
        'dependencies': <String>[],
        'productId': 'sonvella_premium_monthly',
        'basePlanId': 'monthly',
      },
    ],
    'assets': [
      {
        'id': 'alpine_rain',
        'pack': 'alpine',
        'title': 'Alpine rain',
        'category': 'Nature',
        'sha256': 'b' * 64,
        'version': 1,
        'bytes': 1044,
        'sampleRate': 48000,
        'frames': 250,
        'codec': 'pcm_s16le',
        'mime': 'audio/wav',
        'channels': 2,
        'source': 'https://example.com/alpine',
        'author': 'Recordist',
        'credit': 'Recordist',
        'license': 'CC0-1.0',
      },
    ],
  };
  return ContentDelivery(
    ContentCatalog.parse(
      Uint8List.fromList(utf8.encode(jsonEncode(data))),
      'android',
      true,
    ),
    provider,
  );
}

class _FakeAuth implements DriveAuth {
  @override
  bool get supported => true;
  @override
  Future<String> authorize() async => 'listener@example.com';
  @override
  Future<String> token({bool fresh = false}) async => 'token';
  @override
  Future<void> forget(String token) async {}
  @override
  Future<void> revoke() async {}
}

class _FakeFolder implements AppFolder {
  Uint8List? bytes;
  int version = 0;

  @override
  Future<RemoteFile?> read(String name) async =>
      bytes == null ? null : RemoteFile(bytes!, '$version');

  @override
  Future<String> write(String name, Uint8List data, {String? ifMatch}) async {
    bytes = data;
    return '${++version}';
  }
}

class _MemSyncPrefs implements SyncPrefs {
  final map = <String, String>{};
  @override
  Future<String?> get(String key) async => map[key];
  @override
  Future<void> set(String key, String? value) async {
    if (value == null) {
      map.remove(key);
    } else {
      map[key] = value;
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(resetForTest);

  group('Unlimited saved mixes, free cap, schema v4 & backup', () {
    test('new install caps free mixes at 10; overwrite always works; Pro is unlimited', () {
      final session = ListeningSession(FakeAudio(), MemoryStore());
      expect(session.legacyMixAllowance, isFalse);
      expect(session.freeMixLimit, freeMixCap);

      for (var i = 1; i <= freeMixCap; i++) {
        session.saveMix('Mix $i');
      }
      expect(session.mixes.length, freeMixCap);

      // Adding an 11th new mix without Pro throws MixLimitReached.
      expect(() => session.saveMix('Mix 11'), throwsA(isA<MixLimitReached>()));

      // Updating an existing mix by name always succeeds even at the free cap.
      session.changeGain(1, 0.88);
      session.saveMix('Mix 1');
      expect(session.mixes.length, freeMixCap);
      expect(session.mixes.first.levels[1], closeTo(0.88, 1e-6));

      // With Pro (unlimited: true), saving past 40 works without ceiling.
      for (var i = freeMixCap + 1; i <= 45; i++) {
        session.saveMix('Mix $i', unlimited: true);
      }
      expect(session.mixes.length, 45);
      session.dispose();
    });

    test('upgraded v2 and v3 installs preserve existing mixes and keep prior 40-mix allowance', () async {
      for (final oldVersion in [2, 3]) {
        final store = MemoryStore();
        store.value = jsonEncode({
          'version': oldVersion,
          'world': 'rain-observatory',
          'levels': defaultGains,
          'master': defaultMaster,
          'mixes': [
            for (var i = 1; i <= 12; i++)
              {'name': 'Old Mix $i', 'levels': defaultGains},
          ],
        });

        final session = ListeningSession(FakeAudio(), store);
        await session.restore();
        expect(session.issue, isNull);
        expect(session.legacyMixAllowance, isTrue);
        expect(session.freeMixLimit, legacyFreeMixCap);
        expect(session.mixes.length, 12);

        // Existing user can still add up to 40 mixes without Pro.
        session.saveMix('Old Mix 13');
        expect(session.mixes.length, 13);

        // Flush writes v4 with legacyMixAllowance preserved across restarts.
        await session.flush();
        final decoded = jsonDecode(store.value!) as Map<String, dynamic>;
        expect(decoded['version'], listeningVersion);
        expect(decoded['legacyMixAllowance'], isTrue);

        final reloaded = ListeningSession(FakeAudio(), store);
        await reloaded.restore();
        expect(reloaded.legacyMixAllowance, isTrue);
        expect(reloaded.mixes.length, 13);
        session.dispose();
        reloaded.dispose();
      }
    });

    test(
      'v4 roundtrip preserves >40 mixes and custom sleep programs after expiry',
      () async {
        final store = MemoryStore();
        final session = ListeningSession(FakeAudio(), store);
        for (var i = 1; i <= 45; i++) {
          session.saveMix('Pro Mix $i', unlimited: true);
        }
        session.saveSleepProgram(
          SleepProgram(
            id: 'custom-1',
            name: 'My bedtime',
            fadeLength: const Duration(minutes: 15),
            steps: [
              SleepStep(
                duration: const Duration(minutes: 20),
                label: 'Rain',
                levels: const [0.75, 0.2, 0.0],
                rain: RainEdition.window,
                sheltered: true,
              ),
              SleepStep(
                duration: const Duration(minutes: 25),
                label: 'Wind',
                levels: const [0.0, 0.55, 0.0],
                sheltered: true,
              ),
            ],
          ),
        );
        await session.flush();

        // Reload into a fresh session (simulating expired subscription: free mode).
        final restored = ListeningSession(FakeAudio(), store);
        await restored.restore();
        expect(restored.issue, isNull);
        expect(restored.mixes.length, 45);
        expect(restored.customSleepPrograms.length, 1);
        expect(restored.customSleepPrograms.single.name, 'My bedtime');

        // Re-restoring does not duplicate mixes or programs.
        await restored.restore();
        expect(restored.mixes.length, 45);
        expect(restored.customSleepPrograms.length, 1);

        // Existing mixes remain overwritable even when over the free cap.
        restored.saveMix('Pro Mix 45');
        expect(restored.mixes.length, 45);

        // Adding a brand new mix when unsubscribed is rejected without deleting anything.
        expect(
          () => restored.saveMix('Pro Mix 46'),
          throwsA(isA<MixLimitReached>()),
        );
        expect(restored.mixes.length, 45);
        session.dispose();
        restored.dispose();
      },
    );

    test('invalid or future schema version fails atomically without corrupting state', () async {
      final store = MemoryStore();
      final session = ListeningSession(FakeAudio(), store);
      session.saveMix('Keep me');
      await session.flush();

      // Corrupt with unknown future version 99.
      store.value = jsonEncode({
        'version': 99,
        'levels': defaultGains,
        'master': defaultMaster,
        'mixes': [],
      });
      await session.restore();
      expect(session.issue, 'restoreError');
      expect(session.mixes.length, 1);
      expect(session.mixes.single.name, 'Keep me');

      // Corrupt sleepPrograms field inside v4.
      store.value = jsonEncode({
        'version': 4,
        'levels': defaultGains,
        'master': defaultMaster,
        'mixes': [],
        'sleepPrograms': [
          {'id': 'bad', 'name': '', 'fadeSeconds': 60, 'steps': []},
        ],
      });
      await session.restore();
      expect(session.issue, 'restoreError');
      expect(session.mixes.length, 1);
      session.dispose();
    });

    test('Drive sync backs up, merges and restores v4 mixes and custom sleep programs', () async {
      final storeA = MemoryStore();
      final sessionA = ListeningSession(FakeAudio(), storeA);
      for (var i = 1; i <= 12; i++) {
        sessionA.saveMix('Synced $i', unlimited: true);
      }
      sessionA.saveSleepProgram(
        SleepProgram.fadeOnly(
          duration: const Duration(minutes: 40),
          fadeLength: const Duration(minutes: 15),
          id: 'my-fade',
          name: 'Slow fade',
        ),
      );
      await sessionA.flush();

      final folder = _FakeFolder();
      final prefsA = _MemSyncPrefs()..map[syncedKeys.first] = storeA.value!;
      final syncA = DriveSyncController(
        auth: _FakeAuth(),
        folder: folder,
        prefs: prefsA,
      );
      await syncA.connect();
      expect(syncA.phase, DriveSyncPhase.ready);

      // Second device joins with its own custom sleep program too.
      final storeB0 = MemoryStore();
      final sessionB0 = ListeningSession(FakeAudio(), storeB0);
      sessionB0.saveSleepProgram(
        SleepProgram.fadeOnly(
          duration: const Duration(minutes: 30),
          fadeLength: const Duration(minutes: 10),
          id: 'tablet-fade',
          name: 'Tablet fade',
        ),
      );
      await sessionB0.flush();

      final prefsB = _MemSyncPrefs()..map[syncedKeys.first] = storeB0.value!;
      final syncB = DriveSyncController(
        auth: _FakeAuth(),
        folder: folder,
        prefs: prefsB,
      );
      await syncB.connect();
      expect(syncB.phase, DriveSyncPhase.ready);

      final storeB = MemoryStore()..value = prefsB.map[syncedKeys.first];
      final sessionB = ListeningSession(FakeAudio(), storeB);
      await sessionB.restore();
      expect(sessionB.mixes.length, 12);
      expect(sessionB.customSleepPrograms.map((p) => p.id).toSet(), {
        'my-fade',
        'tablet-fade',
      });

      syncA.dispose();
      syncB.dispose();
      sessionA.dispose();
      sessionB0.dispose();
      sessionB.dispose();
    });
  });

  group('SubscriptionEntitlement & UI flows', () {
    setUpAll(loadFonts);

    test('entitlement reflects store provider verification only', () async {
      final provider = _PaidProvider(isEntitled: false);
      final entitlement = SubscriptionEntitlement(_paidDelivery(provider));
      expect(entitlement.active, isFalse);
      expect(await entitlement.refresh(), isFalse);

      provider.isEntitled = true;
      expect(await entitlement.refresh(), isTrue);
      expect(entitlement.active, isTrue);

      provider.isEntitled = false;
      expect(await entitlement.refresh(), isFalse);
      expect(entitlement.active, isFalse);
      entitlement.dispose();
    });

    testWidgets(
      'ProSheet shows store yearly and monthly plans with computed saving',
      (tester) async {
        final calls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(StoreContentProvider.channel, (
              call,
            ) async {
              calls.add(call);
              return switch (call.method) {
                'entitled' => false,
                'offer' => {
                  'title': 'Sonvella Premium',
                  'plans': [
                    {
                      'id': 'monthly',
                      'price': r'US$4.99',
                      'micros': 4990000,
                      'currency': 'USD',
                      'period': 'P1M',
                    },
                    {
                      'id': 'yearly',
                      'price': r'US$29.99',
                      'micros': 29990000,
                      'currency': 'USD',
                      'period': 'P1Y',
                    },
                  ],
                },
                'purchase' => 'cancelled',
                _ => null,
              };
            });
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(StoreContentProvider.channel, null),
        );

        final delivery = _paidDelivery(const StoreContentProvider('android'));
        final entitlement = SubscriptionEntitlement(delivery);
        final session = sampleSession();
        await boot(
          tester,
          size: const Size(360, 780),
          route: '/settings',
          session: session,
          entitlement: entitlement,
        );

        await tester.scrollUntilVisible(
          find.text('View Sonvella Pro'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await settle(tester);
        await tester.tap(find.text('View Sonvella Pro'));
        await settle(tester);

        expect(find.text('Save 49%'), findsOneWidget);
        expect(find.text(r'US$29.99 per year'), findsOneWidget);
        expect(find.text(r'US$4.99 per month'), findsOneWidget);
        expect(find.text('Always free'), findsOneWidget);
        expect(tester.takeException(), isNull);

        entitlement.dispose();
        session.dispose();
      },
    );

    testWidgets(
      'free SaveSheet shows limit notice at 10 mixes and opens ProSheet',
      (tester) async {
        final session = ListeningSession(FakeAudio(), MemoryStore());
        for (var i = 1; i <= freeMixCap; i++) {
          session.saveMix('Mix $i');
        }
        final entitlement = SubscriptionEntitlement.none();
        await boot(
          tester,
          size: const Size(320, 740),
          route: '/listen',
          session: session,
          entitlement: entitlement,
        );

        // Scroll to Save mix button on narrow 320px phone.
        await tester.scrollUntilVisible(
          find.text('Save mix'),
          250,
          scrollable: find.byType(Scrollable).last,
        );
        await settle(tester);
        await tester.tap(find.text('Save mix'));
        await settle(tester);

        // Shows ProTag & limit notice; no overflow at 320px.
        final saveProButton = find.descendant(
          of: find.byType(SaveSheet),
          matching: find.text('View Sonvella Pro'),
        );
        expect(find.byType(ProTag), findsWidgets);
        expect(saveProButton, findsOneWidget);

        await tester.tap(saveProButton);
        await settle(tester);
        expect(find.text('Sonvella Pro'), findsWidgets);
        expect(find.text('Always free'), findsOneWidget);
        expect(find.byTooltip('Close'), findsOneWidget);
        expect(tester.takeException(), isNull);
        entitlement.dispose();
        session.dispose();
      },
    );

    testWidgets(
      'SleepSheet gates Programs for free users, runs for Pro users, never interrupts active sleep',
      (tester) async {
        final provider = _PaidProvider(isEntitled: false);
        final entitlement = SubscriptionEntitlement(_paidDelivery(provider));
        await entitlement.refresh();
        final session = sampleSession();

        await boot(
          tester,
          size: const Size(320, 760),
          route: '/library',
          session: session,
          entitlement: entitlement,
        );

        // Open Sleep timer sheet.
        await tester.tap(find.byTooltip('Sleep timer').first);
        await settle(tester);
        // Free timer presets & fade chips visible immediately.
        expect(find.text('45 min'), findsOneWidget);
        expect(find.byKey(const ValueKey('fade-180')), findsOneWidget);

        // Switch to Programs tab.
        await tester.tap(find.text('Programs'));
        await settle(tester);
        expect(find.text('Gentle fade-down'), findsOneWidget);
        expect(find.text('Rain into night wind'), findsOneWidget);

        // Tapping Start while unsubscribed opens ProSheet.
        await tester.ensureVisible(find.text('Start').first);
        await settle(tester);
        await tester.tap(find.text('Start').first);
        await settle(tester);
        expect(find.text('Always free'), findsOneWidget);
        await tester.tap(find.byTooltip('Close'));
        await settle(tester);

        // Active sleep session must NEVER be interrupted by a paywall.
        session.setSleep(const Duration(minutes: 15));
        await settle(tester);
        await tester.ensureVisible(find.text('Start').first);
        await settle(tester);
        await tester.tap(find.text('Start').first);
        await settle(tester);
        expect(find.text('Always free'), findsNothing);
        session.setSleep(null);
        await settle(tester);

        // Now verify active subscription allows starting a sleep program.
        provider.isEntitled = true;
        await entitlement.refresh();
        await settle(tester);
        await tester.ensureVisible(find.text('Start').first);
        await settle(tester);
        await tester.tap(find.text('Start').first);
        await settle(tester);
        expect(session.activeSleepProgram, isNotNull);
        expect(session.sleepEnd, isNotNull);
        expect(tester.takeException(), isNull);

        session.setSleep(null);
        entitlement.dispose();
        session.dispose();
      },
    );

    testWidgets('ProSheet renders cleanly in Vietnamese at 320px', (
      tester,
    ) async {
      final session = sampleSession()..changeLocale('vi');
      final entitlement = SubscriptionEntitlement.none();
      await boot(
        tester,
        size: const Size(320, 760),
        route: '/settings',
        session: session,
        entitlement: entitlement,
      );

      await tester.scrollUntilVisible(
        find.text('Xem Sonvella Pro'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await settle(tester);
      await tester.tap(find.text('Xem Sonvella Pro'));
      await settle(tester);
      expect(find.text('Luôn miễn phí'), findsOneWidget);
      expect(find.text('Chương trình ngủ'), findsOneWidget);
      expect(tester.takeException(), isNull);

      entitlement.dispose();
      session.dispose();
    });
  });
}
