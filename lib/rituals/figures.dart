import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';
import '../scene/art.dart';
import '../scene/living.dart';

/// Painted cut-outs, decoded once and shared by the figures.
class Cutouts {
  Cutouts._();
  static final _images = <String, ui.Image>{};

  static ui.Image? of(String name) => _images[name];

  /// Loads what the bundle holds; a figure without its cut-outs is not drawn.
  static Future<void> load(String name) async {
    if (_images.containsKey(name) ||
        !ArtShelf.instance.has('assets/art/$name.webp')) {
      return;
    }
    try {
      final data = await rootBundle.load('assets/art/$name.webp');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      _images[name] = (await codec.getNextFrame()).image;
    } catch (error) {
      debugPrint('Sonvella: $name is not drawn: $error');
    }
  }
}

/// Repaints a figure up to 30 times a second while [run] is true and the
/// screen may move; otherwise the last frame stands.
mixin _Alive<T extends StatefulWidget> on State<T>, TickerProvider {
  final clock = ValueNotifier<double>(0);
  Ticker? _ticker;
  double _base = 0;

  bool get run;

  void loadAll(List<String> names) => unawaited(
    Future.wait(names.map(Cutouts.load)).then((_) {
      if (!mounted) return;
      setState(() {});
      sync();
    }),
  );

  void sync() {
    final go = run && sceneMayMove(context, null);
    if (go && _ticker == null) {
      _base = clock.value;
      _ticker = createTicker((elapsed) {
        final now = _base + elapsed.inMicroseconds / 1e6;
        if (now - clock.value >= LivingScene.frame - .004) clock.value = now;
      });
      unawaited(_ticker!.start());
    } else if (!go) {
      _ticker?.dispose();
      _ticker = null;
    }
  }

  void stopAlive() {
    _ticker?.dispose();
    clock.dispose();
  }
}

/// The breath itself: 1 at the top of an in-breath, near 0 when it is out,
/// moving over the real length of each phase. Everything on the page that
/// breathes follows this one value. With reduced motion it only changes state.
class BreathPace extends StatefulWidget {
  const BreathPace({
    super.key,
    required this.running,
    required this.box,
    required this.elapsed,
    required this.builder,
  });
  final bool running, box;
  final int elapsed;
  final Widget Function(BuildContext context, Animation<double> breath) builder;

  /// Out, in, and how it waits before the practice starts.
  static const out = .06, full = 1.0, waiting = .55;

  @override
  State<BreathPace> createState() => _BreathPaceState();
}

class _BreathPaceState extends State<BreathPace>
    with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    value: BreathPace.waiting,
  );
  int? _phase;

  // (phase index, seconds left in the phase, where the breath is going)
  (int, int, double) _now() {
    const up = BreathPace.full, down = BreathPace.out;
    if (widget.box) {
      final beat = widget.elapsed % 16;
      final phase = beat ~/ 4;
      return (phase, 4 - beat % 4, const [up, up, down, down][phase]);
    }
    final beat = widget.elapsed % 10;
    return beat < 4 ? (0, 4 - beat, up) : (1, 10 - beat, down);
  }

  @override
  void didUpdateWidget(BreathPace old) {
    super.didUpdateWidget(old);
    if (!widget.running) {
      _phase = null;
      if (_breath.value != BreathPace.waiting) {
        unawaited(
          _breath.animateTo(
            BreathPace.waiting,
            duration: timed(context, const Duration(milliseconds: 1600)),
            curve: Curves.easeInOutSine,
          ),
        );
      }
      return;
    }
    final (phase, left, target) = _now();
    final key = widget.elapsed ~/ (widget.box ? 16 : 10) * 4 + phase;
    if (key == _phase) return;
    _phase = key;
    unawaited(
      _breath.animateTo(
        target,
        duration: timed(context, Duration(seconds: math.max(1, left))),
        curve: Curves.easeInOutSine,
      ),
    );
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _breath);
}

/// The breath as a night flower on the water: it opens while you breathe in
/// and folds while you breathe out.
class BreathFlower extends StatefulWidget {
  const BreathFlower({
    super.key,
    required this.breath,
    required this.running,
    required this.size,
  });
  final Animation<double> breath;
  final bool running;
  final double size;

  @override
  State<BreathFlower> createState() => _BreathFlowerState();
}

