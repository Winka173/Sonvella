import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../rain_edition.dart';
import '../content/noise.dart';
import '../session.dart';
import 'art.dart';

/// Crossfade between two pictures (recording, track, ritual or stage).
const crossfade = Duration(milliseconds: 750);

/// One slow Ken Burns loop. Long enough that the drift is felt, not seen.
const _driftPeriod = Duration(seconds: 64);

/// Shared rule for every scene ticker: run only while wanted, while the app
/// is in front (a hidden app or a dark screen is not resumed), while the
/// route's tickers are on and while the OS allows motion.
bool sceneMayMove(BuildContext context, AppLifecycleState? lifecycle) =>
    (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
    TickerMode.valuesOf(context).enabled &&
    !MediaQuery.disableAnimationsOf(context);

/// The picture inside the moon. A new [art] crossfades in over [crossfade];
/// while [drift] is on the picture moves through a very slow Ken Burns loop
/// (at most 5 % closer and 1.8 % across, inside the brief's safe area). The
/// drift is a layer transform, so the decoded picture never repaints.
class ScenePicture extends StatefulWidget {
  const ScenePicture({
    super.key,
    required this.art,
    required this.drift,
    this.scale = 1,
    this.focus = Alignment.center,
    this.cacheWidth,
  });
  final ArtChoice art;
  final bool drift;

  /// The resting framing: the stage moon sits 1.3 closer about a point below
  /// the centre so the lit window holds the middle.
  final double scale;
  final Alignment focus;
  final int? cacheWidth;

  @override
  State<ScenePicture> createState() => _ScenePictureState();
}

class _ScenePictureState extends State<ScenePicture>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _drift = AnimationController(vsync: this, duration: _driftPeriod);
  AppLifecycleState? _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = WidgetsBinding.instance.lifecycleState;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(ScenePicture old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _lifecycle = state;
    _sync();
  }

  void _sync() {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _drift.value = 0;
    }
    if (widget.drift && sceneMayMove(context, _lifecycle)) {
      if (!_drift.isAnimating) _drift.repeat();
    } else if (_drift.isAnimating) {
      // Hold where it is: resuming continues the same path.
      _drift.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _drift.dispose();
    super.dispose();
  }

  /// Zero at t = 0, so a still picture rests exactly on its framing.
  static Matrix4 kenBurns(double t, Size size) {
    final turn = t * math.pi * 2;
    final zoom = 1 + .025 * (1 - math.cos(turn));
    final dx = size.width * .018 * math.sin(turn);
    final dy = size.height * .012 * math.sin(turn * 2);
    return Matrix4.identity()
      ..translateByDouble(size.width / 2 + dx, size.height / 2 + dy, 0, 1)
      ..scaleByDouble(zoom, zoom, 1, 1)
      ..translateByDouble(-size.width / 2, -size.height / 2, 0, 1);
  }

  @override
  Widget build(BuildContext context) {
    final art = widget.art;
    Widget image(String path) => Image.asset(
      path,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      alignment: Alignment(art.crop, 0),
      cacheWidth: widget.cacheWidth,
      excludeFromSemantics: true,
      // A slot whose file cannot be read still shows a painting.
      errorBuilder: (context, error, stack) =>
          path == artPath ? const ColoredBox(color: surface) : image(artPath),
    );
    Widget picture = RepaintBoundary(
      key: ValueKey(art),
      child: Transform.scale(
        scale: widget.scale,
        alignment: widget.focus,
        child: image(art.path),
      ),
    );
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, box) => MatrixTransition(
          animation: _drift,
          onTransform: (t) => kenBurns(t, box.biggest),
          child: AnimatedSwitcher(
            duration: timed(context, crossfade),
            switchInCurve: Curves.easeInOut,
            switchOutCurve: Curves.easeInOut,
            layoutBuilder: (current, previous) =>
                Stack(fit: StackFit.expand, children: [...previous, ?current]),
            child: picture,
          ),
        ),
      ),
    );
  }
}

