import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../content/noise.dart';
import '../design.dart';
import '../rain_edition.dart';
import '../session.dart';
import 'art.dart';
import 'places.dart';
import 'sleep_moon.dart';

/// Crossfade between two pictures (recording, track, ritual or stage).
const crossfade = Duration(milliseconds: 900);

/// Shared rule for every scene ticker: run only while wanted, while the app
/// is in front (a hidden app or a dark screen is not resumed), while the
/// route's tickers are on and while the OS allows motion.
bool sceneMayMove(BuildContext context, AppLifecycleState? lifecycle) =>
    (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
    TickerMode.valuesOf(context).enabled &&
    !MediaQuery.disableAnimationsOf(context);

/// What is heard, as a painting shows it. All levels run from 0 to 1.
class SceneMood {
  const SceneMood({
    this.playing = false,
    this.rain = 0,
    this.wind = 0,
    this.piano = 0,
    this.drips = false,
  });
  final bool playing, drips;
  final double rain, wind, piano;

  static const still = SceneMood();

  /// The mix as it is heard: each slider, mute and a journey's ramp applied.
  /// With one entry open only that layer moves the picture.
  factory SceneMood.of(ListeningSession s, ListeningVisual visual) {
    final layer = visual.layer;
    final alone = s.downloadedTrack;
    // Noise plays on the rain's strand and is no rain; neither is a café.
    final wet =
        alone == null ||
        (NoiseColor.byId(alone.id) == null &&
            RegExp('rain|storm|thunder').hasMatch(alone.art ?? ''));
    double shown(int i) => layer == null || layer == i ? s.heardLevel(i) : 0;
    return SceneMood(
      playing: s.playing,
      rain: wet ? shown(0) : 0,
      wind: alone == null ? shown(1) : 0,
      piano: alone == null ? shown(2) : 0,
      drips:
          alone == null &&
          (s.rain == RainEdition.gutter || s.rain == RainEdition.roofGutter),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SceneMood &&
      other.playing == playing &&
      other.rain == rain &&
      other.wind == wind &&
      other.piano == piano &&
      other.drips == drips;
  @override
  int get hashCode => Object.hash(playing, rain, wind, piano, drips);
}

/// Follows the session and hands its [SceneMood] on, without a rebuild.
class SessionMood extends StatefulWidget {
  const SessionMood(
    this.session, {
    super.key,
    required this.visual,
    required this.builder,
  });
  final ListeningSession session;
  final ListeningVisual visual;
  final Widget Function(BuildContext context, ValueListenable<SceneMood> mood)
  builder;

  @override
  State<SessionMood> createState() => _SessionMoodState();
}

class _SessionMoodState extends State<SessionMood> {
  late final _mood = ValueNotifier(_read());
  SceneMood _read() => SceneMood.of(widget.session, widget.visual);
  void _changed() => _mood.value = _read();

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_changed);
  }

  @override
  void didUpdateWidget(SessionMood old) {
    super.didUpdateWidget(old);
    if (old.session != widget.session) {
      old.session.removeListener(_changed);
      widget.session.addListener(_changed);
    }
    // The painters below repaint after this frame, never during a build.
    if (_read() != _mood.value) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _changed();
      });
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_changed);
    _mood.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _mood);
}

/// The shader, loaded once. Null while loading and where it cannot run: the
/// painting then shows as it is.
class LivingShader {
  LivingShader._();
  static ui.FragmentProgram? program;
  static Future<void> load() async {
    if (program != null) return;
    try {
      program = await ui.FragmentProgram.fromAsset('shaders/living.frag');
    } catch (error) {
      debugPrint('Sonvella: paintings stay still here: $error');
    }
  }
}

/// Levels eased towards the mood, and the picture's own clock.
class _Weather extends ChangeNotifier {
  double time = 0, life = 0, rain = 0, wind = 0, piano = 0, drips = 0;

  bool get atRest => life + rain + wind + piano + drips == 0;

  void advance(double dt, SceneMood mood, {required bool awake}) {
    time = (time + dt) % 240;
    double go(double from, double to) {
      final next = from + (to - from) * (1 - math.exp(-dt * 2.4));
      return (next - to).abs() < .004 ? to : next;
    }

    final on = awake && mood.playing;
    life = go(life, on ? 1 : 0);
    rain = go(rain, on ? mood.rain : 0);
    wind = go(wind, on ? mood.wind : 0);
    piano = go(piano, on ? mood.piano : 0);
    drips = go(drips, on && mood.drips ? mood.rain : 0);
    notifyListeners();
  }

  void clear() {
    life = rain = wind = piano = drips = 0;
    notifyListeners();
  }
}

/// A painting that fills its box and lives while sound plays: rain in the
/// parts open to it, drops down a window, water that shimmers, leaves that
/// lean, a fire that wavers, and a slow drift of the whole. Paused, it settles
/// back to the still painting. It draws 30 times a second at most, and not at
/// all when paused, hidden or under reduced motion.
class LivingScene extends StatefulWidget {
  const LivingScene({
    super.key,
    required this.art,
    required this.mood,
    this.lamp,
    this.breath,
    this.alignment = Alignment.center,
  });
  final ArtChoice art;
  final ValueListenable<SceneMood> mood;

