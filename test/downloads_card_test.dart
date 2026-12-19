import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/content/credit.dart';
import 'package:sonvella/content/delivery.dart';
import 'package:sonvella/content/downloads_page.dart';
import 'package:sonvella/design.dart' hide settle;
import 'package:sonvella/scene/art.dart';
import 'package:sonvella/strings.dart';

import 'harness.dart';

/// A store whose pack states, entitlement and removal each test sets.
class StatePacks implements ContentDeliveryProvider {
  StatePacks(this.states, {this.subscribed = false});
  final Map<String, PackStatus> states;
  bool subscribed;
  final cancelled = <String>[];
  final removed = <String>[];
  Completer<void>? removal;

  @override
  Future<int?> availableBytes() async => null;
  @override
  bool get canCancel => true;
  @override
  bool get canConfirm => false;
  @override
  Future<Map<String, PackStatus>> status(
    List<String> ids, {
    bool online = false,
  }) async => {
    for (final id in ids) id: states[id] ?? const PackStatus(PackState.missing),
  };
  @override
  Future<void> request(List<String> ids) async {}
  @override
  Future<void> cancel(List<String> ids) async => cancelled.addAll(ids);
  @override
  Future<void> confirm() async {}
  @override
  Future<void> remove(String id) async {
    removed.add(id);
    await removal?.future;
  }

  @override
  Future<Uint8List?> read(String pack, String path, int maxBytes) async => null;
  @override
  Future<String?> path(String pack, String path, int bytes) async => null;
  @override
  Future<bool> entitled(String productId) async => subscribed;
}

Future<void> pumpPage(
  WidgetTester tester,
  ContentDeliveryProvider packs, {
  Size size = const Size(390, 844),
  String language = 'en',
  String? focus,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.runAsync(() => ArtShelf.instance.load(rootBundle));
  final delivery = fakeDelivery(packs);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('app'),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: makeTheme(),
        locale: Locale(language),
        supportedLocales: const [Locale('en'), Locale('vi')],
        localizationsDelegates: const [
          Strings.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: ContentDownloadsPage(delivery, sampleSession(), focus: focus),
      ),
    ),
  );
  for (var i = 0; i < 50 && find.byType(Scaffold).evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await settle(tester);
}

Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
}

