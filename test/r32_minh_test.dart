import 'dart:async';
import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:audio_service_platform_interface/audio_service_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:audio_service_platform_interface/method_channel_audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/main.dart' as app;
import 'package:sonvella/session.dart';
import 'package:sonvella/ui/stage.dart';
import 'package:sonvella/controls.dart';

import 'harness.dart';

const landscape = Size(740, 360);
const portrait = Size(360, 740);
void scale(WidgetTester t, double n) {
  t.platformDispatcher.textScaleFactorTestValue = n;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await settle(t);
  await t.tap(f.first);
  await settle(t);
}

Future<void> hold(WidgetTester t, ListeningSession session) async {
  final f = find.text(session.mixes.first.name).first;
  await t.ensureVisible(f);
  await settle(t);
  await t.longPress(f);
  await settle(t);
}

Future<Rect> tab(WidgetTester t) async {
  await t.sendKeyEvent(LogicalKeyboardKey.tab);
  await t.pump();
  await t.pump(const Duration(milliseconds: 350));
  return FocusManager.instance.primaryFocus!.rect;
}

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);
  testWidgets('Rename keeps a name as long as Save allows', (t) async {
    final s = sampleSession();
    final long = 'Rain on the old tin roof '.padRight(mixNameLimit, 'x');
    s.renameMix(s.mixes.first, long);
    await boot(t, size: portrait, route: '/library', session: s);
    await hold(t, s);
    await tap(t, find.text('Rename'));
    final field = t.widget<TextField>(find.byType(TextField).last);
    expect(field.controller!.text, long);
    // One Backspace, as the keyboard sends it.
    await t.enterText(
      find.byType(TextField).last,
      long.substring(0, long.length - 1),
    );
    expect(field.controller!.text, long.substring(0, long.length - 1));
  });
  for (final factor in [1.0, 2.0]) {
    testWidgets('mix Rename clears keyboard on rotation at $factor', (t) async {
      scale(t, factor);
      final s = sampleSession();
      await boot(t, size: portrait, route: '/library', session: s);
      await hold(t, s);
      await tap(t, find.text('Rename'));
      await t.enterText(find.byType(TextField).last, 'Morning');
      t.view.viewInsets = FakeViewPadding(bottom: 226);
      await settle(t);
      t.view.physicalSize = landscape;
      await settle(t);
      final field = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(EditableText),
      );
      final save = t.getRect(find.text('Save').last);
      final name = t.getRect(field);
      expect(name.bottom, lessThanOrEqualTo(134));
      expect(name.overlaps(save), isFalse);
      expect(field.hitTestable(), findsOneWidget);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await settle(t);
      expect(s.mixes.map((m) => m.name), contains('Morning'));
    });
  }
  for (final viaMenu in [false, true]) {
    testWidgets('Play mix starts paused audio via menu=$viaMenu', (t) async {
      final s = sampleSession();
      await s.start();
      if (viaMenu) {
        await s.pause();
      } else {
        s.setSleep(const Duration(minutes: 15));
        s.sleepEnd = DateTime(2000);
        s.checkSleep();
        await t.pump();
      }
      await boot(t, size: landscape, route: '/library', session: s);
      expect(s.playing, isFalse);
      final mix = s.mixes.first;
      if (viaMenu) {
        await hold(t, s);
        await t.sendKeyEvent(LogicalKeyboardKey.enter);
        await settle(t);
      } else {
        await tap(t, find.byKey(ValueKey('mix-play-${mix.name}')));
      }
      expect(s.playing, isTrue);
      expect(s.gains, mix.levels);
      expect(s.sleepFinished, isFalse);
    });
  }
  testWidgets('long press menu fits landscape above mini player', (t) async {
    scale(t, 2);
    final s = sampleSession();
    await boot(t, size: landscape, route: '/library', session: s);
    await hold(t, s);
    for (final label in ['Play mix', 'Rename', 'Remove mix', 'Arrange mixes']) {
      if (label != 'Play mix') await tab(t);
      final r = FocusManager.instance.primaryFocus!.rect;
      expect(r.overlaps(t.getRect(find.text(label).last)), isTrue);
      expect(r.bottom, lessThanOrEqualTo(360 - 58));
      expect(r.right, lessThanOrEqualTo(740));
      expect(find.text(label).last.hitTestable(), findsOneWidget);
    }
  });

  testWidgets('scrolled stage reopens with Close first', (t) async {
    t.view.padding = FakeViewPadding(top: 24, bottom: 12);
    await boot(t, size: landscape, route: '/listen');

    final master = find
        .descendant(
          of: find.byType(Stage),
          matching: find.text('Master volume'),
        )
        .first;
    final position = Scrollable.of(t.element(master)).position;
    position.jumpTo(t.getTopLeft(master).dy - 142);

    await settle(t);
    expect(master.hitTestable(), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.byTooltip('Close player').hitTestable(), findsNothing);
    await t.tapAt(const Offset(320, 315));
    await settle(t);
    expect(find.byTooltip('Close player').hitTestable(), findsOneWidget);
    final first = await tab(t);
    expect(
      first.overlaps(t.getRect(find.byTooltip('Close player'))),
      isTrue,
      reason: '$first',
    );
  });
  for (final rotate in [false, true]) {
    testWidgets(
      'Tab from Settings enters visible ritual controls rotate=$rotate',
      (t) async {
        scale(t, 1.6);
        final session = sampleSession();
        if (rotate) await session.start();
        await boot(t, size: landscape, route: '/rituals', session: session);
        await tap(t, find.text('Breathe'));
        await tap(t, find.text('Begin breathing'));
        if (rotate) {
          for (final state in [
            AppLifecycleState.inactive,
            AppLifecycleState.hidden,
            AppLifecycleState.paused,
            AppLifecycleState.hidden,
            AppLifecycleState.inactive,
            AppLifecycleState.resumed,
          ]) {
            t.binding.handleAppLifecycleStateChanged(state);
          }
          t.view.physicalSize = portrait;
          await settle(t);
          t.view.physicalSize = landscape;
          await settle(t);
        }
        if (!rotate) await t.ensureVisible(find.text('End session'));
        await settle(t);
        final settings = t.getRect(find.text('Settings').last);
        var reached = false;
        for (var i = 0; i < 22; i++) {
          final r = await tab(t);
          if (r.overlaps(settings)) {
            reached = true;
            break;
          }
        }
        expect(reached, isTrue);
        final next = await tab(t);
        expect(next.left, greaterThan(88));
        expect(next.top, greaterThanOrEqualTo(0));
        expect(next.bottom, lessThanOrEqualTo(302));
        expect(
          next.overlaps(t.getRect(find.byType(TimerButton).first)),
          isTrue,
          reason: '$next',
        );
        if (rotate) {
          var endReached = false;
          for (var i = 0; i < 12; i++) {
            final control = await tab(t);
            if (control.overlaps(t.getRect(find.text('End session')))) {
              expect(find.text('End session').hitTestable(), findsOneWidget);
              endReached = true;
              break;
            }
          }
          expect(endReached, isTrue);
        }
        await t.pumpWidget(const SizedBox.shrink());
      },
    );
  }
  for (final full in [false, true]) {
    testWidgets('pause keeps journey gains and running session full=$full', (
      t,
    ) async {
      final s = sampleSession();
      await boot(t, size: landscape, route: '/rituals', session: s);
      await tap(t, find.text('Journey'));
      await tap(t, find.text('Begin journey'));
      expect(s.playing, isTrue);
      expect(find.text('End journey'), findsOneWidget);
      final before = s.gains;
      if (full) {
        await t.tapAt(const Offset(320, 320));
        await settle(t);
        expect(find.byTooltip('Close player').hitTestable(), findsOneWidget);
        await t.ensureVisible(find.text('Pause').first);
        await settle(t);
      }
      await t.tap(
        (full ? find.text('Pause') : find.byTooltip('Pause'))
            .hitTestable()
            .last,
      );
      await settle(t);
      expect(s.playing, isFalse);
      if (!full) expect(find.text('End journey'), findsOneWidget);
      expect(s.gains, before);
      await t.tap(
        (full ? find.text('Resume') : find.byTooltip('Resume'))
            .hitTestable()
            .last,
      );
      await settle(t);
      if (full) await t.binding.handlePopRoute();
      await settle(t);
      expect(s.playing, isTrue);
      expect(find.text('End journey'), findsOneWidget);
      await tap(t, find.text('End journey'));
    });
  }

  testWidgets('cold Library responds while AudioService is still configuring', (
    t,
  ) async {
    scale(t, 2);
    t.view.physicalSize = landscape;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final messenger = t.binding.defaultBinaryMessenger;
    // The desktop test host defaults to a no-op media transport.
    final original = AudioServicePlatform.instance;
    AudioServicePlatform.instance = MethodChannelAudioService();
    addTearDown(() => AudioServicePlatform.instance = original);
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => Directory('build/r32-cache').absolute.path,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('studio.sonvella/player-widgets'),
      (call) async => call.method == 'take' ? <String>[] : null,
    );
    const audio = MethodChannel('com.ryanheise.audio_service.client.methods');
    late Completer<void> release;
    late Completer<void> configured;
    late Future<void> launch;
    messenger.setMockMethodCallHandler(audio, (call) async {
      if (call.method == 'configure') {
        configured.complete();
        await release.future;
      }
      return null;
    });
    try {
      await t.runAsync(() async {
        // Bundle reads and plugin callbacks run on the real async clock.
        release = Completer<void>();
        configured = Completer<void>();
        launch = app.main();
        await configured.future.timeout(const Duration(seconds: 5));
        // Let the independent store lookup finish before pumping the shell.
        // Bound the wait so a startup blocked on configure fails here.
        await launch.timeout(const Duration(seconds: 3));
      });
      await settle(t);
      expect(configured.isCompleted, isTrue);
      // A new listener meets the welcome film first; Skip opens the app.
      await t.tap(find.byKey(const ValueKey('welcome-skip')));
      await settle(t);
      expect(find.byType(app.Shell), findsOneWidget);
      await t.tap(find.text('Settings').hitTestable().last);
      await settle(t);
      expect(find.text('Settings').hitTestable(), findsAtLeastNWidgets(2));
    } finally {
      await t.runAsync(() async {
        release.complete();
        await launch.timeout(const Duration(seconds: 5));
      });
      await t.pump();
      await settle(t);
      await t.pumpWidget(const SizedBox.shrink());
    }
  });
}