class _BreathFlowerState extends State<BreathFlower>
    with TickerProviderStateMixin, _Alive {
  static const _parts = [
    'lotus_outer',
    'lotus_inner',
    'lotus_heart',
    'lotus_leaf',
  ];

  @override
  bool get run => widget.running && Cutouts.of(_parts.first) != null;

  @override
  void initState() {
    super.initState();
    loadAll(_parts);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sync();
  }

  @override
  void didUpdateWidget(BreathFlower old) {
    super.didUpdateWidget(old);
    sync();
  }

  @override
  void dispose() {
    stopAlive();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(widget.size),
        painter: _FlowerPainter(widget.breath, clock, [
          for (final part in _parts) Cutouts.of(part),
        ]),
      ),
    ),
  );
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter(this.bloom, this.clock, this.parts)
    : super(repaint: Listenable.merge([bloom, clock]));
  final Animation<double> bloom;
  final ValueNotifier<double> clock;
  final List<ui.Image?> parts;

  /// Petals from the outside in: how many, how long, which cut-out, how late
  /// each ring opens after the one outside it, and its light.
  static const _rings = [
    (count: 10, length: .98, inner: false, lag: .0, light: .62),
    (count: 9, length: .84, inner: false, lag: .1, light: .8),
    (count: 8, length: .66, inner: true, lag: .2, light: .92),
    (count: 6, length: .46, inner: true, lag: .3, light: 1.0),
  ];

  void _put(Canvas canvas, ui.Image image, Rect to, Paint paint) =>
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        to,
        paint,
      );

  @override
  void paint(Canvas canvas, Size size) {
    final [outer, inner, heart, leaf] = parts;
    if (outer == null || inner == null || heart == null) return;
    final r = size.shortestSide / 2;
    final o = bloom.value;
    final t = clock.value;
    canvas
      ..save()
      ..translate(size.width / 2, size.height * .53)
      // Seen from the bank, not from above.
      ..scale(1, .8);

    if (leaf != null) {
      for (final (i, at) in const [
        (Offset(-.62, .34), .78),
        (Offset(.66, .22), .66),
        (Offset(.12, -.62), .52),
      ].indexed) {
        canvas
          ..save()
          ..translate(
            at.$1.dx * r + math.sin(t * .33 + i * 2) * r * .008,
            at.$1.dy * r + math.cos(t * .27 + i) * r * .008,
          )
          ..rotate(i * 2.1 + math.sin(t * .21 + i) * .03);
        _put(
          canvas,
          leaf,
          Rect.fromCircle(center: Offset.zero, radius: r * at.$2 * .62),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..colorFilter = const ColorFilter.mode(
              Color(0xff8fa6ac),
              BlendMode.modulate,
            ),
        );
        canvas.restore();
      }
    }

    // Moonlight gathering in the flower as it opens.
    canvas.drawCircle(
      Offset.zero,
      r * 1.25,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset.zero,
          r * 1.25,
          [
            paper.withValues(alpha: .10 + .20 * o),
            mint.withValues(alpha: .04 + .07 * o),
            mint.withValues(alpha: 0),
          ],
          const [0, .45, 1],
        ),
    );

    for (final (k, ring) in _rings.indexed) {
      final e = Curves.easeInOut.transform(
        ((o * (1 + ring.lag) - ring.lag)).clamp(0.0, 1.0),
      );
      final image = ring.inner ? inner : outer;
      // Folded petals stand up: short to the eye, narrow and close together.
      final length = r * ring.length * (.40 + .60 * e);
      final width =
          length * image.width / image.height * (1.05 + .55 * (1 - e));
      final shade = ring.light * (.70 + .30 * e);
      final paint = Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = ColorFilter.mode(
          Color.from(
            alpha: 1,
            red: shade,
            green: shade,
            blue: math.min(1, shade * 1.03),
          ),
          BlendMode.modulate,
        );
      final turn = k * .33 + (1 - e) * .34;
      // Alternate petals first, so each second one lies over its neighbours.
      for (final odd in const [0, 1]) {
        for (var i = odd; i < ring.count; i += 2) {
          final uneven = math.sin(i * 2.4 + k * 1.7);
          canvas
            ..save()
            ..rotate(
              turn +
                  i / ring.count * math.pi * 2 +
                  uneven * .05 +
                  math.sin(t * .6 + i * 1.3 + k) * .012,
            );
          _put(
            canvas,
            image,
            Rect.fromLTWH(
              -width / 2,
              -length * (1 + uneven * .035) - r * .03,
              width,
              length * (1 + uneven * .035),
            ),
            paint,
          );
          canvas.restore();
        }
      }
    }
    final h = r * (.13 + .10 * o);
    _put(
      canvas,
      heart,
      Rect.fromCircle(center: Offset.zero, radius: h),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FlowerPainter old) =>
      old.parts.length != parts.length || !_same(old.parts, parts);
  static bool _same(List<Object?> a, List<Object?> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The focus plan as a candle: lit at the start, a little shorter each
/// minute, resting low during a break, and out when the plan is over.
class FocusCandle extends StatefulWidget {
  const FocusCandle({
    super.key,
    required this.lit,
    required this.resting,
    required this.left,
    required this.size,
  });

  final bool lit, resting;

  /// How much of the whole plan is still to come, 1 to 0.
  final double left;
  final Size size;

  @override
  State<FocusCandle> createState() => _FocusCandleState();
}

class _FocusCandleState extends State<FocusCandle>
    with TickerProviderStateMixin, _Alive {
  static const _parts = ['candle', 'flame'];
  late final _flame = AnimationController(vsync: this, value: _want);

  double get _want => !widget.lit
      ? 0
      : widget.resting
      ? .45
      : 1;

  @override
  bool get run => widget.lit && Cutouts.of(_parts.first) != null;

  @override
  void initState() {
    super.initState();
    loadAll(_parts);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sync();
  }

  @override
  void didUpdateWidget(FocusCandle old) {
    super.didUpdateWidget(old);
    sync();
    if (old.lit != widget.lit || old.resting != widget.resting) {
      unawaited(
        _flame.animateTo(
          _want,
          duration: timed(
            context,
            Duration(milliseconds: widget.lit ? 1400 : 420),
          ),
          // Lit, the flame reaches up once and settles.
          curve: widget.lit && !widget.resting
              ? Curves.easeOutBack
              : Curves.easeOutCubic,
        ),
      );
    }
  }

  @override
  void dispose() {
    _flame.dispose();
    stopAlive();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        size: widget.size,
        painter: _CandlePainter(
          Cutouts.of('candle'),
          Cutouts.of('flame'),
          _flame,
          clock,
          widget.left.clamp(0.0, 1.0),
        ),
      ),
    ),
  );
}