/// How the live layer above the picture moves for each recording.
enum SceneMotion {
  /// Outdoor and terrace: sheets of rain sweeping across, dense streaks.
  sheets,

  /// Window: drops running down the glass, beads that stay.
  glass,

  /// Roof: fine short streaks.
  streaks,

  /// Close gutter: drips that form, fall and splash.
  drips,

  /// Roof and gutter: fine streaks with drips.
  streaksDrips;

  static SceneMotion forRain(RainEdition edition) => switch (edition) {
    RainEdition.rainfall || RainEdition.terrace => sheets,
    RainEdition.window => glass,
    RainEdition.roof => streaks,
    RainEdition.gutter => drips,
    RainEdition.roofGutter => streaksDrips,
  };
}

/// What the overlay draws and how strongly: each level is what the layer is
/// heard at (its slider, mute, solo, a journey's ramp), zero when not shown.
typedef SceneLevels = ({
  RainEdition rain,
  double rainLevel,
  double windLevel,
  double pianoLevel,
  bool playing,
});

SceneLevels sceneLevelsOf(ListeningSession s, ListeningVisual visual) {
  final layer = visual.layer;
  // Noise plays on the rain's strand and is no rain.
  final noise = NoiseColor.byId(s.downloadedTrack?.id) != null;
  double shown(int i) =>
      !noise && (layer == null || layer == i) ? s.heardLevel(i) : 0;
  return (
    rain: s.rain,
    rainLevel: shown(0),
    windLevel: shown(1),
    pianoLevel: shown(2),
    playing: s.playing,
  );
}

bool _anyLevel(SceneLevels l) =>
    l.rainLevel > .01 || l.windLevel > .01 || l.pianoLevel > .01;

/// A faint animated layer over the moon picture, tied to the recording that
/// plays and to its level: drops on glass, drips from a gutter, streaks on a
/// roof, sheets of rain, sideways mist for wind, motes in lamp light for the
/// piano. It is off at zero, while paused, under reduced motion, and while
/// the app is hidden. Levels arrive through a notifier; nothing rebuilds per
/// frame, and the painter sits behind its own repaint boundary.
class SceneOverlay extends StatefulWidget {
  const SceneOverlay(this.session, {super.key, required this.visual});
  final ListeningSession session;
  final ListeningVisual visual;

  @override
  State<SceneOverlay> createState() => _SceneOverlayState();
}

class _SceneOverlayState extends State<SceneOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// One minute of scene time; every motion loops a whole number of times.
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 60),
  );
  late final _levels = ValueNotifier<SceneLevels>(
    sceneLevelsOf(widget.session, widget.visual),
  );
  AppLifecycleState? _lifecycle;
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = WidgetsBinding.instance.lifecycleState;
    WidgetsBinding.instance.addObserver(this);
    widget.session.addListener(_changed);
  }

  @override
  void didUpdateWidget(SceneOverlay old) {
    super.didUpdateWidget(old);
    if (old.session != widget.session) {
      old.session.removeListener(_changed);
      widget.session.addListener(_changed);
    }
    _changed();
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

  void _changed() {
    _levels.value = sceneLevelsOf(widget.session, widget.visual);
    _sync();
  }

  void _sync() {
    if (!mounted) return;
    final l = _levels.value;
    final run = l.playing && _anyLevel(l) && sceneMayMove(context, _lifecycle);
    if (run && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!run && _clock.isAnimating) {
      _clock.stop();
    }
    if (run != _shown) setState(() => _shown = run);
  }

  @override
  void dispose() {
    widget.session.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    _levels.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: _shown ? 1 : 0,
      duration: timed(context, settle),
      // At zero opacity the painter is skipped entirely.
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: SceneOverlayPainter(_clock, _levels),
        ),
      ),
    ),
  );
}

