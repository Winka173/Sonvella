import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'now_playing.dart';
import 'scene/art.dart';
import 'session.dart';
import 'strings.dart';

/// The channel the Android widgets (`PlayerWidgets.kt`) and the iOS bridge
/// (`PlayerWidgetBridge.swift`) answer on.
const playerWidgetChannel = MethodChannel('studio.sonvella/player-widgets');

/// Draws a picture as the square cover the widgets and Now Playing show.
typedef CoverRenderer = Future<Uint8List?> Function(ArtChoice art);

/// How many mixes the medium widgets offer.
const quickStartCount = 3;

/// Bundled entries in the order a new listener's widget offers them.
const _starterEntries = ['world', '0', '1'];

/// One mix the medium widgets start with a tap.
typedef QuickStart = ({String id, String title, String detail});

/// Everything a widget draws, as plain values. The widgets hold no logic:
/// they show these strings, the cover file and the timer, and send back the
/// action ids in [actions].
@immutable
class PlayerWidgetState {
  const PlayerWidgetState({
    required this.status,
    required this.title,
    required this.detail,
    required this.picks,
    required this.labels,
    this.coverKey,
    this.cover,
    this.sleepEnd,
    this.sleepLength,
    this.sleepLeft,
    this.rtl = false,
  });

  /// `empty`, `paused`, `loading`, `playing` or `error`.
  final String status;
  final String title;
  final String detail;
  final List<QuickStart> picks;
  final Map<String, String> labels;

  /// Which picture [cover] holds (`path@crop`); null when nothing has played.
  final String? coverKey;

  /// The cover file on this device, written by the native side.
  final String? cover;

  /// When the sleep timer ends, in milliseconds since the epoch.
  final int? sleepEnd;
  final int? sleepLength;

  /// Whole minutes left (rounded up), so the state changes once a minute.
  final int? sleepLeft;

  /// The labels read from right to left, whatever the phone's language does.
  final bool rtl;

  bool get playing => status == 'playing' || status == 'loading';

  PlayerWidgetState withCover(String? path) => PlayerWidgetState(
    status: status,
    title: title,
    detail: detail,
    picks: picks,
    labels: labels,
    coverKey: coverKey,
    cover: path,
    sleepEnd: sleepEnd,
    sleepLength: sleepLength,
    sleepLeft: sleepLeft,
    rtl: rtl,
  );

  Map<String, Object?> toJson() => {
    'v': 1,
    'status': status,
    'playing': playing,
    'title': title,
    'detail': detail,
    'cover': cover ?? '',
    'coverKey': coverKey ?? '',
    'sleepEnd': sleepEnd ?? 0,
    'sleepLength': sleepLength ?? 0,
    'sleepLeft': sleepLeft ?? 0,
    'rtl': rtl,
    'picks': [
      for (final pick in picks)
        {'id': pick.id, 'title': pick.title, 'detail': pick.detail},
    ],
    'labels': labels,
  };
}

/// Label keys the widgets read, from `assets/l10n/*.json`.
const widgetLabelKeys = {
  'player': 'widgetPlayer',
  'play': 'widgetPlay',
  'pause': 'pause',
  'open': 'widgetOpen',
  'empty': 'widgetEmpty',
  'emptyHint': 'widgetEmptyHint',
  'loading': 'widgetLoading',
  'error': 'widgetError',
  'quick': 'widgetQuick',
  'sleep': 'timer',
  'sleepIn': 'widgetSleepIn',
  'sleepOff': 'widgetSleepOff',
  'sleepSet': 'widgetSleepSet',
  'start': 'widgetStart',
  'min': 'min',
  'left': 'widgetLeft',
};