class _CandlePainter extends CustomPainter {
  _CandlePainter(this.candle, this.flame, this.fire, this.clock, this.left)
    : super(repaint: Listenable.merge([fire, clock]));
  final ui.Image? candle, flame;
  final Animation<double> fire;
  final ValueNotifier<double> clock;
  final double left;

  /// Where the cut-out divides: wick and rim, wax that burns away, holder.
  static const rim = .20, holder = .74;

  @override
  void paint(Canvas canvas, Size size) {
    final candle = this.candle;
    if (candle == null) return;
    final iw = candle.width.toDouble(), ih = candle.height.toDouble();
    // Room above the wick for the flame.
    final h = size.height * .78;
    final w = h * iw / ih;
    final x = (size.width - w) / 2;
    final bottom = size.height;
    final lit = fire.value.clamp(0.0, 1.2);
    final holderH = h * (1 - holder);
    final wax = h * (holder - rim) * (.10 + .90 * left);
    final rimH = h * rim;
    final top = bottom - holderH - wax - rimH;
    final t = clock.value;
    final waver =
        math.sin(t * 7.3) * .5 +
        math.sin(t * 11.9 + 1) * .3 +
        math.sin(t * 3.1);
    final wick = Offset(size.width / 2, top + rimH * .32);

    if (lit > .01) {
      final reach = size.height * (.78 + .02 * waver) * (.5 + .5 * lit);
      final light = Offset(wick.dx, wick.dy - rimH * .3);
      canvas.drawCircle(
        light,
        reach,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(
            light,
            reach,
            [
              amber.withValues(alpha: (.34 + .02 * waver) * lit),
              const Color(0xffc47a3a).withValues(alpha: .13 * lit),
              const Color(0x00c47a3a),
            ],
            const [0, .38, 1],
          ),
      );
    }

    // The wax glows from within near the flame.
    final shade = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = ColorFilter.mode(
        Color.lerp(const Color(0xff8d8a98), Colors.white, lit.clamp(0, 1))!,
        BlendMode.modulate,
      );
    void slice(double from, double to, double y, double height) =>
        canvas.drawImageRect(
          candle,
          Rect.fromLTRB(0, ih * from, iw, ih * to),
          // A hair of overlap, so no seam shows between the parts.
          Rect.fromLTWH(x, y, w, height + .6),
          shade,
        );
    slice(rim, holder, top + rimH, wax);
    slice(holder, 1, bottom - holderH, holderH);
    slice(0, rim, top, rimH);

    final flame = this.flame;
    if (flame == null || lit < .02) return;
    final fh = size.height * .24 * lit * (1 + .035 * waver);
    final fw = fh * flame.width / flame.height * (1 - .03 * waver);
    canvas
      ..save()
      ..translate(wick.dx, wick.dy)
      ..skew(.045 * math.sin(t * 2.3) + .02 * waver, 0)
      ..drawImageRect(
        flame,
        Rect.fromLTWH(0, 0, flame.width.toDouble(), flame.height.toDouble()),
        Rect.fromLTWH(-fw / 2, -fh * .94, fw, fh),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..blendMode = BlendMode.screen,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_CandlePainter old) =>
      old.candle != candle || old.flame != flame || old.left != left;
}
