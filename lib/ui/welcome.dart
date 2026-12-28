import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content/shelf.dart';
import '../content/sound_scenes.dart';
import '../design.dart';
import '../scene/art.dart';

const _seenKey = 'sonvella.welcome.v1';

Future<bool> welcomeSeen() async {
  try {
    return await SharedPreferencesAsync().getBool(_seenKey) ?? false;
  } catch (_) {
    // Better no film than one that returns at every start.
    return true;
  }
}

Future<void> markWelcomeSeen() async {
  try {
    await SharedPreferencesAsync().setBool(_seenKey, true);
  } catch (error) {
    debugPrint('Sonvella welcome: $error');
  }
}

/// The film again, from Settings.
Future<void> openWelcome(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        settings: const RouteSettings(name: '/welcome'),
        transitionDuration: timed(context, settle),
        reverseTransitionDuration: timed(context, settle),
        pageBuilder: (page, _, _) => WelcomePage(
          packs: DownloadsScope.maybeOf(context) != null,
          onDone: () => Navigator.of(page).pop(),
        ),
        transitionsBuilder: (_, a, _, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );

/// How long each part plays before it rests.
const welcomeLengths = [
  Duration(milliseconds: 4600),
  Duration(milliseconds: 5000),
  Duration(milliseconds: 5000),
];

/// A film in three parts that plays by itself: the moon opens onto three
/// places, sinks into the strands of a mix, and wanes with the sleep timer
/// into the bedside clock. Nothing in it is a control. Skip and the last
/// button only close it.
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key, required this.onDone, this.packs = true});
  final VoidCallback onDone;

  /// This device has the store's recordings; without them the film shows
  /// only places made from the sounds in the app.
  final bool packs;

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  static const _pages = 3;
  static const _pause = Duration(milliseconds: 1500);
  late final _film = AnimationController(
    vsync: this,
    upperBound: _pages.toDouble(),
  )..addStatusListener(_rested);
  int _page = 0;
  bool _still = false, _started = false;

  /// The film turns its own pages until the person turns one.
  bool _auto = true;
  Timer? _turn;
  DateTime _pressed = DateTime(0);
  double _dragged = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = !motionOf(context);
    if (MediaQuery.accessibleNavigationOf(context)) _auto = false;
    if (_started && still == _still) return;
    _still = still;
    _started = true;
    _play();
  }

  @override
  void dispose() {
    _turn?.cancel();
    _film.dispose();
    super.dispose();
  }

  void _play() {
    _turn?.cancel();
    final rest = _page + 1.0;
    if (_still) {
      _film.value = rest;
      return;
    }
    final back = _film.value > rest;
    if (!back && _film.value < _page) _film.value = _page.toDouble();
    unawaited(
      _film.animateTo(
        rest,
        duration: back
            ? const Duration(milliseconds: 600)
            : welcomeLengths[_page] * (rest - _film.value).clamp(.02, 1.0),
        curve: back ? Curves.easeInOut : Curves.linear,
      ),
    );
  }

  void _rested(AnimationStatus status) {
    if (!status.isCompleted && !status.isDismissed) return;
    if (_still || !_auto || _page == _pages - 1) return;
    _turn?.cancel();
    _turn = Timer(_pause, () => _go(_page + 1));
  }

  void _go(int page) {
    if (page < 0 || page >= _pages) return;
    setState(() => _page = page);
    _play();
  }

  void _byHand(int page) {
    _auto = false;
    _go(page);
  }

  /// The second half of a double tap never presses the next page's button.
  void _next() {
    final now = DateTime.now();
    if (now.difference(_pressed) < const Duration(milliseconds: 400)) return;
    _pressed = now;
    _page == _pages - 1 ? widget.onDone() : _byHand(_page + 1);
  }

  int get _way => Directionality.of(context) == TextDirection.rtl ? 1 : -1;

  @override
  Widget build(BuildContext context) {
    final last = _page == _pages - 1;
    return PopScope<void>(
      canPop: _page == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _byHand(_page - 1);
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): widget.onDone,
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              _byHand(_page - _way),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              _byHand(_page + _way),
        },
        child: Scaffold(
          body: SafeArea(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              excludeFromSemantics: true,
              onHorizontalDragStart: (_) => _dragged = 0,
              onHorizontalDragUpdate: (d) => _dragged += d.primaryDelta ?? 0,
              onHorizontalDragEnd: (d) {
                final way = _dragged * _way;
                if (way.abs() < 40) return;
                _byHand(way > 0 ? _page + 1 : _page - 1);
              },
              child: LayoutBuilder(
                builder: (context, box) => Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: TextButton(
                          key: const ValueKey('welcome-skip'),
                          onPressed: widget.onDone,
                          child: Text(tr(context, 'skip')),
                        ),
                      ),
                    ),
                    Expanded(child: _body(context, box)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                      child: Column(
                        children: [
                          _Dots(page: _page, count: _pages),
                          const SizedBox(height: 16),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                key: const ValueKey('welcome-next'),
                                autofocus: true,
                                onPressed: _next,
                                child: Text(
                                  tr(context, last ? 'widgetOpen' : 'next'),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, BoxConstraints box) {
    final story = WelcomeStory(position: _film, packs: widget.packs);
    if (box.maxWidth >= 720 && box.maxWidth > box.maxHeight) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Row(
          children: [
            Expanded(flex: 6, child: story),
            const SizedBox(width: 40),
            Expanded(
              flex: 5,
              child: Center(
                child: SingleChildScrollView(child: _words(context, true)),
              ),
            ),
          ],
        ),
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: LayoutBuilder(
            builder: (context, box) {
              final words = _wordsHeight(context, box.maxWidth);
              final room = box.maxHeight - words;
              final text = SizedBox(
                height: words,
                child: _words(context, false),
              );
              // Not enough height for both: they scroll above the button.
              if (room < 200) {
                return SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(height: 200, child: story),
                      text,
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  Expanded(child: story),
                  text,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  static const _gapTop = 20.0, _gap = 8.0;

  TextScaler _titleScale(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);

  /// The tallest page's words, so the picture keeps one size.
  double _wordsHeight(BuildContext context, double width) {
    var tallest = 0.0;
    for (var i = 1; i <= _pages; i++) {
      var height = _gapTop + _gap;
      for (final (key, style, scale) in [
        ('welcomeTitle$i', display(28), _titleScale(context)),
        ('welcomeLine$i', _line, MediaQuery.textScalerOf(context)),
      ]) {
        final painter = TextPainter(
          text: TextSpan(
            text: tr(context, key),
            style: DefaultTextStyle.of(context).style.merge(style),
          ),
          textDirection: Directionality.of(context),
          textScaler: scale,
        )..layout(maxWidth: width);
        height += painter.height;
        painter.dispose();
      }
      tallest = math.max(tallest, height);
    }
    return tallest.ceilToDouble() + 2;
  }

  static const _line = TextStyle(fontSize: 15.5, height: 1.45, color: soft);

  Widget _words(BuildContext context, bool wide) => AnimatedSwitcher(
    duration: timed(context, settle),
    layoutBuilder: (current, previous) => Stack(
      alignment: AlignmentDirectional.topStart,
      children: [...previous, ?current],
    ),
    child: Semantics(
      key: ValueKey(_page),
      container: true,
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!wide) const SizedBox(height: _gapTop),
          Semantics(
            header: true,
            child: Text(
              tr(context, 'welcomeTitle${_page + 1}'),
              textScaler: _titleScale(context),
              style: display(wide ? 40 : 28),
            ),
          ),
          const SizedBox(height: _gap),
          Text(tr(context, 'welcomeLine${_page + 1}'), style: _line),
        ],
      ),
    ),
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.page, required this.count});
  final int page, count;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: timed(context, settle),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == page ? 22 : 7,
            height: 7,
            decoration: ShapeDecoration(
              color: i == page ? paper : line,
              shape: const StadiumBorder(),
            ),
          ),
      ],
    ),
  );
}