const terraceReady = {'rain_terrace': PackStatus(PackState.ready)};

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  test('short credits keep the source and the licence', () {
    expect(
      shortCredit(
        'U.S. National Park Service (source credit)',
        'Public-Domain-Verified',
      ),
      'NPS',
    );
    expect(shortCredit('Joseph SARDIN', 'CC0-1.0'), 'Joseph SARDIN');
    // CC BY keeps the author's name; only parentheses and length go.
    expect(
      shortCredit('Wikimedia Commons (uploader)', 'CC-BY-4.0'),
      'Wikimedia Commons',
    );
    final long = shortCredit(
      'Michael Brigida and Berklee College of Music Advanced Sampling '
          'students. Edited by Diane Douglas',
      'CC-BY-3.0',
    );
    expect(long.length, lessThanOrEqualTo(28));
    expect(long, startsWith('Michael Brigida'));
  });

  testWidgets('idle cards offer one download with its size', (tester) async {
    await pumpPage(tester, StatePacks({}), size: const Size(1280, 800));
    // The window pack needs the terrace pack: the size is what the tap adds.
    expect(find.text('Download · 10.6 MB'), findsOneWidget);
    expect(find.text('Download · 12.5 MB'), findsOneWidget);
    expect(find.text('View subscription'), findsNothing);
    expect(find.text('Remove collection'), findsNothing);
    await shot(tester, 'downloads-desktop-idle');
    await close(tester);
  });

  testWidgets('a phone card shortens the action, not its label', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpPage(tester, StatePacks({}));
    final download = find.byKey(const ValueKey('download-terrace'));
    expect(
      find.descendant(of: download, matching: find.text('10.6 MB')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Download Terrace rain, 10.6 MB'),
      findsOneWidget,
    );
    expect(tester.getSize(download).height, greaterThanOrEqualTo(48));
    handle.dispose();
    await close(tester);
  });

  testWidgets('premium without a subscription shows the lock', (tester) async {
    await pumpPage(tester, StatePacks({}));
    final premium = find.byKey(const ValueKey('premium-harbour'));
    await tester.ensureVisible(premium);
    await settle(tester);
    final position = tester.getTopLeft(premium);
    expect(find.byKey(const ValueKey('download-harbour')), findsNothing);
    await tester.tap(premium);
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.textContaining('active subscription is required'),
      ),
      findsOneWidget,
    );
    expect(tester.getTopLeft(premium), position);
    await close(tester);
  });

  testWidgets('offline Restore reports the connection and keeps Premium', (
    tester,
  ) async {
    bool? onlineAccess = true;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(StoreContentProvider.channel, (
      call,
    ) async {
      return call.method == 'entitled' ? onlineAccess : null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        StoreContentProvider.channel,
        null,
      ),
    );
    await pumpPage(tester, StoreContentProvider('android'));
    final download = find.byKey(const ValueKey('download-harbour'));
    expect(download, findsOneWidget);

    onlineAccess = null;
    await tester.tap(find.byKey(const ValueKey('downloads-menu')));
    await settle(tester);
    await tester.tap(find.text('Restore purchases'));
    await settle(tester);
    expect(find.textContaining('Could not reach the store'), findsOneWidget);
    expect(find.textContaining('No active subscription'), findsNothing);
    expect(download, findsOneWidget);
    await close(tester);
  });

  testWidgets('offline Unlock asks the listener to connect to subscribe', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(StoreContentProvider.channel, (
      call,
    ) async {
      if (call.method == 'offer') throw PlatformException(code: 'offline');
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(
        StoreContentProvider.channel,
        null,
      ),
    );
    await pumpPage(tester, StoreContentProvider('android'));
    final premium = find.byKey(const ValueKey('premium-harbour'));
    await tester.ensureVisible(premium);
    await settle(tester);
    await tester.tap(premium);
    await settle(tester);
    expect(find.text('Connect to the internet to subscribe.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a subscriber gets the download, not the lock', (tester) async {
    await pumpPage(tester, StatePacks({}, subscribed: true));
    expect(find.byKey(const ValueKey('premium-harbour')), findsNothing);
    expect(find.byKey(const ValueKey('download-harbour')), findsOneWidget);
    await close(tester);
  });

  testWidgets('downloading shows a ring that cancels', (tester) async {
    final packs = StatePacks({
      'rain_terrace': const PackStatus(
        PackState.downloading,
        received: 4600000,
        total: 10560044,
        cancellable: true,
      ),
    });
    await pumpPage(tester, packs);
    expect(find.byType(PackRing), findsWidgets);
    // The window pack waits on the terrace pack, so it shows the same line.
    expect(find.text('Downloading · 44%'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Cancel download of Terrace rain'));
    await settle(tester);
    expect(packs.cancelled, ['rain_terrace']);
    await shot(tester, 'downloads-phone-downloading');
    await close(tester);
  });

  testWidgets('waiting and failed say why in words', (tester) async {
    await pumpPage(
      tester,
      StatePacks({
        'rain_terrace': const PackStatus(PackState.waitingForNetwork),
        'rain_harbour': const PackStatus(
          PackState.failed,
          error: padInsufficientStorage,
        ),
      }, subscribed: true),
    );
    expect(find.text('Waiting for Wi-Fi'), findsNWidgets(2));
    final full = find.textContaining('Not enough free storage');
    await tester.ensureVisible(full);
    expect(tester.widget<Text>(full).style?.color, negative);
    // A failed pack can be tried again from the same place.
    expect(find.byKey(const ValueKey('download-harbour')), findsOneWidget);
    await close(tester);
  });

  testWidgets('ready packs read Offline and remove after asking', (
    tester,
  ) async {
    final packs = StatePacks(terraceReady)..removal = Completer<void>();
    await pumpPage(tester, packs, size: const Size(840, 1100));
    expect(find.text('Offline'), findsOneWidget);
    await shot(tester, 'downloads-tablet-ready');
    // No ⋯ for a finger: a hold on the card opens its choices.
    expect(find.byTooltip('More for Terrace rain'), findsNothing);
    await tester.longPress(find.text('Terrace rain').first);
    await settle(tester);
    await tester.tap(find.text('Remove collection').last);
    await settle(tester);
    expect(find.text('Remove Terrace rain from this device?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(packs.removed, isEmpty);
    // No ⋯ for a finger: a hold on the card opens its choices.
    expect(find.byTooltip('More for Terrace rain'), findsNothing);
    await tester.longPress(find.text('Terrace rain').first);
    await settle(tester);
    await tester.tap(find.text('Remove collection').last);
    await settle(tester);
    await tester.tap(find.text('Remove'));
    await tester.pump();
    await tester.pump();
    expect(packs.removed, ['rain_terrace']);
    expect(find.text('Removing…'), findsOneWidget);
    packs.removal!.complete();
    await settle(tester);
    expect(find.text('Removing…'), findsNothing);
    await close(tester);
  });

  testWidgets('recording rows: a round play button and a short credit', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpPage(tester, StatePacks(terraceReady), focus: 'terrace');
    final play = find.byKey(const ValueKey('play-rain_terrace'));
    expect(play, findsOneWidget);
    expect(tester.getSize(play).width, greaterThanOrEqualTo(48));
    expect(find.byTooltip('Play Summer rain on concrete'), findsOneWidget);
    expect(find.textContaining('Field recordist · CC0'), findsOneWidget);
    await shot(tester, 'downloads-phone-recordings');
    await tester.tap(find.text('Summer rain on concrete'));
    await settle(tester);
    expect(find.text('Credit and licence'), findsOneWidget);
    expect(find.text('https://example.com/rain_terrace'), findsOneWidget);
    expect(find.textContaining('CC0 1.0 Universal'), findsOneWidget);
    handle.dispose();
    await close(tester);
  });

  testWidgets('Vietnamese card at 320 px', (tester) async {
    await pumpPage(
      tester,
      StatePacks(terraceReady),
      size: const Size(320, 700),
      language: 'vi',
    );
    await shot(tester, 'downloads-phone320-vi');
    expect(find.text('Đã tải'), findsOneWidget);
    final error = tester.takeException();
    if (error != null) debugPrint('$error');
    expect(error, isNull);
    await close(tester);
  });

  // Mac session T11: at the largest text the app allows (Dynamic Type is
  // clamped at 2x in main.dart) pack names and rows must not overflow.
  for (final width in [390.0, 1024.0]) {
    testWidgets('Downloads lays out at the largest text, $width wide', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpPage(tester, StatePacks(terraceReady), size: Size(width, 900));
      await close(tester);
    });
  }
}