/// Maps the session to what the widgets draw.
PlayerWidgetState widgetStateOf(
  ListeningSession session,
  Strings strings, {
  bool rtl = false,
}) {
  final now = nowPlaying(session, strings);
  final failed = session.playbackFailed;
  final engaged =
      session.wantsPlayback || session.playing || session.playPending;
  final status = failed
      ? 'error'
      : session.wantsPlayback && !session.playing
      ? 'loading'
      : engaged
      ? 'playing'
      : !session.heard && session.downloadedTrack == null
      ? 'empty'
      : 'paused';
  final end = session.sleepEnd;
  return PlayerWidgetState(
    status: status,
    title: now.title,
    detail: session.waitingToResume
        ? strings.values['widgetWaiting'] ?? now.detail
        : now.detail,
    coverKey: status == 'empty' ? null : coverKeyOf(now.art),
    sleepEnd: end?.millisecondsSinceEpoch,
    sleepLength: end == null ? null : session.sleepLength?.inMilliseconds,
    sleepLeft: sleepMinutesLeft(session),
    rtl: rtl,
    picks: quickStarts(session, strings),
    labels: {
      for (final entry in widgetLabelKeys.entries)
        entry.key: strings.values[entry.value] ?? '',
    },
  );
}

String coverKeyOf(ArtChoice art) => '${art.path}@${art.crop}';

/// Saved mixes newest first, then favourite entries, then the bundled ones:
/// always [quickStartCount], so the medium widgets are never empty.
List<QuickStart> quickStarts(ListeningSession session, Strings strings) {
  final picks = <QuickStart>[];
  for (final mix in session.mixes.reversed) {
    if (picks.length == quickStartCount) return picks;
    picks.add((
      id: 'mix:${mix.name}',
      title: mix.name,
      detail: strings.values['widgetSavedMix'] ?? '',
    ));
  }
  final entries = [
    if (session.isFavorite(null)) 'world',
    for (var i = 0; i < 3; i++)
      if (session.isFavorite(i)) '$i',
    ..._starterEntries,
  ];
  for (final entry in entries) {
    if (picks.length == quickStartCount) break;
    final id = 'entry:$entry';
    if (picks.any((pick) => pick.id == id)) continue;
    final (title, detail) = switch (entry) {
      'world' => ('world', 'instruments'),
      '0' => (session.rain.title, 'rainSub'),
      '1' => ('air', 'airSub'),
      _ => ('ariaTitle', 'scoreSub'),
    };
    picks.add((
      id: id,
      title: strings.values[title] ?? '',
      detail: strings.values[detail] ?? '',
    ));
  }
  return picks;
}

final _sleepAction = RegExp(r'^sleep:(off|[0-9]{1,3})$');

/// Keeps the home-screen and lock-screen widgets in step with the session
/// and carries their taps back. Pushes are throttled and skipped when
/// nothing a widget draws changed (the per-second timer tick changes nothing
/// until the minute does).
class PlayerWidgetBridge {
  PlayerWidgetBridge(
    this.session, {
    required this.strings,
    this.channel = playerWidgetChannel,
    CoverRenderer? renderCover,
    this.throttle = const Duration(milliseconds: 400),
  }) : _renderCover = renderCover ?? renderSquareCover;

  final ListeningSession session;
  final SystemStrings strings;
  final Duration throttle;
  final MethodChannel channel;
  final CoverRenderer _renderCover;

  /// The current cover file, for the media notification and Now Playing.
  final cover = ValueNotifier<String?>(null);

  Timer? _timer;
  String? _sent;
  String? _coverKey;
  bool _pushing = false;
  bool _again = false;
  bool _started = false;
  Future<void> _actions = Future.value();

  /// Whether this platform has widgets to feed.
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> start() async {
    if (_started) return;
    _started = true;
    channel.setMethodCallHandler((call) async {
      if (call.method == 'wake') {
        // Android may listen only since this tap: what was sent before went
        // nowhere.
        await session.settled;
        await push();
        await drain();
      }
      return null;
    });
    // The widgets go on naming what was heard last until it is back.
    await session.settled;
    if (!_started) return;
    session.addListener(_schedule);
    strings.addListener(_schedule);
    await push();
    await drain();
  }

  void dispose() {
    _timer?.cancel();
    session.removeListener(_schedule);
    strings.removeListener(_schedule);
    if (_started) channel.setMethodCallHandler(null);
    _started = false;
    cover.dispose();
  }

  void _schedule() => _timer ??= Timer(throttle, () {
    _timer = null;
    unawaited(push());
  });

  /// Sends the state now when it differs from the last one sent.
  Future<void> push() async {
    if (_pushing) {
      _again = true;
      return;
    }
    _pushing = true;
    try {
      do {
        _again = false;
        await _pushOnce();
      } while (_again);
    } finally {
      _pushing = false;
    }
  }

