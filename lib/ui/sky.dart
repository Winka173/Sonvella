import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../content/noise.dart';
import '../session.dart';
import '../scene/art.dart';
import '../scene/scene_view.dart';
import '../scene/sleep_moon.dart';
import 'common.dart';

/// What the sky needs from the session: the audible level of each layer
/// (mute, solo and a journey's ramp applied), the master and the transport.
typedef SkyLevels = ({
  double rain,
  double wind,
  double piano,
  double master,
  bool playing,
});

SkyLevels skyLevelsOf(ListeningSession s) {
  final g = s.gains;
  // Noise is no weather: its sky stays clear.
  final clear = NoiseColor.byId(s.downloadedTrack?.id) != null;
  double audible(int i) =>
      clear || s.muted.contains(i) || (s.solo != null && s.solo != i)
      ? 0
      : g[i];
  return (
    rain: audible(0),
    wind: audible(1),
    piano: audible(2),
    master: s.master,
    playing: s.playing,
  );
}

/// The moon's square in a sky of [size]: centred across, at [centerY].
Rect moonRectIn(Size size, double diameter, double centerY) => Rect.fromCircle(
  center: Offset(size.width / 2, size.height * centerY),
  radius: diameter / 2,
);

/// The signature: the artwork as a round moon whose halo breathes at sleep
/// pace while sound plays, ringed by waves, in a sky whose stars, rain and
/// wind follow the mix. Levels arrive through a [ValueNotifier] and the
/// breath through one controller, so nothing rebuilds per frame.
class NightSky extends StatefulWidget {
  const NightSky(
    this.session, {
    super.key,
    required this.visual,
    required this.moonDiameter,
    this.moonY = .5,
    this.artKey,
    this.showMoon,
  });
  final ListeningSession session;
  final ListeningVisual visual;
  final double moonDiameter;
  final double moonY;
  final GlobalKey? artKey;
  final ValueListenable<bool>? showMoon;

  @override
  State<NightSky> createState() => _NightSkyState();
}

class _NightSkyState extends State<NightSky>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// One breath in eight seconds: the pace of slow breathing before sleep.
  late final _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );
  late final _levels = ValueNotifier<SkyLevels>(skyLevelsOf(widget.session));
  AppLifecycleState? _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = WidgetsBinding.instance.lifecycleState;
    WidgetsBinding.instance.addObserver(this);
    widget.session.addListener(_changed);
  }

  @override
  void didUpdateWidget(NightSky oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      oldWidget.session.removeListener(_changed);
      widget.session.addListener(_changed);
      _changed();
    }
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
    _levels.value = skyLevelsOf(widget.session);
    _sync();
  }

  void _sync() {
    if (!mounted) return;
    final visible =
        _lifecycle == null || _lifecycle == AppLifecycleState.resumed;
    final run =
        _levels.value.playing &&
        visible &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    if (run && !_breath.isAnimating) {
      _breath.repeat();
    } else if (!run && _breath.isAnimating) {
      _breath.stop();
    }
  }

  @override
  void dispose() {
    widget.session.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    _breath.dispose();
    _levels.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = motionOf(context);
    return SleepWatch(
      widget.session,
      builder: (context, sleep) => LayoutBuilder(
        builder: (context, box) {
          final size = box.biggest;
          final moon = moonRectIn(size, widget.moonDiameter, widget.moonY);
          Widget art = ClipOval(
            key: widget.artKey,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SessionSelect(
                  session: widget.session,
                  select: (s) =>
                      (playing: s.playing, art: sceneArt(widget.visual, s)),
                  // Closer in, so the lit window holds the middle of the moon.
                  builder: (context, v) => ScenePicture(
                    art: v.art,
                    drift: v.playing,
                    scale: 1.3,
                    focus: const Alignment(0, .25),
                  ),
                ),
                SceneOverlay(widget.session, visual: widget.visual),
                MoonShade(sleep),
              ],
            ),
          );
          if (widget.showMoon != null) {
            art = ValueListenableBuilder<bool>(
              valueListenable: widget.showMoon!,
              builder: (context, show, child) =>
                  Opacity(opacity: show ? 1 : 0, child: child),
              child: art,
            );
          }
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _SkyPainter(
                      breath: _breath,
                      levels: _levels,
                      sleep: sleep,
                      moon: moon,
                      motion: motion,
                    ),
                  ),
                ),
              ),
              Positioned.fromRect(rect: moon, child: art),
            ],
          );
        },
      ),
    );
  }
}

class _Star {
  const _Star(
    this.x,
    this.y,
    this.size,
    this.layer,
    this.base,
    this.beat,
    this.phase,
  );
  final double x, y, size, base, phase;
  final int layer, beat;
}

/// Fixed star positions from low-discrepancy sequences: the same sky every
/// night, spread evenly without clumps.
final _stars = [
  for (var i = 0; i < 96; i++)
    _Star(
      (i * .6180339 + .11) % 1,
      (i * .4142135 + .07) % 1,
      .55 + (i * .7548776 % 1) * 1.05,
      i % 3,
      .42 + (i * .5698402 % 1) * .5,
      1 + i % 3,
      (i * 2.39996) % (math.pi * 2),
    ),
];

