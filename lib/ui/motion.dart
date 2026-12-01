import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';

/// Sonvella's own moments. Sound here is drawn as strands under a night
/// sky, so a touch answers like a string or a star: playing sends rings out
/// like a struck bell, a favourite scatters a few stars, a released strand
/// is plucked, and a removed mix comes apart into its threads.

/// A light tap felt in the hand, for a choice made (play, favourite, a
/// strand at its end). Nothing on platforms without haptics.
void touch({bool strong = false}) {
  if (strong) {
    HapticFeedback.lightImpact();
  } else {
    HapticFeedback.selectionClick();
  }
}

/// Bumped when a mix is saved: every strand on screen is plucked at once,
/// the mix tied together in one shiver.
final strandsTied = ValueNotifier<int>(0);

/// Two soft rings that leave [child] when [on] turns true (the sound
/// starting), the way a struck bell's note spreads.
class SoundRings extends StatefulWidget {
  const SoundRings({super.key, required this.on, required this.child});
  final bool on;
  final Widget child;

  @override
  State<SoundRings> createState() => _SoundRingsState();
}

class _SoundRingsState extends State<SoundRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(SoundRings old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on && motionOf(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _RingsPainter(_c), child: widget.child);
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v >= 1) return;
    final c = size.center(Offset.zero);
    final r0 = size.shortestSide / 2;
    for (final lag in [0.0, .28]) {
      final p = ((v - lag) / (1 - lag)).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) continue;
      final e = Curves.easeOutCubic.transform(p);
      canvas.drawCircle(
        c,
        r0 + r0 * 1.1 * e,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * (1 - e) + .4
          ..color = paper.withValues(alpha: .5 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t;
}

/// A few small stars that fly out of [child] when [on] turns true (a
/// favourite kept), in [color], and fade.
class StarBurst extends StatefulWidget {
  const StarBurst({
    super.key,
    required this.on,
    required this.color,
    required this.child,
  });
  final bool on;
  final Color color;
  final Widget child;

  @override
  State<StarBurst> createState() => _StarBurstState();
}

class _StarBurstState extends State<StarBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(StarBurst old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on && motionOf(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: _BurstPainter(_c, widget.color),
    child: widget.child,
  );
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t, this.color) : super(repaint: t);
  final Animation<double> t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = t.value;
    if (v >= 1) return;
    final c = size.center(Offset.zero);
    final e = Curves.easeOutCubic.transform(v);
    final dot = Paint()..color = color.withValues(alpha: 1 - v);
    for (var i = 0; i < 7; i++) {
      final a = i / 7 * math.pi * 2 - math.pi / 2;
      final d = 8 + 16 * e * (i.isEven ? 1 : .75);
      final at = c + Offset(math.cos(a), math.sin(a)) * d;
      _star(canvas, at, (i.isEven ? 2.4 : 1.7) * (1 - .5 * v), dot);
    }
  }

  /// A four-pointed twinkle, as the sky draws its stars.
  static void _star(Canvas canvas, Offset at, double r, Paint paint) {
    final p = Path()
      ..moveTo(at.dx, at.dy - r * 1.8)
      ..quadraticBezierTo(at.dx, at.dy, at.dx + r * 1.8, at.dy)
      ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy + r * 1.8)
      ..quadraticBezierTo(at.dx, at.dy, at.dx - r * 1.8, at.dy)
      ..quadraticBezierTo(at.dx, at.dy, at.dx, at.dy - r * 1.8)
      ..close();
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t || old.color != color;
}

/// A removed mix comes apart into its threads: a picture of its row is cut
/// into thin bands that slide away sideways, each at its own pace, and
/// fade. The row itself can go at once; this plays above it.
Future<void> unravel(BuildContext context, GlobalKey boundary) async {
  if (!motionOf(context)) return;
  final box = boundary.currentContext?.findRenderObject();
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (box is! RenderRepaintBoundary || !box.attached || overlay == null) {
    return;
  }
  final rect = MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
  final ui.Image image;
  try {
    image = await box.toImage(
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
  } catch (_) {
    return;
  }
  if (!overlay.mounted) {
    image.dispose();
    return;
  }
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Unravel(
      image: image,
      rect: rect,
      onDone: () {
        entry.remove();
        image.dispose();
      },
    ),
  );
  overlay.insert(entry);
}

class _Unravel extends StatefulWidget {
  const _Unravel({
    required this.image,
    required this.rect,
    required this.onDone,
  });
  final ui.Image image;
  final Rect rect;
  final VoidCallback onDone;

  @override
  State<_Unravel> createState() => _UnravelState();
}

class _UnravelState extends State<_Unravel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c =
        AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 760),
          )
          ..addStatusListener((s) {
            if (s == AnimationStatus.completed) widget.onDone();
          })
          ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: CustomPaint(
        painter: _UnravelPainter(widget.image, widget.rect, _c),
      ),
    ),
  );
}

class _UnravelPainter extends CustomPainter {
  _UnravelPainter(this.image, this.rect, this.t) : super(repaint: t);
  final ui.Image image;
  final Rect rect;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    const band = 3.0;
    final rows = (rect.height / band).ceil();
    final sy = image.height / rect.height;
    final r = math.Random(rows);
    for (var i = 0; i < rows; i++) {
      final start = r.nextDouble() * .3;
      final v = ((t.value - start) / .7).clamp(0.0, 1.0);
      final e = Curves.easeInCubic.transform(v);
      final dir = i.isEven ? 1.0 : -1.0;
      // Each thread also waves a little as it is pulled.
      final wave = math.sin(v * math.pi * 2 + i * .7) * 3 * v;
      final dst = Rect.fromLTWH(
        rect.left + dir * rect.width * .9 * e,
        rect.top + i * band + wave,
        rect.width,
        band,
      );
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, i * band * sy, image.width.toDouble(), band * sy),
        dst,
        Paint()..color = Colors.black.withValues(alpha: 1 - v),
      );
    }
  }

  @override
  bool shouldRepaint(_UnravelPainter old) => old.image != image;
}