  /// How bright the painted lamps burn, 1 as painted. A sleep timer lowers it.
  final ValueListenable<SleepPhase>? lamp;

  /// 0 to 1: the place comes nearer and brighter with an in-breath, and sinks
  /// back with the out-breath.
  final Animation<double>? breath;

  /// What the crop keeps when the box is not the picture's shape.
  final Alignment alignment;

  /// Drawing at 30 frames a second keeps the weather soft and the phone cool.
  static const frame = 1 / 30;

  @override
  State<LivingScene> createState() => LivingSceneState();
}

/// Public so a test can ask whether it draws.
class LivingSceneState extends State<LivingScene>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _weather = _Weather();
  late final Ticker _ticker = createTicker(_tick);
  AppLifecycleState? _lifecycle;
  double _last = 0;

  @visibleForTesting
  bool get moving => _ticker.isActive;

  @override
  void initState() {
    super.initState();
    _lifecycle = WidgetsBinding.instance.lifecycleState;
    WidgetsBinding.instance.addObserver(this);
    widget.mood.addListener(_sync);
    if (LivingShader.program == null) {
      unawaited(
        LivingShader.load().then((_) {
          if (mounted) setState(() {});
        }),
      );
    }
  }

  @override
  void didUpdateWidget(LivingScene old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) {
      old.mood.removeListener(_sync);
      widget.mood.addListener(_sync);
    }
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    _sync();
  }

  void _sync() {
    if (!mounted) return;
    final may = sceneMayMove(context, _lifecycle);
    if (may && (widget.mood.value.playing || !_weather.atRest)) {
      if (!_ticker.isActive) {
        _last = 0;
        unawaited(_ticker.start());
      }
      return;
    }
    if (_ticker.isActive) _ticker.stop();
    if (MediaQuery.disableAnimationsOf(context) && !_weather.atRest) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _weather.clear();
      });
    }
  }

  void _tick(Duration elapsed) {
    final now = elapsed.inMicroseconds / 1e6;
    final dt = now - _last;
    // A hair under two display frames, so 60 Hz lands on every second one.
    if (dt < LivingScene.frame - .004) return;
    _last = now;
    _weather.advance(math.min(dt, .1), widget.mood.value, awake: true);
    if (_weather.atRest && !widget.mood.value.playing) _ticker.stop();
  }

  @override
  void dispose() {
    widget.mood.removeListener(_sync);
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _weather.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, box) {
        final staging = stagingOf(
          widget.art,
          tall: box.maxHeight >= box.maxWidth * 1.05,
        );
        return ClipRect(
          child: AwakeSwitcher(
            duration: timed(context, crossfade),
            curve: Curves.easeInOut,
            layoutBuilder: (current, previous) =>
                Stack(fit: StackFit.expand, children: [...previous, ?current]),
            child: _Canvas(
              key: ValueKey(staging),
              staging: staging,
              alignment: Alignment(staging.crop, widget.alignment.y),
              weather: _weather,
              lamp: widget.lamp,
              breath: widget.breath,
            ),
          ),
        );
      },
    ),
  );
}

/// One staged painting: decodes the picture and its map and draws them.
class _Canvas extends StatefulWidget {
  const _Canvas({
    super.key,
    required this.staging,
    required this.alignment,
    required this.weather,
    required this.lamp,
    required this.breath,
  });
  final Staging staging;
  final Alignment alignment;
  final _Weather weather;
  final ValueListenable<SleepPhase>? lamp;
  final Animation<double>? breath;

  @override
  State<_Canvas> createState() => _CanvasState();
}

class _CanvasState extends State<_Canvas> {
  final _art = _Picture(), _map = _Picture();
  ui.FragmentShader? _shader;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    void ready() {
      if (mounted) setState(() {});
    }

    final config = createLocalImageConfiguration(context);
    _art.show(widget.staging.path, config, ready, fallback: artPath);
    if (widget.staging.map case final map?) _map.show(map, config, ready);
  }

  @override
  void dispose() {
    _art.dispose();
    _map.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _art.image;
    if (image == null) return const ColoredBox(color: surface);
    _shader ??= LivingShader.program?.fragmentShader();
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        willChange: true,
        painter: _ScenePainter(
          image: image,
          map: widget.staging.map == null ? null : _map.image,
          shader: _shader,
          place: Place.of(widget.staging.path),
          alignment: widget.alignment,
          weather: widget.weather,
          lamp: widget.lamp,
          breath: widget.breath,
        ),
      ),
    );
  }
}

/// A decoded asset, kept while it is on screen.
class _Picture {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  ImageInfo? _info;
  String? _path;
  ui.Image? get image => _info?.image;