class _SkyPainter extends CustomPainter {
  _SkyPainter({
    required this.breath,
    required this.levels,
    required this.sleep,
    required this.moon,
    required this.motion,
  }) : super(repaint: Listenable.merge([breath, levels, sleep]));
  final Animation<double> breath;
  final ValueListenable<SkyLevels> levels;
  final ValueListenable<SleepPhase> sleep;
  final Rect moon;
  final bool motion;

  @override
  void paint(Canvas canvas, Size size) {
    final l = levels.value;
    final layers = [l.rain, l.wind, l.piano];
    final live = l.playing && motion;
    final t = breath.value;
    final turn = t * math.pi * 2;
    final sum = layers.fold(0.0, (a, b) => a + b);
    var energy = (l.master * sum / 1.4).clamp(0.0, 1.0);
    if (!l.playing) energy *= .45;
    // The halo takes the colour of what is heard, warmed toward moonlight.
    var mixed = amber;
    if (sum > .001) {
      double r = 0, g = 0, b = 0;
      for (var i = 0; i < 3; i++) {
        r += layerColors[i].r * layers[i];
        g += layerColors[i].g * layers[i];
        b += layerColors[i].b * layers[i];
      }
      mixed = Color.lerp(
        Color.from(alpha: 1, red: r / sum, green: g / sum, blue: b / sum),
        amber,
        .55,
      )!;
    }
    final c = moon.center, radius = moon.width / 2;
    final breathe = live ? math.sin(turn) : 0.0;

    // Stars: each belongs to a layer and brightens with it. Those inside the
    // halo are washed out, as near a real moon.
    final star = Paint();
    for (final s in _stars) {
      final p = Offset(s.x * size.width, s.y * size.height);
      if ((p - c).distance < radius * 1.3) continue;
      final level = layers[s.layer];
      final twinkle = live
          ? .72 + .28 * math.sin(turn * s.beat + s.phase)
          : 1.0;
      // The stars go out with the sound as a sleep timer fades it.
      final alpha =
          (s.base *
                  (.3 + .7 * level * (.55 + .45 * l.master)) *
                  twinkle *
                  sleep.value.stars)
              .clamp(0.0, 1.0);
      star.color = Color.lerp(
        paper,
        layerColors[s.layer],
        .5,
      )!.withValues(alpha: alpha);
      canvas.drawCircle(p, s.size * (.85 + .3 * level), star);
    }

    // Rain crosses the sky in proportion to the rain level.
    if (l.rain > .02) {
      final count = (l.rain * l.master * 52).round() + 4;
      final pen = Paint()
        ..strokeWidth = .9
        ..strokeCap = StrokeCap.round
        ..color = layerColors[0].withValues(alpha: .16 + .22 * l.rain);
      for (var i = 0; i < count; i++) {
        final fall = live ? t * (7 + i % 3) : .37;
        final y0 = ((i * .381966 + fall) % 1) * (size.height + 24) - 12;
        final x0 = ((i * .618034) % 1) * size.width;
        final p = Offset(x0, y0);
        if ((p - c).distance < radius + 6) continue;
        final len = 6 + 9 * l.rain;
        canvas.drawLine(p, p + Offset(1.6, len), pen);
      }
    }

    // Wind: three low lines drifting across, taller as the wind rises.
    if (l.wind > .02) {
      final pen = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      for (var k = 0; k < 3; k++) {
        final y = size.height * (.8 + k * .07);
        final drift = (live ? t * (2 + k) : .2 * k) * math.pi * 2;
        final amp = 2 + 7 * l.wind;
        pen.color = layerColors[1].withValues(
          alpha: (.08 + .26 * l.wind) * (1 - k * .22),
        );
        final path = Path()..moveTo(0, y);
        for (var x = 0.0; x <= size.width; x += 6) {
          path.lineTo(x, y + amp * math.sin(x / (38 + k * 9) - drift));
        }
        canvas.drawPath(path, pen);
      }
    }

    // The halo: it breathes while sound plays and grows with the mix. Four
    // stops keep the falloff soft, so it reads as light, not as a disc.
    final halo = radius * (1.5 + .7 * energy + .1 * breathe * (.4 + energy));
    final inner = radius / halo;
    // A waning moon gives less light.
    final glow = (.2 + .28 * energy) * (.3 + .7 * sleep.value.lit);
    canvas.drawCircle(
      c,
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            mixed.withValues(alpha: glow),
            mixed.withValues(alpha: glow * .42),
            mixed.withValues(alpha: glow * .12),
            mixed.withValues(alpha: 0),
          ],
          stops: [
            inner,
            inner + (1 - inner) * .16,
            inner + (1 - inner) * .5,
            1,
          ],
        ).createShader(Rect.fromCircle(center: c, radius: halo)),
    );

    // Sound leaving the moon as waves. Still rings when paused or when
    // motion is reduced, so the level still reads.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    final phases = live
        ? [for (var k = 0; k < 3; k++) (t * 2 + k / 3) % 1]
        : const [.22, .55];
    for (final p in phases) {
      final a = (1 - p) * (1 - p) * (.1 + .22 * energy);
      if (a < .01) continue;
      ring.color = mixed.withValues(alpha: a);
      canvas.drawCircle(c, radius * (1.04 + .95 * p), ring);
    }

    // A thin rim so the moon's edge is crisp against its own light.
    canvas.drawCircle(
      c,
      radius + .5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = paper.withValues(alpha: .22),
    );
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.moon != moon ||
      old.motion != motion ||
      old.breath != breath ||
      old.levels != levels ||
      old.sleep != sleep;
}
