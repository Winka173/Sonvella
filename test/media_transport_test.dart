import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/audio_transport.dart';
import 'package:sonvella/media_transport.dart';
import 'package:sonvella/now_playing.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/strings.dart';

import 'harness.dart';

class _MemorySettings implements SettingsStore {
  String? data;

  @override
  Future<String?> read() async => data;

  @override
  Future<void> write(String value) async => data = value;
}

class _Audio implements AudioBackend {
  final ready = Completer<void>();
  final starting = Completer<void>();
  void Function({bool temporary})? interrupt;
  void Function()? interruptionEnded;
  Duration playhead = Duration.zero;

  @override
  Future<void> resume(
    void Function({bool temporary}) interrupted, [
    void Function()? interruptionEnded,
  ]) async {
    interrupt = interrupted;
    this.interruptionEnded = interruptionEnded;
    if (!starting.isCompleted) starting.complete();
    await ready.future;
  }

  @override
  Future<void> pause({bool keepFocus = false}) async {}
  @override
  Future<void> close() async {}
  @override
  Future<void> useRain(RainEdition edition) async {}
  @override
  void setLayer(int index, double gain) {}
  @override
  void setMaster(double gain) {}
  @override
  void setSheltered(bool sheltered) {}
  @override
  Duration position(int index) => playhead;
  @override
  Duration duration(int index) => const Duration(minutes: 5);
  @override
  void seek(int index, Duration position) => playhead = position;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  setUp(resetForTest);