/// The film's stage at [position] (page n plays from n to n + 1).
class WelcomeStory extends StatefulWidget {
  const WelcomeStory({super.key, required this.position, required this.packs});
  final Animation<double> position;
  final bool packs;

  List<String> get pictures => [
    for (final path
        in packs
            ? const ['attic_rain', 'winter_hearth', 'starship_cabin']
            : const ['', 'attic_rain', 'piano_window'])
      SoundScene.byId(path)?.art ?? artPath,
  ];

  @override
  State<WelcomeStory> createState() => _WelcomeStoryState();
}

class _WelcomeStoryState extends State<WelcomeStory> {
  late final List<ui.Image?> _images = List.filled(
    widget.pictures.length,
    null,
  );
  final _streams = <(ImageStream, ImageStreamListener)>[];

  @override
  void initState() {
    super.initState();
    for (final (i, path) in widget.pictures.indexed) {
      final stream = ResizeImage(
        AssetImage(sceneCover(path).path),
        height: 480,
      ).resolve(ImageConfiguration.empty);
      final listener = ImageStreamListener((info, _) {
        if (!mounted) return info.dispose();
        setState(() {
          _images[i]?.dispose();
          _images[i] = info.image;
        });
      }, onError: (_, _) {});
      _streams.add((stream, listener));
      stream.addListener(listener);
    }
  }

