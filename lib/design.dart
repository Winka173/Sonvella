import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'rain_edition.dart';

import 'strings.dart';

const background = Color(0xff101014);
const surface = Color(0xff1b1a20);
const paper = Color(0xfffaf3ec);
const soft = Color(0xffc4bbc6);
const mint = Color(0xffbfd7ce);
const amber = Color(0xfff7c89e);
const line = Color(0xff3d3541);
const artPath = 'assets/art/rain_observatory.webp';
const ariaArtPath = 'assets/art/aria_studio.webp';
const layerKeys = ['rain', 'air', 'score'];
const layerSubKeys = ['rainSub', 'airSub', 'scoreSub'];
const layerIcons = [
  Icons.grain_rounded,
  Icons.air_rounded,
  Icons.piano_outlined,
];
const layerColors = [Color(0xffb4cdda), Color(0xffbbd8be), Color(0xffe1c19b)];

enum ListeningVisual {
  world('world', 'instruments', artPath, mint, .42),
  rain('rain', 'rainSub', artPath, Color(0xffb4cdda), .67),
  wind('air', 'airSub', artPath, Color(0xffcad9b5), -.66),
  aria('score', 'scoreSub', ariaArtPath, amber, .66);

  const ListeningVisual(
    this.title,
    this.subtitle,
    this.art,
    this.accent,
    this.crop,
  );

  final String title;
  final String subtitle;
  final String art;
  final Color accent;
  final double crop;

  int? get layer => this == world ? null : index - 1;
  static ListeningVisual forLayer(int? layer) =>
      layer == null ? world : values[layer + 1];
}

TextStyle display(double size) => TextStyle(
  fontFamily: 'Baskervville',
  fontSize: size,
  height: 1.08,
  letterSpacing: -0.8,
  color: paper,
);
TextStyle get caption => const TextStyle(
  fontSize: 11,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.7,
  color: soft,
  height: 1.4,
);
String tr(BuildContext context, String key) => Strings.of(context)[key];

ThemeData makeTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: amber,
        brightness: Brightness.dark,
      ).copyWith(
        primary: amber,
        onPrimary: background,
        surface: surface,
        onSurface: paper,
        surfaceContainerHighest: const Color(0xff302732),
        onSurfaceVariant: soft,
        outline: line,
      );
  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: 'DM Sans',
    scaffoldBackgroundColor: background,
    dividerColor: line,
    focusColor: amber.withValues(alpha: 0.22),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        foregroundColor: background,
        backgroundColor: amber,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: 'DM Sans',
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    sliderTheme: const SliderThemeData(
      trackHeight: 3,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
      overlayShape: RoundSliderOverlayShape(overlayRadius: 18),
      activeTrackColor: amber,
      thumbColor: amber,
      inactiveTrackColor: line,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderSide: const BorderSide(color: line),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const ExcludeSemantics(
        child: CustomPaint(size: Size(33, 35), painter: _Mark()),
      ),
      const SizedBox(width: 10),
      Text('Sonvella', style: display(31)),
    ],
  );
}

class _Mark extends CustomPainter {
  const _Mark();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..color = mint;
    for (var i = 0; i < 3; i++) {
      final y = 12.0 + i * 5;
      canvas.drawPath(
        Path()
          ..moveTo(2, y + 7)
          ..cubicTo(8, y + 6, 10, y - 8, 17, y - 7)
          ..cubicTo(23, y - 7, 25, y + 2, 31, y - 1),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Mark oldDelegate) => false;
}

class Atmosphere extends StatefulWidget {
  const Atmosphere({
    super.key,
    required this.animate,
    this.visual = ListeningVisual.world,
    this.alignment,
    this.rain = RainEdition.rainfall,
  });
  final bool animate;
  final ListeningVisual visual;
  final Alignment? alignment;
  final RainEdition rain;
  @override
  State<Atmosphere> createState() => _AtmosphereState();
}

class _AtmosphereState extends State<Atmosphere>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _cycle;
  AppLifecycleState? _lifecycle;
  @override
  void initState() {
    super.initState();
    _lifecycle = WidgetsBinding.instance.lifecycleState;
    _cycle = AnimationController(vsync: this, duration: _period);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(Atmosphere oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visual != widget.visual || oldWidget.rain != widget.rain) {
      _cycle.stop();
      _cycle.duration = _period;
    }
    _sync();
  }