  Future<void> _pushOnce() async {
    final strings = this.strings.current;
    var state = widgetStateOf(session, strings, rtl: this.strings.rtl);
    final key = state.coverKey;
    if (key != null && key != _coverKey) {
      final art = nowPlaying(session, strings).art;
      try {
        final bytes = await _renderCover(art);
        if (bytes != null) {
          cover.value = await channel.invokeMethod<String>('cover', {
            'key': key,
            'bytes': bytes,
          });
        }
        _coverKey = key;
      } on MissingPluginException {
        // Nobody listens yet: tried again with the next push.
      } catch (error) {
        debugPrint('Sonvella widget cover failed: $error');
        _coverKey = key;
      }
    }
    state = state.withCover(key == null ? null : cover.value);
    final json = jsonEncode(state.toJson());
    if (json == _sent) return;
    try {
      await channel.invokeMethod<void>('update', {'state': json});
      _sent = json;
    } on MissingPluginException {
      // Sent again once the widgets listen.
    } catch (error) {
      debugPrint('Sonvella widget update failed: $error');
    }
  }

  /// Runs the taps the widgets queued while the app was busy or not running.
  Future<void> drain() {
    _actions = _actions.then((_) async {
      List<Object?>? pending;
      try {
        pending = await channel.invokeListMethod<Object?>('take');
      } catch (error) {
        debugPrint('Sonvella widget actions unavailable: $error');
      }
      for (final action in pending ?? const <Object?>[]) {
        if (action is String) await handle(action);
      }
    });
    return _actions;
  }

  /// One widget tap. Unknown or stale ids do nothing; the next push redraws.
  Future<void> handle(String action) async {
    switch (action) {
      case 'toggle':
        await session.togglePlayback();
      case 'play':
        await session.start();
      case 'pause':
        await session.pause();
      default:
        final sleep = _sleepAction.firstMatch(action);
        if (sleep != null) {
          final value = sleep[1]!;
          final minutes = int.tryParse(value);
          if (value == 'off') {
            session.setSleep(null);
          } else if (minutes != null &&
              minutes >= 1 &&
              minutes <= 720 &&
              // As in the timer sheet: nothing plays, nothing to stop.
              (session.playing || session.wantsPlayback)) {
            session.setSleep(Duration(minutes: minutes));
          }
        } else if (action.startsWith('pick:mix:')) {
          final name = action.substring('pick:mix:'.length);
          final mix = session.mixes.where((m) => m.name == name).firstOrNull;
          if (mix != null && await session.loadMix(mix) && !session.playing) {
            await session.start();
          }
        } else if (action == 'pick:entry:world') {
          session.selectMix();
          if (!session.playing) await session.start();
        } else if (RegExp(r'^pick:entry:[0-2]$').hasMatch(action)) {
          await session.listenTo(int.parse(action.substring(11)));
        }
    }
    _schedule();
  }
}

/// Whether this launcher can place the player widget from inside the app.
Future<bool> canPinPlayerWidget() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    return await playerWidgetChannel.invokeMethod<bool>('canPin') ?? false;
  } catch (_) {
    return false;
  }
}

/// Asks the launcher to place the small player widget; it shows its own
/// confirmation.
Future<void> pinPlayerWidget() async {
  try {
    await playerWidgetChannel.invokeMethod<bool>('pin');
  } catch (error) {
    debugPrint('Sonvella widget pin failed: $error');
  }
}

/// The picture cropped square as the stage crops it, 384 px, PNG.
Future<Uint8List?> renderSquareCover(ArtChoice art) async {
  const size = 384;
  final data = await rootBundle.load(art.path);
  final codec = await ui.instantiateImageCodec(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    targetHeight: size,
  );
  final image = (await codec.getNextFrame()).image;
  final side = math.min(image.width, image.height).toDouble();
  final left = (image.width - side) * (art.crop + 1) / 2;
  final top = (image.height - side) / 2;
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    image,
    ui.Rect.fromLTWH(left, top, side, side),
    const ui.Rect.fromLTWH(0, 0, size + .0, size + .0),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final square = await recorder.endRecording().toImage(size, size);
  final png = await square.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  square.dispose();
  return png?.buffer.asUint8List();
}