  void show(
    String path,
    ImageConfiguration config,
    VoidCallback ready, {
    String? fallback,
  }) {
    if (_path == path) return;
    _path = path;
    _drop();
    final listener = ImageStreamListener(
      (info, _) {
        _info?.dispose();
        _info = info;
        ready();
      },
      onError: (error, stack) {
        if (fallback != null && fallback != path) {
          show(fallback, config, ready);
        }
      },
    );
    _listener = listener;
    _stream = AssetImage(path).resolve(config)..addListener(listener);
  }

  void _drop() {
    if (_listener case final listener?) _stream?.removeListener(listener);
    _stream = null;
    _listener = null;
  }

  void dispose() {
    _drop();
    _info?.dispose();
    _info = null;
  }
}

/// The part of a [picture] that covers [frame], 0 to 1, a little closer than
/// it needs to be so the drift never shows an edge.
Rect coverCrop(
  Size picture,
  Size frame,
  Alignment alignment, {
  double zoom = 1,
}) {
  final scale =
      math.max(frame.width / picture.width, frame.height / picture.height) *
      zoom;
  final w = frame.width / scale / picture.width;
  final h = frame.height / scale / picture.height;
  return Rect.fromLTWH(
    (1 - w) * (alignment.x + 1) / 2,
    (1 - h) * (alignment.y + 1) / 2,
    w,
    h,
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter({
    required this.image,
    required this.map,
    required this.shader,
    required this.place,
    required this.alignment,
    required this.weather,
    required this.lamp,
    required this.breath,
  }) : super(repaint: Listenable.merge([weather, lamp, breath]));
  final ui.Image image;
  final ui.Image? map;
  final ui.FragmentShader? shader;
  final Place place;
  final Alignment alignment;
  final _Weather weather;
  final ValueListenable<SleepPhase>? lamp;
  final Animation<double>? breath;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = weather;
    paintPlace(
      canvas,
      size,
      image: image,
      map: map,
      shader: shader,
      place: place,
      alignment: alignment,
      time: w.time,
      life: w.life,
      rain: w.rain,
      wind: w.wind,
      piano: w.piano,
      drips: w.drips,
      // The lamps never go out quite as far as the moon does.
      glow: .2 + .8 * (lamp?.value.lit ?? 1),
      breath: breath?.value,
    );
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.image != image ||
      old.map != map ||
      old.shader != shader ||
      old.alignment != alignment ||
      old.weather != weather ||
      old.lamp != lamp ||
      old.breath != breath;
}

/// Draws one place alive over [size]: [image] as painted when every level is
/// zero. Without a [shader] the painting is still.
void paintPlace(
  Canvas canvas,
  Size size, {
  required ui.Image image,
  required ui.Image? map,
  required ui.FragmentShader? shader,
  required Place place,
  Alignment alignment = Alignment.center,
  double time = 0,
  double life = 0,
  double rain = 0,
  double wind = 0,
  double piano = 0,
  double drips = 0,
  double glow = 1,
  double closer = 1,
  double? breath,
}) {
  // Four minutes for one slow drift; zero at the start, so a still picture
  // rests exactly on its framing.
  final turn = time / 240 * math.pi * 2;
  final zoom =
      closer *
      (1 +
          .035 * (1 - math.cos(turn * 3)) +
          (breath == null ? 0 : .22 * breath));
  final crop = coverCrop(
    Size(image.width.toDouble(), image.height.toDouble()),
    size,
    alignment,
    zoom: zoom,
  );
  final sway = (1 - crop.width).clamp(0.0, .03) * .5;
  final x = (crop.left + sway * math.sin(turn * 2)).clamp(0.0, 1 - crop.width);
  final atRest = life + rain + wind + piano + drips == 0;
  if (shader == null || (atRest && glow > .999 && breath == null)) {
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(
        x * image.width,
        crop.top * image.height,
        crop.width * image.width,
        crop.height * image.height,
      ),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.medium,
    );
    return;
  }
  final storm = place.storm;
  var i = 0;
  void put(double value) => shader.setFloat(i++, value);
  put(size.width);
  put(size.height);
  put(time);
  put(x);
  put(crop.top);
  put(crop.width);
  put(crop.height);
  // Dripping eaves carry part of the rain, so less of it falls in the air.
  put(rain * (place.drips ? .6 : 1));
  put(place.glass);
  put(.06 + .22 * wind);
  put(place.drips ? math.max(drips, rain * .6) : 0);
  put(wind);
  put(math.max(piano * .8, place.motes * life));
  put(place.snow ? life * .9 : 0);
  put(glow);
  put(life);
  put(storm?.$1 ?? 0);
  put(storm?.$2 ?? 0);
  put(storm?.$3 ?? .3);
  put(storm == null ? 0 : .9);
  put(map == null ? 0 : 1);
  put(breath == null ? 1 : .62 + .62 * breath);
  shader
    ..setImageSampler(0, image)
    ..setImageSampler(1, map ?? image);
  canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
}