  Duration get _period => Duration(
    seconds: switch (widget.visual) {
      ListeningVisual.aria => 24,
      ListeningVisual.wind => 18,
      _ => switch (widget.rain) {
        RainEdition.rainfall => 5,
        RainEdition.terrace => 4,
        RainEdition.window => 11,
        RainEdition.roof => 8,
        RainEdition.gutter => 6,
        RainEdition.roofGutter => 9,
      },
    },
  );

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
    final visible =
        _lifecycle == null || _lifecycle == AppLifecycleState.resumed;
    if (widget.animate &&
        visible &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context)) {
      if (!_cycle.isAnimating) _cycle.repeat();
    } else {
      _cycle.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          widget.visual.art,
          fit: BoxFit.cover,
          alignment: widget.alignment ?? Alignment(widget.visual.crop, 0),
        ),
        if (widget.animate && !MediaQuery.disableAnimationsOf(context))
          RepaintBoundary(
            child: CustomPaint(
              painter: _Motion(_cycle, widget.visual, widget.rain),
            ),
          ),
      ],
    ),
  );
}

class _Motion extends CustomPainter {
  _Motion(this.phase, this.visual, this.rain) : super(repaint: phase);
  final Animation<double> phase;
  final ListeningVisual visual;
  final RainEdition rain;

  @override
  void paint(Canvas canvas, Size s) {
    if (visual == ListeningVisual.aria) {
      final glow = Rect.fromCircle(
        center: Offset(
          s.width * (.81 + math.sin(phase.value * math.pi * 2) * .06),
          s.height * .30,
        ),
        radius: s.shortestSide * .74,
      );
      canvas.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = RadialGradient(
            colors: const [Color(0x2ceb9a53), Color(0x00eb9a53)],
          ).createShader(glow),
      );
      final mote = Paint();
      for (var i = 0; i < 19; i++) {
        final drift = (phase.value + i * .173) % 1;
        mote.color = amber.withValues(alpha: math.sin(drift * math.pi) * .27);
        canvas.drawCircle(
          Offset(
            s.width * (.45 + (i * .618 % 1) * .52 + drift * .025),
            s.height * ((i * .381 % 1) - .12 * drift),
          ),
          1 + (i % 4) * .37,
          mote,
        );
      }
      return;
    }
    if (visual == ListeningVisual.wind) {
      for (var i = 0; i < 3; i++) {
        final drift = (phase.value + i / 3) % 1;
        final rect = Rect.fromCenter(
          center: Offset(
            s.width * (1.3 - drift * 1.6),
            s.height * (.48 + i * .16),
          ),
          width: s.width * 1.2,
          height: s.height * .16,
        );
        canvas.drawOval(
          rect,
          Paint()
            ..shader = RadialGradient(
              colors: [
                mint.withValues(alpha: .13 * math.sin(drift * math.pi)),
                mint.withValues(alpha: 0),
              ],
            ).createShader(rect),
        );
      }
      return;
    }
    final (count, tilt, length, color) = switch (rain) {
      RainEdition.rainfall => (
        visual == ListeningVisual.rain ? 35 : 22,
        2.5,
        7.0,
        0x42d8e6eb,
      ),
      RainEdition.terrace => (28, 5.0, 12.0, 0x48e0e8eb),
      RainEdition.window => (17, .4, 4.0, 0x50aac4db),
      RainEdition.roof => (16, 1.5, 10.0, 0x3bd8c6aa),
      RainEdition.gutter => (12, .8, 15.0, 0x4bbad5d9),
      RainEdition.roofGutter => (19, 1.0, 11.0, 0x4098c2cf),
    };
    final pen = Paint()
      ..strokeWidth = .8
      ..color = Color(color);
    for (var i = 0; i < count; i++) {
      final t = (i * .381966 + phase.value * (1 + i % 2)) % 1;
      final x = ((i * .618034 + t * .025) % 1) * s.width;
      final y = t * (s.height + 12) - 12;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + tilt, y + length + math.sin(i) * 2),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Motion oldDelegate) =>
      phase != oldDelegate.phase ||
      visual != oldDelegate.visual ||
      rain != oldDelegate.rain;
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: caption.copyWith(color: color));
}

class LevelSlider extends StatelessWidget {
  const LevelSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.color = mint,
  });
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final Color color;
  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    child: Slider(
      value: value,
      onChanged: onChanged,
      activeColor: color,
      thumbColor: color,
      semanticFormatterCallback: (v) => '${(v * 100).round()}%',
    ),
  );
}