  test(
    'system controls use the app session through load, seek and interruption',
    () async {
      const labels = Strings({
        'ariaTitle': 'Aria',
        'ariaCredits': 'Piano',
        'world': 'Rain Observatory',
        'rainField': 'Outdoor rain',
        'widgetLeft': '{n} min left',
        'pause': 'Pause',
        'widgetPlay': 'Play',
        'widgetStop': 'Stop',
        'nextSound': 'Next sound',
      });
      final audio = _Audio();
      final settings = _MemorySettings();
      var now = DateTime(2026, 12, 5, 22);
      final session = ListeningSession(audio, settings, now: () => now)
        ..changeLocale('en');
      final strings = SystemStrings(session, load: (_) async => labels);
      await strings.start();
      final handler = SonvellaMediaTransport(session, strings: strings)
        ..attach();
      addTearDown(() {
        handler.detach();
        strings.dispose();
        session.dispose();
      });

      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.idle,
      );
      final transport = session.listenTo(2);
      await audio.starting.future;
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.loading,
      );
      expect(handler.mediaItem.value?.title, 'Aria');
      audio.ready.complete();
      await transport;
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.ready,
      );
      expect(
        handler.playbackState.value.systemActions,
        contains(MediaAction.seek),
      );

      await handler.seek(const Duration(seconds: 12));
      expect(
        handler.playbackState.value.updatePosition,
        const Duration(seconds: 12),
      );
      // A call: Android keeps the foreground service, or the app may be
      // frozen and may not start the sound again from the background.
      audio.interrupt!(temporary: true);
      await pumpEventQueue();
      expect(session.playing, isFalse);
      expect(handler.playbackState.value.playing, isTrue);
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.buffering,
      );
      expect(handler.playbackState.value.speed, 0);
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(session.playing, isTrue);
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.ready,
      );
      expect(handler.playbackState.value.speed, 1);

      // Another player: nothing is held.
      audio.interrupt!();
      await pumpEventQueue();
      expect(handler.playbackState.value.playing, isFalse);
      await handler.play();

      // Pause on the lock screen during a call lets go for good.
      audio.interrupt!(temporary: true);
      await pumpEventQueue();
      await handler.pause();
      audio.interruptionEnded!();
      await pumpEventQueue();
      expect(handler.playbackState.value.playing, false);
      expect(handler.playbackState.value.controls, contains(MediaControl.play));

      await handler.play();
      expect(handler.playbackState.value.playing, true);
      session.setSleep(const Duration(minutes: 5));
      // The lock screen shows the timer beside the detail line.
      expect(handler.mediaItem.value?.artist, 'Piano · 5 min left');
      now = now.add(const Duration(minutes: 5));
      session.checkSleep();
      await pumpEventQueue();
      expect(session.playing, isFalse);
      expect(handler.mediaItem.value, isNull);
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.idle,
      );
      expect(handler.playbackState.value.controls, isEmpty);
      await handler.play();
      expect(handler.playbackState.value.playing, isTrue);
      await handler.onTaskRemoved();
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.idle,
      );
      expect(handler.mediaItem.value, isNull);
      expect(session.sleepEnd, isNull);
      expect(settings.data, contains('"lastLayer":2'));
      session.changeMaster(.5);
      expect(
        handler.playbackState.value.processingState,
        AudioProcessingState.idle,
      );
    },
  );

  for (final accept in [true, false]) {
    testWidgets('first play explains notifications once (accept: $accept)', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const channel = MethodChannel('studio.sonvella/playback-notifications');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        return call.method == 'begin' && calls.length == 1 ? true : null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final session = ListeningSession(FakeAudio(), MemoryStore());
      addTearDown(session.dispose);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await boot(
        tester,
        size: const Size(360, 800),
        route: '/',
        session: session,
      );
      expect(calls, isEmpty);

      await session.start();
      await settle(tester);
      expect(session.playing, isTrue);
      expect(calls, ['begin']);
      final sheet = find.byType(BottomSheet);
      expect(sheet, findsOneWidget);
      expect(find.text('Show playback controls?'), findsOneWidget);
      final choice = find.text(accept ? 'Continue' : 'Not now');
      await tester.ensureVisible(choice);
      await tester.tap(choice);
      await settle(tester);
      expect(calls, ['begin', if (accept) 'request']);
      expect(sheet, findsNothing);

      await session.pause();
      await session.start();
      await settle(tester);
      expect(sheet, findsNothing);
      expect(calls, ['begin', if (accept) 'request', 'begin']);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Space toggles on Now playing and leaves the search field alone',
    (tester) async {
      final session = ListeningSession(FakeAudio(), MemoryStore());
      addTearDown(session.dispose);
      await boot(
        tester,
        size: const Size(1100, 800),
        route: '/listen',
        session: session,
      );
      await session.start();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await settle(tester);
      expect(session.playing, isFalse);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.space);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await settle(tester);
      expect(session.playing, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await settle(tester);
      expect(session.playing, isTrue);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      final field = find.byType(TextField);
      expect(field, findsOneWidget);
      await tester.tap(field);
      await tester.enterText(field, 'rain ');
      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.focusNode.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await settle(tester);
      expect(editable.focusNode.hasFocus, isTrue);
      expect(session.playing, isTrue);
    },
  );

  test('sound load and output failures have distinct messages', () async {
    for (final (failure, message) in [
      (const SoundLoadFailure('missing file'), 'soundLoadError'),
      (const OutputDeviceFailure('no device'), 'audioOutputError'),
      (StateError('denied focus'), 'playError'),
    ]) {
      final audio = _Audio();
      final session = ListeningSession(audio, _MemorySettings());
      addTearDown(session.dispose);
      final start = session.start();
      await audio.starting.future;
      audio.ready.completeError(failure);
      await start;
      expect(session.issue, message);
      expect(session.playbackFailed, isTrue);
      expect(session.playing, isFalse);
    }
  });

  test('release builds keep the media control icons', () {
    // audio_service finds these drawables by name, which resource shrinking
    // cannot see; Android 13+ refuses a session action without its icon.
    final keep = File('android/app/src/main/res/raw/keep.xml')
        .readAsStringSync();
    final kept = RegExp(r'tools:keep="([^"]*)"')
        .firstMatch(keep)!
        .group(1)!
        .split(',')
        .map((rule) => RegExp('^${rule.trim().replaceAll('*', '.*')}\$'));
    for (final control in [
      MediaControl.play,
      MediaControl.pause,
      MediaControl.stop,
    ]) {
      final icon = '@${control.androidIcon}';
      expect(kept.any((rule) => rule.hasMatch(icon)), isTrue, reason: icon);
    }
  });
}
