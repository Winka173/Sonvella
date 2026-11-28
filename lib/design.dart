import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'rain_edition.dart';

import 'strings.dart';

// Night sky, deep: a cool near-black ground (not navy), moonlight ink.
const background = Color(0xff07080e);
const surface = Color(0xff10121a);
const paper = Color(0xfff4efe6);
const soft = Color(0xffbebacb);
const mint = Color(0xffb9d8cb);
const amber = Color(0xfff2d3a0);
const line = Color(0xff2e3242);
const raised = Color(0xff1c1f2b);
const faint = Color(0xffa09cb0);
const negative = Color(0xfff0918b);

/// Styles that replace the inherited one (chips, animated labels) name the
/// face, or the platform default would show instead.
const sans = 'Be Vietnam Pro';

/// Display face: Spectral, light for titles, regular under 24 px.
const serif = 'Spectral';
const artPath = 'assets/art/rain_observatory.webp';
const ariaArtPath = 'assets/art/aria_studio.webp';
const layerKeys = ['rain', 'air', 'score'];
const layerSubKeys = ['rainSub', 'airSub', 'scoreSub'];
const layerIcons = [
  Icons.grain_rounded,
  Icons.air_rounded,
  Icons.piano_outlined,
];

/// Rain, wind and piano: the only hues on data (strands, knobs, stars).
const layerColors = [Color(0xff9cc4ea), Color(0xffa6d8c0), Color(0xfff0c78e)];

enum ListeningVisual {
  world('world', 'instruments', artPath, mint, .42),
  rain('rain', 'rainSub', artPath, Color(0xff9cc4ea), .67),
  wind('air', 'airSub', artPath, Color(0xffa6d8c0), -.66),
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
  fontFamily: serif,
  fontSize: size,
  fontWeight: size >= 24 ? FontWeight.w300 : FontWeight.w400,
  // Room above the cap height for stacked Vietnamese marks (ẳ, ỡ, ự).
  height: size >= 28 ? 1.16 : 1.22,
  letterSpacing: size >= 28 ? -0.5 : -0.1,
  color: paper,
);

/// Figures that update in place (times, levels) keep one width per digit.
const figures = [FontFeature.tabularFigures()];

String tr(BuildContext context, String key) => Strings.of(context)[key];

/// Motion tokens. Every transition reads [motionOf] so the OS reduced-motion
/// setting turns travel off without removing the change itself.
const quick = Duration(milliseconds: 160);
const settle = Duration(milliseconds: 280);
const travel = Duration(milliseconds: 420);
const ease = Curves.easeOutCubic;
bool motionOf(BuildContext context) => !MediaQuery.disableAnimationsOf(context);
// One millisecond rather than zero: a zero-length AnimatedSize completes
// inside its own layout and asserts.
Duration timed(BuildContext context, Duration value) =>
    motionOf(context) ? value : const Duration(milliseconds: 1);

ThemeData makeTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: amber,
        brightness: Brightness.dark,
      ).copyWith(
        primary: paper,
        onPrimary: background,
        secondary: mint,
        surface: background,
        onSurface: paper,
        surfaceContainerLowest: background,
        surfaceContainerLow: surface,
        surfaceContainer: surface,
        surfaceContainerHigh: raised,
        surfaceContainerHighest: raised,
        onSurfaceVariant: soft,
        outline: line,
        outlineVariant: line,
        error: negative,
      );
  final pill = WidgetStateProperty.all<OutlinedBorder>(const StadiumBorder());
  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: sans,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    dividerColor: line,
    dividerTheme: const DividerThemeData(color: line, space: 1, thickness: 1),
    focusColor: paper.withValues(alpha: .14),
    hoverColor: paper.withValues(alpha: .05),
    splashFactory: InkSparkle.splashFactory,
    textTheme: const TextTheme(
      bodyLarge: TextStyle(fontSize: 16, height: 1.45, color: paper),
      bodyMedium: TextStyle(fontSize: 15, height: 1.45, color: paper),
      bodySmall: TextStyle(fontSize: 13, height: 1.4, color: soft),
      labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: display(24),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        foregroundColor: background,
        backgroundColor: paper,
        disabledBackgroundColor: raised,
        disabledForegroundColor: faint,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: sans,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ).copyWith(shape: pill),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: paper,
        side: const BorderSide(color: line),
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        textStyle: const TextStyle(
          fontFamily: sans,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ).copyWith(shape: pill),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: paper,
        minimumSize: const Size(48, 44),
        textStyle: const TextStyle(
          fontFamily: sans,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ).copyWith(shape: pill),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: paper,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: background,
      selectedColor: raised,
      disabledColor: background,
      side: const BorderSide(color: line),
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(fontFamily: sans, fontSize: 14, color: paper),
      secondaryLabelStyle: const TextStyle(
        fontFamily: sans,
        fontSize: 14,
        color: paper,
      ),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    ),
    sliderTheme: const SliderThemeData(
      trackHeight: 3,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7),
      overlayShape: RoundSliderOverlayShape(overlayRadius: 20),
      activeTrackColor: paper,
      thumbColor: paper,
      inactiveTrackColor: line,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: mint,
      linearTrackColor: raised,
      linearMinHeight: 4,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      dragHandleColor: line,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: paper,
      contentTextStyle: TextStyle(
        fontFamily: sans,
        color: background,
        fontSize: 14,
      ),
    ),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 500),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(
        borderSide: const BorderSide(color: line),
        borderRadius: BorderRadius.circular(12),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: line),
        borderRadius: BorderRadius.circular(12),
      ),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key, this.size = 31, this.name = true});
  final double size;
  final bool name;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(
        child: CustomPaint(
          size: Size(size * 1.06, size * 1.13),
          painter: const _Mark(),
        ),
      ),
      if (name) ...[
        SizedBox(width: size * .3),
        Text('Sonvella', style: display(size)),
      ],
    ],
  );
}

class _Mark extends CustomPainter {
  const _Mark();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 33, size.height / 35);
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
          gaplessPlayback: true,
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