class SceneOverlayPainter extends CustomPainter {
  SceneOverlayPainter(this.clock, this.levels)
    : super(repaint: Listenable.merge([clock, levels]));
  final Animation<double> clock;
  final ValueListenable<SceneLevels> levels;

  static const _rain = Color(0xffcfe2f2);
  static const _roof = Color(0xffe0d2bb);
  static const _mistTone = Color(0xffd6ece2);
  static final _sheet = Paint();
  static final _pen = Paint()..strokeCap = StrokeCap.round;
  static final _fill = Paint();

  /// Phase of item [i] moving [cycles] times a minute, offset by [seed].
  double _phase(double t, int cycles, double seed) => (t * cycles + seed) % 1;

  @override
  void paint(Canvas canvas, Size size) {
    final l = levels.value;
    final t = clock.value;
    if (l.rainLevel > .01) {
      switch (SceneMotion.forRain(l.rain)) {
        case SceneMotion.sheets:
          _sheets(canvas, size, t, l.rainLevel, l.rain == RainEdition.terrace);
        case SceneMotion.glass:
          _glass(canvas, size, t, l.rainLevel);
        case SceneMotion.streaks:
          _streaks(canvas, size, t, l.rainLevel, 1);
        case SceneMotion.drips:
          _drips(canvas, size, t, l.rainLevel, 1);
        case SceneMotion.streaksDrips:
          _streaks(canvas, size, t, l.rainLevel, .6);
          _drips(canvas, size, t, l.rainLevel, .7);
      }
    }
    if (l.windLevel > .01) _mist(canvas, size, t, l.windLevel);
    if (l.pianoLevel > .01) _motes(canvas, size, t, l.pianoLevel);
  }

  /// Broad bands of heavier rain sweeping across, over dense slanted streaks.
  void _sheets(Canvas canvas, Size s, double t, double a, bool terrace) {
    final w = s.width, h = s.height;
    final slant = w * (terrace ? .16 : .1);
    for (var k = 0; k < 2; k++) {
      final x = (_phase(t, 5 + k, k * .5) * 1.8 - .4) * w;
      final band = w * (.28 + .1 * k);
      final rect = Rect.fromLTWH(x - band, 0, band * 2, h);
      _sheet.shader = LinearGradient(
        colors: [
          _rain.withValues(alpha: 0),
          _rain.withValues(alpha: .1 * a),
          _rain.withValues(alpha: 0),
        ],
      ).createShader(rect);
      canvas.drawPath(
        Path()
          ..moveTo(x - band + slant, 0)
          ..lineTo(x + band + slant, 0)
          ..lineTo(x + band - slant, h)
          ..lineTo(x - band - slant, h)
          ..close(),
        _sheet,
      );
    }
    final count = ((terrace ? 14 : 10) + (terrace ? 46 : 34) * a).round();
    final length = h * (.035 + .03 * a);
    final tilt = length * (terrace ? .45 : .28);
    _pen
      ..strokeWidth = math.max(.7, w / 420)
      ..color = _rain.withValues(alpha: .16 + .24 * a);
    for (var i = 0; i < count; i++) {
      final y = _phase(t, 44 + i % 9, i * .381966) * (h + length) - length;
      final x = ((i * .618034) % 1) * (w + tilt) - tilt * .5;
      canvas.drawLine(Offset(x, y), Offset(x - tilt, y + length), _pen);
    }
  }