  @override
  void dispose() {
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    for (final image in _images) {
      image?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: CustomPaint(
          size: Size.infinite,
          painter: _StoryPainter(widget.position, [
            ..._images,
          ], MaterialLocalizations.of(context)),
        ),
      ),
    ),
  );
}

class _StoryPainter extends CustomPainter {
  _StoryPainter(this.position, this.pictures, this.words)
    : super(repaint: position);
  final Animation<double> position;
  final List<ui.Image?> pictures;
  final MaterialLocalizations words;

  /// The story is drawn in these units and always shown whole.
  static const box = Size(360, 420);

  static final _stars = [
    for (final (i, random) in List.filled(46, math.Random(7)).indexed)
      (
        x: random.nextDouble(),
        y: random.nextDouble(),
        r: .5 + random.nextDouble() * .9,
        phase: i * 1.7,
      ),
  ];

  static double _ease(
    double t,
    double from,
    double to, [
    Curve curve = Curves.easeInOutCubic,
  ]) => curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final v = position.value;
    final page = v <= 0 ? 0 : math.min(v.ceil() - 1, 2);
    final t = v - page;
    // How far each part has come: 0 before it, 1 after it.
    final a = page == 0 ? t : 1.0;
    final b = page == 1 ? t : (page > 1 ? 1.0 : 0.0);
    final c = page == 2 ? t : 0.0;
    final night = _ease(c, .3, .9);

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [
          Color.lerp(const Color(0xff12162a), const Color(0xff000000), night)!,
          Color.lerp(const Color(0xff0a0c15), const Color(0xff000000), night)!,
        ]),
    );
    for (final star in _stars) {
      final twinkle = .55 + .45 * math.sin(v * 9 + star.phase);
      canvas.drawCircle(
        Offset(star.x * size.width, star.y * size.height),
        star.r,
        Paint()
          ..color = paper.withValues(alpha: .5 * twinkle * (1 - night * .9)),
      );
    }

    final k = math.min(size.width / box.width, size.height / box.height);
    canvas
      ..save()
      ..translate(
        (size.width - box.width * k) / 2,
        (size.height - box.height * k) / 2,
      )
      ..scale(k);

    final rise = _ease(a, 0, .22, Curves.easeOutCubic);
    final lift = _ease(b, 0, .24);
    final settleIn = _ease(c, 0, .24);
    final rest = _ease(c, .56, .84);
    final centre = Offset(
      180,
      ui.lerpDouble(
        ui.lerpDouble(ui.lerpDouble(262, 156, rise), 96, lift),
        ui.lerpDouble(176, 132, rest),
        settleIn,
      )!,
    );
    final radius = ui.lerpDouble(
      ui.lerpDouble(ui.lerpDouble(84, 104, rise), 62, lift),
      ui.lerpDouble(88, 42, rest),
      settleIn,
    )!;

    _cards(canvas, a, b);
    _strands(canvas, v, b, c);
    _moon(canvas, centre, radius, v, a, c);
    _clock(canvas, c);
    canvas.restore();
  }

  /// Which place the moon shows during the first part, and how far the next
  /// one has come through.
  (int, double) _place(double a) {
    if (a < .5) return (0, _ease(a, .42, .5));
    return (1, _ease(a, .7, .78));
  }

  void _picture(Canvas canvas, int i, Rect to, double alpha) {
    if (alpha <= 0) return;
    final image = pictures[i];
    if (image == null) return;
    // The middle of the painting, in the shape of its place.
    final ratio = to.width / to.height;
    final h = image.height.toDouble();
    final from = Rect.fromCenter(
      center: Offset(image.width / 2, h / 2),
      width: h * ratio,
      height: h,
    );
    canvas.drawImageRect(
      image,
      from,
      to,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, alpha),
    );
  }

  void _moon(Canvas canvas, Offset at, double r, double v, double a, double c) {
    final wane = _ease(c, .16, .8, Curves.linear);
    final lit = 1 - .82 * wane;
    final breath = .5 + .5 * math.sin(v * math.pi * 2.4);
    for (final (grow, alpha) in [(16.0, .05), (34.0, .035), (56.0, .02)]) {
      canvas.drawCircle(
        at,
        r + grow + breath * 5,
        Paint()..color = paper.withValues(alpha: alpha * (.35 + .65 * lit)),
      );
    }
    final rect = Rect.fromCircle(center: at, radius: r);
    canvas
      ..save()
      ..clipPath(Path()..addOval(rect));
    canvas.drawRect(rect, Paint()..color = raised);
    final (place, through) = _place(a);
    _picture(canvas, place, rect, 1);
    _picture(canvas, place + 1, rect, through);
    if (wane > 0) {
      // The night crosses the moon from the left and leaves a crescent.
      canvas.drawCircle(
        at.translate(-2.1 * r * lit, 0),
        r * 1.05,
        Paint()
          ..color = const Color(0xf2000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .05),
      );
    }
    canvas.restore();

    // The sleep timer as a ring that runs out around the moon.
    final ring = _ease(c, .08, .2) * (1 - _ease(c, .78, .88));
    if (ring > 0) {
      final around = Rect.fromCircle(center: at, radius: r + 13);
      final pen = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3
        ..color = line.withValues(alpha: ring);
      canvas.drawArc(around, 0, math.pi * 2, false, pen);
      canvas.drawArc(
        around,
        -math.pi / 2,
        math.pi * 2 * (1 - wane),
        false,
        pen..color = amber.withValues(alpha: ring),
      );
    }
  }

  void _cards(Canvas canvas, double a, double b) {
    final gone = _ease(b, 0, .2, Curves.easeInCubic);
    if (gone >= 1) return;
    final (place, through) = _place(a);
    for (var i = 0; i < 3; i++) {
      final come = _ease(a, .1 + i * .05, .3 + i * .05, Curves.easeOutCubic);
      if (come <= 0) continue;
      final chosen = i == place
          ? 1 - through
          : i == place + 1
          ? through
          : 0.0;
      final rect = Rect.fromCenter(
        center: Offset(
          180 + (i - 1) * 98,
          340 + (1 - come) * 110 + gone * 130 - chosen * 9,
        ),
        width: 82 + chosen * 6,
        height: 109 + chosen * 8,
      );
      final shape = RRect.fromRectAndRadius(rect, const Radius.circular(12));
      canvas
        ..save()
        ..clipRRect(shape);
      canvas.drawRect(rect, Paint()..color = raised);
      _picture(canvas, i, rect, .6 + .4 * chosen);
      canvas.restore();
      if (chosen > 0) {
        canvas.drawRRect(
          shape.inflate(2.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = paper.withValues(alpha: chosen * (1 - gone)),
        );
      }
    }
  }

  void _strands(Canvas canvas, double v, double b, double c) {
    final gone = _ease(c, 0, .2);
    if (b <= 0 || gone >= 1) return;
    final levels = [
      ui.lerpDouble(.34, .84, _ease(b, .4, .58))!,
      ui.lerpDouble(.62, 0, _ease(b, .58, .74))!,
      ui.lerpDouble(.3, .56, _ease(b, .74, .9))!,
    ];
    for (var i = 0; i < 3; i++) {
      final drawn = _ease(b, .14 + i * .05, .36 + i * .05);
      if (drawn <= 0) continue;
      final y = 226.0 + i * 66;
      final level = levels[i] * (1 - gone);
      final alpha = drawn * (1 - gone);
      const left = 74.0, width = 238.0;
      final end = left + width * level;
      final glyph = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(layerIcons[i].codePoint),
          style: TextStyle(
            fontFamily: layerIcons[i].fontFamily,
            package: layerIcons[i].fontPackage,
            fontSize: 24,
            color: layerColors[i].withValues(
              alpha: alpha * (level < .02 ? .45 : 1),
            ),
          ),
        ),
      )..layout();
      glyph.paint(canvas, Offset(34, y - glyph.height / 2));
      glyph.dispose();
      canvas.drawLine(
        Offset(end, y),
        Offset(left + width * drawn, y),
        Paint()
          ..strokeWidth = 1.5
          ..color = line.withValues(alpha: alpha),
      );
      final path = Path()..moveTo(left, y);
      final to = math.min(end, left + width * drawn);
      for (var x = left; x <= to; x += 2) {
        path.lineTo(
          x,
          // Still at both ends, where it meets its knob.
          y +
              (2 + 11 * level) *
                  math.min(1, math.min(x - left, end - x) / 24) *
                  math.sin(x / 13 - v * 11 + i * 2),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..color = layerColors[i].withValues(alpha: alpha),
      );
      canvas.drawCircle(
        Offset(end, y),
        8,
        Paint()..color = layerColors[i].withValues(alpha: alpha),
      );
    }
  }

  void _clock(Canvas canvas, double c) {
    final shown = _ease(c, .6, .86);
    if (shown <= 0) return;
    // Half past midnight, as this language writes it; the clock itself
    // follows the phone.
    const time = TimeOfDay(hour: 0, minute: 30);
    final text = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text:
            '${words.formatHour(time, alwaysUse24HourFormat: true)}:${words.formatMinute(time)}',
        style: display(104).copyWith(
          height: 1.1,
          color: amber.withValues(alpha: .6 * shown),
          fontFeatures: figures,
        ),
      ),
    )..layout();
    text.paint(canvas, Offset(180 - text.width / 2, 208 + (1 - shown) * 14));
    text.dispose();
  }

  @override
  bool shouldRepaint(_StoryPainter old) =>
      old.pictures != pictures || old.words != words;
}
