import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../session.dart';

/// How lit the moon is (1 full, [crescent] at the end), how far the
/// screen is dimmed (0 none) and how bright the stars still are (1 all,
/// fading with the sound in its last moments).
typedef SleepPhase = ({double lit, double dim, double stars});

const SleepPhase fullMoon = (lit: 1, dim: 0, stars: 1);

/// The thinnest the moon gets: a crescent, never gone.
const crescent = .08;

/// The moon, the dim and the stars for a sleep timer with [remaining] of
/// [length] left. The moon wanes linearly with the share of time left; the
/// screen dims a little across the timer and further, and the stars go out,
/// while the audio itself fades over [fade] (the session's `_applyMaster`:
/// never longer than the timer).
SleepPhase sleepPhaseOf(
  Duration remaining,
  Duration length, {
  Duration fade = const Duration(seconds: 20),
}) {
  if (length <= Duration.zero) return fullMoon;
  final left = (remaining.inMilliseconds / length.inMilliseconds).clamp(
    0.0,
    1.0,
  );
  final span = math.max(
    1,
    math.min(fade.inMilliseconds, length.inMilliseconds),
  );
  final fading = (remaining.inMilliseconds / span).clamp(0.0, 1.0);
  return (
    lit: crescent + (1 - crescent) * left,
    dim: .2 * (1 - left) + .3 * (1 - fading),
    stars: .12 + .88 * fading,
  );
}

/// The phase from the session's real timer (`sleepEnd`, `remaining`).
SleepPhase sleepPhaseFor(ListeningSession session) {
  final length = session.sleepLength;
  if (session.sleepEnd == null || length == null) return fullMoon;
  return sleepPhaseOf(
    session.remaining,
    length,
    fade: Duration(seconds: session.sleepFadeSeconds),
  );
}

/// Follows the session's timer and hands a [ValueListenable] of the phase to
/// [builder], so painters repaint without rebuilding. Small steps (the
/// per-second countdown) apply at once; a jump (a timer set or cancelled)
/// eases over 1.2 s. Reduced motion keeps the full moon and no dim.
class SleepWatch extends StatefulWidget {
  const SleepWatch(this.session, {super.key, required this.builder});
  final ListeningSession session;
  final Widget Function(BuildContext context, ValueListenable<SleepPhase> phase)
  builder;

  @override
  State<SleepWatch> createState() => _SleepWatchState();
}

class _SleepWatchState extends State<SleepWatch>
    with SingleTickerProviderStateMixin {
  late final _ease = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..addListener(_step);
  late final _phase = ValueNotifier<SleepPhase>(fullMoon);
  SleepPhase _from = fullMoon, _to = fullMoon;
  bool _motion = true;

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_update);
  }

  @override
  void didUpdateWidget(SleepWatch old) {
    super.didUpdateWidget(old);
    if (old.session != widget.session) {
      old.session.removeListener(_update);
      widget.session.addListener(_update);
      _update();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _motion = motionOf(context);
    _update();
  }

  void _update() {
    final target = _motion ? sleepPhaseFor(widget.session) : fullMoon;
    if (target == _to) return;
    _to = target;
    final now = _phase.value;
    final jump =
        (target.lit - now.lit).abs() > .03 ||
        (target.dim - now.dim).abs() > .03 ||
        (target.stars - now.stars).abs() > .03;
    if (jump && _motion) {
      _from = now;
      _ease.forward(from: 0);
    } else {
      _ease.stop();
      _phase.value = target;
    }
  }

  void _step() {
    final t = Curves.easeInOutCubic.transform(_ease.value);
    _phase.value = (
      lit: _from.lit + (_to.lit - _from.lit) * t,
      dim: _from.dim + (_to.dim - _from.dim) * t,
      stars: _from.stars + (_to.stars - _from.stars) * t,
    );
  }

  @override
  void dispose() {
    widget.session.removeListener(_update);
    _ease.dispose();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _phase);
}

/// The unlit part of the moon, drawn over the artwork. The shadow keeps a
/// little earthshine so the picture still reads faintly inside it.
class MoonShade extends StatelessWidget {
  const MoonShade(this.phase, {super.key});
  final ValueListenable<SleepPhase> phase;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(painter: _ShadePainter(phase), size: Size.infinite),
    ),
  );
}

/// The shadow of a waning moon lit on its left: the right limb, closed by a
/// half-ellipse terminator whose width follows the lit share.
Path moonShadow(Rect disc, double lit) {
  final c = disc.center, r = disc.width / 2;
  final rx = r * (2 * lit - 1).abs();
  final path = Path()
    ..moveTo(c.dx, c.dy - r)
    ..arcTo(disc, -math.pi / 2, math.pi, false);
  final ellipse = Rect.fromCenter(center: c, width: rx * 2, height: r * 2);
  // Gibbous: the terminator bulges right, a crescent of shadow. Crescent:
  // it bulges left and the shadow covers more than half.
  path.arcTo(ellipse, math.pi / 2, lit > .5 ? -math.pi : math.pi, false);
  return path..close();
}

class _ShadePainter extends CustomPainter {
  _ShadePainter(this.phase) : super(repaint: phase);
  final ValueListenable<SleepPhase> phase;

  @override
  void paint(Canvas canvas, Size size) {
    final lit = phase.value.lit;
    if (lit >= .999) return;
    final disc = Offset.zero & size;
    canvas.drawPath(
      moonShadow(disc.inflate(1), lit),
      Paint()
        ..color = background.withValues(alpha: .88)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * .012),
    );
  }

  @override
  bool shouldRepaint(_ShadePainter old) => old.phase != phase;
}

/// The whole stage darkening as the timer runs out. It never takes input.
class SleepDim extends StatelessWidget {
  const SleepDim(this.phase, {super.key});
  final ValueListenable<SleepPhase> phase;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(painter: _DimPainter(phase), size: Size.infinite),
    ),
  );
}

class _DimPainter extends CustomPainter {
  _DimPainter(this.phase) : super(repaint: phase);
  final ValueListenable<SleepPhase> phase;

  @override
  void paint(Canvas canvas, Size size) {
    final dim = phase.value.dim;
    if (dim <= .001) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.black.withValues(alpha: dim),
    );
  }

  @override
  bool shouldRepaint(_DimPainter old) => old.phase != phase;
}