  /// Drops running down the glass in stops and starts, leaving a trail, and
  /// small beads that stay where they landed.
  void _glass(Canvas canvas, Size s, double t, double a) {
    final w = s.width, h = s.height, unit = w / 300;
    final shade = background.withValues(alpha: .28);
    final beads = (14 + 30 * a).round();
    for (var i = 0; i < beads; i++) {
      final p = Offset(
        ((i * .7548776 + .13) % 1) * w,
        ((i * .5698403) % 1) * h,
      );
      final r = unit * (1.1 + (i % 4) * .45);
      _fill.color = shade;
      canvas.drawCircle(p + Offset(r * .25, r * .35), r, _fill);
      _fill.color = _rain.withValues(alpha: (.2 + .25 * a) * (.6 + i % 3 / 5));
      canvas.drawCircle(p, r, _fill);
      _fill.color = paper.withValues(alpha: .35 + .3 * a);
      canvas.drawCircle(p - Offset(r * .35, r * .35), r * .3, _fill);
    }
    final runners = (3 + 6 * a).round();
    for (var i = 0; i < runners; i++) {
      final p = _phase(t, 9 + i % 5, i * .29);
      // A wavy rate, never backwards: drops on glass stick, then run.
      final travel = p + .04 * math.sin(p * math.pi * 6 + i);
      final y = travel * (h * 1.1) - h * .05;
      final x = ((i * .618034 + .21) % 1) * w + unit * 2 * math.sin(p * 9 + i);
      final r = unit * (2.8 + (i % 3) * .9);
      final trail = h * (.08 + .14 * p);
      // The wet path it leaves, narrowing upward.
      _pen
        ..strokeWidth = r * 1.1
        ..color = _rain.withValues(alpha: .1 + .1 * a);
      canvas.drawLine(Offset(x, y - trail * .5), Offset(x, y), _pen);
      _pen
        ..strokeWidth = r * .55
        ..color = _rain.withValues(alpha: .08 + .08 * a);
      canvas.drawLine(Offset(x, y - trail), Offset(x, y - trail * .5), _pen);
      _fill.color = shade;
      canvas.drawCircle(Offset(x + r * .25, y + r * .35), r, _fill);
      _fill.color = _rain.withValues(alpha: .4 + .3 * a);
      canvas.drawCircle(Offset(x, y), r, _fill);
      _fill.color = paper.withValues(alpha: .55 + .3 * a);
      canvas.drawCircle(Offset(x - r * .35, y - r * .35), r * .3, _fill);
    }
  }

  /// Fine, nearly upright streaks, many and short, as rain on tiles.
  void _streaks(Canvas canvas, Size s, double t, double a, double share) {
    final w = s.width, h = s.height;
    final count = ((16 + 46 * a) * share).round();
    final length = h * (.02 + .025 * a);
    _pen
      ..strokeWidth = math.max(.55, w / 560)
      ..color = _roof.withValues(alpha: .14 + .22 * a);
    for (var i = 0; i < count; i++) {
      final y = _phase(t, 52 + i % 11, i * .414214) * (h + length) - length;
      final x = ((i * .618034 + .05) % 1) * w;
      canvas.drawLine(Offset(x, y), Offset(x - length * .12, y + length), _pen);
    }
  }

