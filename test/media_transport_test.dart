import 'dart:async';
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/audio_transport.dart';
import 'package:sonvella/media_transport.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/strings.dart';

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
  void Function()? interrupt;
  Duration playhead = Duration.zero;

  @override
  Future<void> resume(
    void Function() interrupted, [
    void Function()? interruptionEnded,
  ]) async {
    interrupt = interrupted;
    if (!starting.isCompleted) starting.complete();
    await ready.future;
  }

  @override
  Future<void> pause() async {}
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

  test(
    'system controls use the app session through load, seek and interruption',
    () async {
      const labels = Strings({
        'ariaTitle': 'Aria',
        'ariaCredits': 'Piano',
        'world': 'Rain Observatory',
        'rainField': 'Outdoor rain',
        'widgetLeft': '{n} min left',
      });
      final audio = _Audio();
      final settings = _MemorySettings();
      final session = ListeningSession(audio, settings)..changeLocale('en');
      final handler = SonvellaMediaTransport(session, en: labels, vi: labels)
        ..attach();
      addTearDown(() {
        handler.detach();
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
      audio.interrupt!();
      await handler.pause();
      expect(handler.playbackState.value.playing, false);
      expect(handler.playbackState.value.controls, contains(MediaControl.play));

      await handler.play();
      expect(handler.playbackState.value.playing, true);
      session.setSleep(const Duration(minutes: 5));
      // The lock screen shows the timer beside the detail line.
      expect(handler.mediaItem.value?.artist, 'Piano · 5 min left');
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
