import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'controls.dart';
import 'design.dart';

import 'now_playing.dart';
import 'session.dart';
import 'strings.dart';

Future<void> requestPlaybackNotifications(BuildContext context) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  const channel = MethodChannel('studio.sonvella/playback-notifications');
  try {
    final show = await channel.invokeMethod<bool>('begin');
    if (show != true || !context.mounted) return;
    final strings = Strings.of(context);
    final allowed = await modal<bool>(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(strings['playbackNotificationTitle'], style: display(28)),
          const SizedBox(height: 6),
          Text(
            strings['playbackNotificationBody'],
            style: const TextStyle(color: soft),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Builder(
              builder: (context) => Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(strings['playbackNotificationLater']),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(strings['playbackNotificationContinue']),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    if (allowed == true) await channel.invokeMethod<void>('request');
  } on MissingPluginException {
    // The audio engine may be running without an activity.
  } on PlatformException catch (error) {
    debugPrint('Sonvella notification permission unavailable: $error');
  }
}

/// [strings] must have started. [artwork] is the current picture's file (written by the widget bridge),
/// shown on the notification, the lock screen and Now Playing.
Future<void> initializeMediaTransport(
  ListeningSession session,
  SystemStrings strings, {
  ValueListenable<String?>? artwork,
}) async {
  if (kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS)) {
    return;
  }
  final handler = await AudioService.init(
    builder: () => SonvellaMediaTransport(
      session,
      strings: strings,
      // Android System UI cannot read the home widget's private PNG path.
      artwork: defaultTargetPlatform == TargetPlatform.iOS ? artwork : null,
    ),
    config: AudioServiceConfig(
      androidNotificationChannelId: 'studio.sonvella.sonvella.playback',
      // PlayerWidgets.kt renames it when the language changes.
      androidNotificationChannelName: strings.current['widgetPlayer'],
      // The launcher icon is opaque, so the system drew it as a plain disc.
      androidNotificationIcon: 'drawable/ic_stat_sonvella',
      // Release the foreground service's wake lock while paused.
      androidStopForegroundOnPause: true,
    ),
  );
  handler.attach();
}

class SonvellaMediaTransport extends BaseAudioHandler {
  SonvellaMediaTransport(this.session, {required this.strings, this.artwork});

  final ListeningSession session;
  final SystemStrings strings;
  final ValueListenable<String?>? artwork;
  bool _engaged = false;
  Timer? _positionTimer;
  Timer? _resend;

  void attach() {
    session.addListener(_sync);
    strings.addListener(_translate);
    artwork?.addListener(_sync);
    _sync();
  }

  void detach() {
    session.removeListener(_sync);
    strings.removeListener(_translate);
    _resend?.cancel();
    _resend = null;
    artwork?.removeListener(_sync);
    _positionTimer?.cancel();
    _positionTimer = null;
  }

  void _translate() => _sync(relabel: true);

  /// audio_service hands each item to a thread of its own, so of two sent
  /// together (a rain recording, then playing it alone) the older one could
  /// stay on the lock screen. The last one is sent once more when it is quiet.
  void _publish(MediaItem? item) {
    mediaItem.add(item);
    if (_resend != null) {
      _resend!.cancel();
      _resend = Timer(resendAfter, () {
        _resend = null;
        mediaItem.add(mediaItem.value);
      });
    } else {
      _resend = Timer(resendAfter, () => _resend = null);
    }
  }

  @visibleForTesting
  static const resendAfter = Duration(milliseconds: 400);

  @override
  Future<void> play() => session.start();

  @override
  Future<void> pause() => session.pause();

  @override
  Future<void> skipToNext() => session.playNext();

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
    final strings = this.strings.current;
    final now = nowPlaying(session, strings);
    // Beds have no end, so the sleep timer is the time that matters: the
    // lock screen and Now Playing show it beside the detail, once a minute.
    final left = sleepMinutesLeft(session);
    final duration = session.duration;
    final art = artwork?.value;
    return MediaItem(
      id: now.id,
      title: now.title,
      album: 'Sonvella',
      artist: left == null
          ? now.detail
          : '${now.detail} · ${strings['widgetLeft'].replaceAll('{n}', '$left')}',
      duration: duration > Duration.zero ? duration : null,
      artUri: art == null ? null : Uri.file(art),
    );
  }

  MediaControl _control(MediaControl of, String label) => MediaControl(
    androidIcon: of.androidIcon,
    label: label,
    action: of.action,
  );

  void _sync({bool forcePosition = false, bool relabel = false}) {
    if (session.wantsPlayback) _engaged = true;
    if (session.sleepFinished || session.playbackFailed) _engaged = false;
    final active = _engaged;
    // During a call Android must see the player as buffering, not paused:
    // paused, it loses its foreground service, may be frozen, and is not
    // allowed to start again from the background when the call ends.
    final waiting =
        active &&
        session.waitingToResume &&
        defaultTargetPlatform == TargetPlatform.android;
    final playing =
        active && (session.wantsPlayback || session.playing || waiting);
    final processing = !active
        ? AudioProcessingState.idle
        : waiting
        ? AudioProcessingState.buffering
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
        oldItem?.duration != item?.duration ||
        oldItem?.artUri != item?.artUri;
    if (changedItem) _publish(item);
    final labels = strings.current;

    final position = session.position;
    if (changedItem ||
        forcePosition ||
        relabel ||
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
                  playing
                      ? _control(MediaControl.pause, labels['pause'])
                      : _control(MediaControl.play, labels['widgetPlay']),
                  _control(MediaControl.skipToNext, labels['nextSound']),
                  _control(MediaControl.stop, labels['widgetStop']),
                ]
              : const [],
          androidCompactActionIndices: active ? const [0, 1, 2] : null,
          systemActions: item?.duration != null
              ? const {MediaAction.seek}
              : const {},
          updatePosition: position,
          speed: waiting ? 0 : 1,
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