  /// Drips gathering at a gutter's edge, falling and splashing below.
  void _drips(Canvas canvas, Size s, double t, double a, double share) {
    final w = s.width, h = s.height, unit = w / 300;
    final edge = h * .2, floor = h * .84;
    final spouts = ((3 + 4 * a) * share).round().clamp(1, 7);
    for (var i = 0; i < spouts; i++) {
      final x = w * (.22 + ((i * .618034) % 1) * .56);
      final p = _phase(t, 20 + i % 4 * 3, i * .37);
      final r = unit * (1.9 + .5 * (i % 2));
      if (p < .4) {
        // The drop gathers at the edge.
        final grow = p / .4;
        _fill.color = _rain.withValues(alpha: (.25 + .4 * a) * grow);
        canvas.drawCircle(Offset(x, edge + r * grow), r * grow, _fill);
      } else if (p < .82) {
        // Falls with gravity, stretching as it speeds up.
        final f = (p - .4) / .42;
        final y = edge + (floor - edge) * f * f;
        final stretch = r * (1 + 5 * f);
        _pen
          ..strokeWidth = r * 1.1
          ..color = _rain.withValues(alpha: .3 + .4 * a);
        canvas.drawLine(Offset(x, y - stretch), Offset(x, y), _pen);
      } else {
        // A ring where it lands.
        final f = (p - .82) / .18;
        _pen
          ..strokeWidth = unit * .8
          ..style = PaintingStyle.stroke
          ..color = _rain.withValues(alpha: (.35 + .3 * a) * (1 - f));
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x, floor),
            width: unit * (4 + 18 * f),
            height: unit * (1.5 + 5 * f),
          ),
          _pen,
        );
        _pen.style = PaintingStyle.fill;
      }
    }
  }

  /// Mist drifting sideways in broad, soft banks.
  void _mist(Canvas canvas, Size s, double t, double a) {
    final w = s.width, h = s.height;
    for (var k = 0; k < 4; k++) {
      final p = _phase(t, 3 + k % 2, k / 4);
      final rect = Rect.fromCenter(
        center: Offset(w * (1.4 - p * 1.8), h * (.4 + k * .13)),
        width: w * 1.2,
        height: h * (.2 + .05 * (k % 2)),
      );
      _sheet.shader = RadialGradient(
        colors: [
          _mistTone.withValues(alpha: (.16 + .26 * a) * math.sin(p * math.pi)),
          _mistTone.withValues(alpha: 0),
        ],
      ).createShader(rect);
      canvas.drawOval(rect, _sheet);
    }
    // Thin wisps riding the same wind, faster than the banks.
    _pen
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, w / 260);
    for (var k = 0; k < 5; k++) {
      final p = _phase(t, 7 + k % 3, k * .23);
      final y = h * (.3 + k * .12);
      final x0 = w * (1.2 - p * 1.6);
      _pen.color = _mistTone.withValues(
        alpha: (.1 + .2 * a) * math.sin(p * math.pi),
      );
      canvas.drawPath(
        Path()
          ..moveTo(x0, y)
          ..quadraticBezierTo(x0 + w * .12, y - h * .025, x0 + w * .26, y)
          ..quadraticBezierTo(x0 + w * .36, y + h * .02, x0 + w * .44, y),
        _pen,
      );
    }
    _pen.style = PaintingStyle.fill;
  }

  /// Dust turning slowly in the warm light of the lamp.
  void _motes(Canvas canvas, Size s, double t, double a) {
    final w = s.width, h = s.height, unit = w / 300;
    final lamp = Offset(w * .72, h * .3);
    final reach = s.shortestSide * .75;
    final sway = math.sin(t * math.pi * 2 * 2);
    _sheet.shader = RadialGradient(
      colors: [
        const Color(0xffeb9a53)
            .withValues(alpha: (.1 + .1 * a) * (.9 + .1 * sway)),
        const Color(0x00eb9a53),
      ],
    ).createShader(Rect.fromCircle(center: lamp, radius: reach));
    canvas.drawRect(Offset.zero & s, _sheet);
    final count = (8 + 18 * a).round();
    for (var i = 0; i < count; i++) {
      final p = _phase(t, 2 + i % 3, i * .173);
      final p0 = Offset(
        w * (.38 + (i * .618034 % 1) * .58) + unit * 6 * math.sin(p * 7 + i),
        h * ((i * .381966 % 1) * 1.1 - .2 * p),
      );
      final light = (1 - (p0 - lamp).distance / reach).clamp(0.0, 1.0);
      final alpha = math.sin(p * math.pi) * (.2 + .45 * a) * (.3 + .7 * light);
      if (alpha < .01) continue;
      _fill.color = amber.withValues(alpha: alpha);
      canvas.drawCircle(p0, unit * (.8 + (i % 4) * .35), _fill);
    }
  }

  @override
  bool shouldRepaint(SceneOverlayPainter old) =>
      old.clock != clock || old.levels != levels;
}
