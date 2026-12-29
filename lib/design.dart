import 'package:material_ui/material_ui.dart';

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

/// Faces tried after the bundled ones. Empty in the app, where the phone finds
/// Arabic, Indic, Thai and Han faces itself; store pictures drawn in a host
/// test have no such fallback, so they load faces and list them here.
List<String> scriptFallback = const [];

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

/// Downloaded recordings in the mix: a fourth hue, lighter than the night.
const downloadColor = Color(0xffc8bfe8);

/// The four listening entries. Their pictures come from `scene/art.dart`.
enum ListeningVisual {
  world('world', 'instruments', mint),
  rain('rain', 'rainSub', Color(0xff9cc4ea)),
  wind('air', 'airSub', Color(0xffa6d8c0)),
  aria('score', 'scoreSub', amber);

  const ListeningVisual(this.title, this.subtitle, this.accent);

  final String title;
  final String subtitle;
  final Color accent;

  int? get layer => this == world ? null : index - 1;
  static ListeningVisual forLayer(int? layer) =>
      layer == null ? world : values[layer + 1];
}

TextStyle display(double size) => TextStyle(
  fontFamily: serif,
  fontFamilyFallback: scriptFallback,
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
    fontFamilyFallback: scriptFallback,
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
        textStyle: TextStyle(
          fontFamily: sans,
          fontFamilyFallback: scriptFallback,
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
        textStyle: TextStyle(
          fontFamily: sans,
          fontFamilyFallback: scriptFallback,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ).copyWith(shape: pill),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: paper,
        minimumSize: const Size(48, 44),
        textStyle: TextStyle(
          fontFamily: sans,
          fontFamilyFallback: scriptFallback,
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ).copyWith(shape: pill),
    ),
    iconButtonTheme: IconButtonThemeData(
      style:
          IconButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: paper,
          ).copyWith(
            // Tab shows where the keyboard is: a ring on the focused button.
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? const BorderSide(color: paper, width: 2)
                  : null,
            ),
          ),
    ),
    // A chosen chip is filled and outlined in light, so the choice reads on
    // the ground and inside a panel alike (Library filters, Focus activity).
    chipTheme: ChipThemeData(
      backgroundColor: Colors.transparent,
      selectedColor: raised,
      disabledColor: background,
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected) ? soft : line,
        ),
      ),
      shape: const StadiumBorder(),
      // A chosen chip's label (the secondary style) is set in 600.
      labelStyle: TextStyle(
        fontFamily: sans,
        fontFamilyFallback: scriptFallback,
        fontSize: 14,
        color: paper,
      ),
      secondaryLabelStyle: TextStyle(
        fontFamily: sans,
        fontFamilyFallback: scriptFallback,
        fontSize: 14,
        color: paper,
        fontWeight: FontWeight.w600,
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
    // Dialogs keep a readable measure on wide windows.
    dialogTheme: DialogThemeData(
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 560),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: paper,
      contentTextStyle: TextStyle(
        fontFamily: sans,
        fontFamilyFallback: scriptFallback,
        color: background,
        fontSize: 14,
      ),
    ),
    tooltipTheme: const TooltipThemeData(
      waitDuration: Duration(milliseconds: 500),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      // An error is read whole, at any text size.
      errorMaxLines: 6,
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

/// An [AnimatedSwitcher] for what may change while its place is asleep
/// (the stage on its way up): there the new thing simply stands, where a
/// frozen fade kept showing the old one and played it on arrival.
class AwakeSwitcher extends StatelessWidget {
  const AwakeSwitcher({
    super.key,
    required this.duration,
    this.curve = Curves.linear,
    this.layoutBuilder = AnimatedSwitcher.defaultLayoutBuilder,
    required this.child,
  });
  final Duration duration;
  final Curve curve;
  final AnimatedSwitcherLayoutBuilder layoutBuilder;
  final Widget child;

  @override
  Widget build(BuildContext context) => TickerMode.valuesOf(context).enabled
      ? AnimatedSwitcher(
          duration: duration,
          switchInCurve: curve,
          switchOutCurve: curve,
          layoutBuilder: layoutBuilder,
          child: child,
        )
      : child;
}
