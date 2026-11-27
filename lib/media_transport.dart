import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'session.dart';
import 'strings.dart';

Future<void> initializeMediaTransport(ListeningSession session) async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return;
  }
  final locales = await Future.wait([
    Strings.delegate.load(const Locale('en')),
    Strings.delegate.load(const Locale('vi')),
  ]);
  final handler = await AudioService.init(
    builder: () =>
        SonvellaMediaTransport(session, en: locales[0], vi: locales[1]),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'studio.sonvella.sonvella.playback',
      androidNotificationChannelName: 'Sonvella playback',
      // Release the foreground service's wake lock while paused.
      androidStopForegroundOnPause: true,
    ),
  );
  handler.attach();
}

class SonvellaMediaTransport extends BaseAudioHandler {
  SonvellaMediaTransport(this.session, {required this.en, required this.vi});

  final ListeningSession session;
  final Strings en;
  final Strings vi;
  bool _engaged = false;
  Timer? _positionTimer;

  void attach() {
    session.addListener(_sync);
    _sync();
  }

  void detach() {
    session.removeListener(_sync);
    _positionTimer?.cancel();
    _positionTimer = null;
  }

  @override
  Future<void> play() => session.start();

  @override
  Future<void> pause() => session.pause();

  @override
  Future<void> seek(Duration position) async {
    session.seek(position);
    _sync(forcePosition: true);
  }

  @override
  Future<void> stop() async {
    await session.pause();
    _engaged = false;
    session.setSleep(null);
    await session.flush();
    await super.stop();
    mediaItem.add(null);
  }

  @override
  Future<void> onTaskRemoved() => stop();

  MediaItem _metadata() {
    final download = session.downloadedTrack;
    if (download != null) {
      return MediaItem(
        id: download.id,
        title: download.title,
        album: 'Sonvella',
        artist: download.author,
        duration: session.duration,
      );
    }
    final locale =
        session.locale ?? PlatformDispatcher.instance.locale.languageCode;
    final strings = locale == 'vi' ? vi : en;
    final (id, title, description) = switch (session.selectedLayer) {
      0 => (session.rain.asset, session.rain.title, session.rain.detail),
      1 => ('mountain_air', 'air', 'airSub'),
      2 => ('goldberg_aria', 'ariaTitle', 'ariaCredits'),
      _ => ('rain-observatory', 'world', session.rain.title),
    };
    final duration = session.duration;
    return MediaItem(
      id: id,
      title: strings[title],
      album: 'Sonvella',
      artist: strings[description],
      duration: duration > Duration.zero ? duration : null,
    );
  }

  void _sync({bool forcePosition = false}) {
    if (session.wantsPlayback) _engaged = true;
    final active = _engaged && session.issue != 'playError';
    final playing = active && (session.wantsPlayback || session.playing);
    final processing = !active
        ? AudioProcessingState.idle
        : playing && !session.playing
        ? AudioProcessingState.loading
        : AudioProcessingState.ready;
    final oldState = playbackState.value;
    final oldItem = mediaItem.value;
    final item = active ? _metadata() : null;
    final changedItem =
        oldItem?.id != item?.id ||
        oldItem?.title != item?.title ||
        oldItem?.artist != item?.artist ||
        oldItem?.duration != item?.duration;
    if (changedItem) mediaItem.add(item);

    final position = session.position;
    if (changedItem ||
        forcePosition ||
        oldState.processingState != processing ||
        oldState.playing != playing ||
        (item?.duration != null &&
            (position - oldState.position).abs() >=
                const Duration(seconds: 1))) {
      playbackState.add(
        PlaybackState(
          processingState: processing,
          playing: playing,
          controls: active
              ? [
                  playing ? MediaControl.pause : MediaControl.play,
                  MediaControl.stop,
                ]
              : const [],
          androidCompactActionIndices: active ? const [0, 1] : null,
          systemActions: item?.duration != null
              ? const {MediaAction.seek}
              : const {},
          updatePosition: position,
          repeatMode: item?.duration != null
              ? AudioServiceRepeatMode.one
              : AudioServiceRepeatMode.none,
        ),
      );
    }
    if (session.playing && item?.duration != null) {
      _positionTimer ??= Timer.periodic(
        const Duration(seconds: 2),
        (_) => _sync(),
      );
    } else {
      _positionTimer?.cancel();
      _positionTimer = null;
    }
  }
}
