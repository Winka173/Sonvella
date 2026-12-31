import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../content/shelf.dart';
import '../design.dart';
import '../rituals/figures.dart';
import '../scene/art.dart';
import '../scene/living.dart';
import '../scene/places.dart';
import '../scene/sleep_moon.dart';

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
  Duration(milliseconds: 5400),
  Duration(milliseconds: 4800),
  Duration(milliseconds: 5800),
  Duration(milliseconds: 5000),
];

/// The words of each part, in their order.
const _words = ['1', '2', 'Breathe', '3'];

/// A film in four parts that plays by itself in the app's own living
/// paintings: the moon opens onto three places, a mix brings the rain and the
/// piano into one of them, a lotus breathes on the pond, and the lamps burn
/// down with the sleep timer into the bedside clock. Nothing in it is a
/// control. Skip and the last button only close it.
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
  static const _pages = 4;
  static const _pause = Duration(milliseconds: 1300);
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
    if (_film.value < _page) {
      // Turned while the page before still played: its end is wound on and
      // goes over into this part without a jump.
      final catchUp = _CatchUp(
        gap: _page - _film.value,
        part: 1,
        whole: welcomeLengths[_page],
      );
      unawaited(
        _film.animateTo(rest, duration: catchUp.duration, curve: catchUp),
      );
      return;
    }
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

  /// Watched in a window on a PC.
  static bool get _pc => defaultTargetPlatform == TargetPlatform.windows;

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
          if (_pc) ...{
            const SingleActivator(LogicalKeyboardKey.pageDown): () =>
                _byHand(_page + 1),
            const SingleActivator(LogicalKeyboardKey.pageUp): () =>
                _byHand(_page - 1),
          },
        },
        child: Scaffold(
          body: GestureDetector(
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
              builder: (context, box) =>
                  _pc && box.maxWidth >= 720 && box.maxHeight >= 460
                  ? _window(context, box, last)
                  : box.maxWidth >= 720 && box.maxWidth > box.maxHeight
                  ? _wide(context, last)
                  : _tall(context, box, last),
            ),
          ),
        ),
      ),
    );
  }

  Widget _skip(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TextButton(
        key: const ValueKey('welcome-skip'),
        onPressed: widget.onDone,
        child: Text(tr(context, 'skip')),
      ),
    ),
  );

  Widget _controls(BuildContext context, bool last) => Padding(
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
  );

  WelcomeStory _story({EdgeInsets clear = EdgeInsets.zero}) =>
      WelcomeStory(position: _film, packs: widget.packs, clear: clear);

  /// A PC window: the place takes its side of it from edge to edge, the words
  /// and the button stand together beside it, and all of it grows with the
  /// window.
  Widget _window(BuildContext context, BoxConstraints box, bool last) {
    const margin = 16.0;
    final grow = math
        .min(box.maxWidth / 1280, box.maxHeight / 720)
        .clamp(1.0, 1.5);
    final share = .54 + .06 * ((box.maxWidth - 720) / 560).clamp(0.0, 1.0);
    final picture = math.min(
      box.maxWidth * share,
      (box.maxHeight - 2 * margin) * 1.45,
    );
    final media = MediaQuery.of(context);
    return Row(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: margin,
            top: margin,
            bottom: margin,
          ),
          child: SizedBox(
            width: picture,
            height: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: _story(),
            ),
          ),
        ),
        Expanded(
          child: MediaQuery(
            data: media.copyWith(
              textScaler: TextScaler.linear(
                media.textScaler.scale(16) / 16 * grow,
              ),
            ),
            child: Builder(
              builder: (context) => Stack(
                children: [
                  Positioned.fill(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: 560 * grow),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 36,
                            vertical: 56 * grow,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // The tallest page's room, so the button keeps
                              // its place.
                              Flexible(
                                child: SingleChildScrollView(
                                  child: Stack(
                                    alignment: AlignmentDirectional.bottomStart,
                                    children: [
                                      for (var i = 0; i < _pages; i++)
                                        ExcludeSemantics(
                                          child: Visibility(
                                            visible: false,
                                            maintainSize: true,
                                            maintainAnimation: true,
                                            maintainState: true,
                                            child: _copy(context, i, true),
                                          ),
                                        ),
                                      _text(context, true),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(height: 24 * grow),
                              _Dots(page: _page, count: _pages),
                              SizedBox(height: 20 * grow),
                              FilledButton(
                                key: const ValueKey('welcome-next'),
                                autofocus: true,
                                style: FilledButton.styleFrom(
                                  minimumSize: Size(240 * grow, 52 * grow),
                                ),
                                onPressed: _next,
                                child: Text(
                                  tr(context, last ? 'widgetOpen' : 'next'),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.directional(
                    textDirection: Directionality.of(context),
                    top: 12,
                    end: 8,
                    child: _skip(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// A picture beside the words.
  Widget _wide(BuildContext context, bool last) => SafeArea(
    child: Column(
      children: [
        _skip(context),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Row(
              children: [
                Expanded(
                  flex: 6,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: _story(),
                  ),
                ),
                const SizedBox(width: 40),
                Expanded(
                  flex: 5,
                  child: Center(
                    child: SingleChildScrollView(child: _text(context, true)),
                  ),
                ),
              ],
            ),
          ),
        ),
        _controls(context, last),
      ],
    ),
  );

  /// The place fills the screen, as it does in the player, and the words
  /// stand at its foot.
  Widget _tall(BuildContext context, BoxConstraints box, bool last) {
    final safe = MediaQuery.paddingOf(context);
    final width = math.min(box.maxWidth, 560.0) - 48;
    final words = _wordsHeight(context, width);
    final foot =
        words +
        44 +
        math.max(54, 26 + MediaQuery.textScalerOf(context).scale(22)) +
        safe.bottom;
    final head = safe.top + 48;
    // Not enough height for both: they scroll above the button.
    if (box.maxHeight - foot - head < 170) {
      return SafeArea(
        child: Column(
          children: [
            _skip(context),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: SizedBox(
                    width: width,
                    child: Column(
                      children: [
                        SizedBox(
                          height: 240,
                          width: double.infinity,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: _story(),
                          ),
                        ),
                        SizedBox(height: words, child: _text(context, false)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            _controls(context, last),
          ],
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        _story(
          clear: EdgeInsets.only(top: head, bottom: foot),
        ),
        SafeArea(
          child: Column(
            children: [
              _skip(context),
              const Spacer(),
              SizedBox(
                width: width,
                height: words,
                child: _text(context, false),
              ),
              _controls(context, last),
            ],
          ),
        ),
      ],
    );
  }

  static const _gapTop = 20.0, _gap = 8.0;

  TextScaler _titleScale(BuildContext context) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _pc ? 2 : 1.4);

  /// The tallest page's words, so the picture keeps one size.
  double _wordsHeight(BuildContext context, double width) {
    var tallest = 0.0;
    for (final i in _words) {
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

  Widget _text(BuildContext context, bool wide) => AnimatedSwitcher(
    duration: timed(context, const Duration(milliseconds: 420)),
    // The old words are gone before the new ones come.
    transitionBuilder: (child, a) => FadeTransition(
      opacity: CurvedAnimation(parent: a, curve: const Interval(.5, 1)),
      child: child,
    ),
    layoutBuilder: (current, previous) => Stack(
      alignment: AlignmentDirectional.topStart,
      children: [...previous, ?current],
    ),
    child: Semantics(
      key: ValueKey(_page),
      container: true,
      liveRegion: true,
      child: _copy(context, _page, wide),
    ),
  );

  /// The words of page [page].
  Widget _copy(BuildContext context, int page, bool wide) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (!wide) const SizedBox(height: _gapTop),
      Semantics(
        header: true,
        child: Text(
          tr(context, 'welcomeTitle${_words[page]}'),
          textScaler: _titleScale(context),
          style: display(wide ? 40 : 28),
        ),
      ),
      const SizedBox(height: _gap),
      Text(
        tr(context, 'welcomeLine${_words[page]}'),
        style: wide && _pc ? _line.copyWith(fontSize: 18) : _line,
      ),
    ],
  );
}

/// How a film goes on from a page that was still playing: over the [gap] left
/// of it at speed, slowing into the pace of the next [part] and playing that
/// in [whole], all in one movement.
class _CatchUp extends Curve {
  final double gap, part;
  final Duration whole;
  const _CatchUp({required this.gap, required this.part, required this.whole});

  double get _pace => part / whole.inMicroseconds;

  /// The time given to the gap: short, and never slower than playing it.
  double get _rush =>
      math.min(260000 + 300000 * math.min(gap, 2), 1.5 * gap / _pace);

  Duration get duration =>
      Duration(microseconds: _rush.round() + whole.inMicroseconds);

  @override
  double transformInternal(double t) {
    final time = t * (_rush + whole.inMicroseconds);
    if (time >= _rush) return (gap + _pace * (time - _rush)) / (gap + part);
    // Starts and ends at the pace of the film, quicker in between.
    final s = time / _rush, lean = _pace * _rush;
    final way =
        gap * s * s * (3 - 2 * s) + lean * (2 * s * s * s - 3 * s * s + s);
    return way / (gap + part);
  }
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

/// The film's stage at [position] (page n plays from n to n + 1). [clear] is
/// what lies over its edges: nothing that tells the story stands there.
class WelcomeStory extends StatefulWidget {
  const WelcomeStory({
    super.key,
    required this.position,
    required this.packs,
    this.clear = EdgeInsets.zero,
  });
  final Animation<double> position;
  final bool packs;
  final EdgeInsets clear;

  /// Only places anyone can open without Premium; the hearth needs the
  /// store's recordings.
  List<String> get pictures => [
    artPath,
    packs
        ? 'assets/art/scene_winter_hearth.webp'
        : 'assets/art/rain_terrace.webp',
    'assets/art/pack_noise_pink.webp',
    'assets/art/scene_piano_window.webp',
    'assets/art/ritual_breathe.webp',
    'assets/art/scene_attic_rain.webp',
  ];

  @override
  State<WelcomeStory> createState() => _WelcomeStoryState();
}

/// One staged painting of the film with its map and its own shader.
class _Scene {
  _Scene(this.staging) : place = Place.of(staging.path);
  final Staging staging;
  final Place place;
  ui.Image? image, map;
  ui.FragmentShader? shader;

  void dispose() {
    image?.dispose();
    map?.dispose();
    shader?.dispose();
  }
}

class _WelcomeStoryState extends State<WelcomeStory>
    with SingleTickerProviderStateMixin {
  /// The weather goes on this long after a part has come to rest.
  static const _linger = 9.0;
  final _streams = <(ImageStream, ImageStreamListener)>[];
  final _scenes = <_Scene>[];
  ui.Image? _moon;
  bool? _tall;

  /// Seconds of weather, and how strong it still is.
  final _air = ValueNotifier<(double, double)>((20, 1));
  late final Ticker _ticker = createTicker(_blow);
  Duration _last = Duration.zero;
  double _rest = 0;

  @override
  void initState() {
    super.initState();
    widget.position.addListener(_wake);
    unawaited(
      Future.wait([
        LivingShader.load(),
        for (final part in lotusParts) Cutouts.load(part),
      ]).then((_) {
        if (mounted) setState(() {});
      }),
    );
    _load('assets/art/moon.webp', (image) {
      _moon?.dispose();
      _moon = image;
    });
  }

  void _wake() {
    if (!motionOf(context)) return;
    _rest = 0;
    if (!_ticker.isActive) {
      _last = Duration.zero;
      unawaited(_ticker.start());
    }
  }

  void _blow(Duration now) {
    final dt = (now - _last).inMicroseconds / 1e6;
    if (dt < LivingScene.frame - .004) return;
    _last = now;
    _rest = widget.position.isAnimating ? 0 : _rest + dt;
    _air.value = (
      (_air.value.$1 + math.min(dt, .1)) % 240,
      ((_linger - _rest) / 1.5).clamp(0.0, 1.0),
    );
    if (_rest >= _linger) _ticker.stop();
  }

  void _load(String path, void Function(ui.Image image) keep) {
    final stream = AssetImage(path).resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener((info, now) {
      if (!mounted) return info.dispose();
      // A picture still in the cache answers at once, in the middle of a build.
      now ? keep(info.image) : setState(() => keep(info.image));
    }, onError: (_, _) {});
    _streams.add((stream, listener));
    stream.addListener(listener);
  }

  void _stage(bool tall) {
    if (_tall == tall) return;
    _tall = tall;
    for (final scene in _scenes) {
      scene.dispose();
    }
    _scenes.clear();
    for (final path in widget.pictures) {
      final scene = _Scene(stagingOf(sceneCover(path), tall: tall));
      _scenes.add(scene);
      void keep(String path, void Function(ui.Image image) put) =>
          _load(path, (image) {
            _scenes.contains(scene) ? put(image) : image.dispose();
          });
      keep(scene.staging.path, (image) => scene.image = image);
      if (scene.staging.map case final map?) {
        keep(map, (image) => scene.map = image);
      }
    }
  }

  @override
  void dispose() {
    widget.position.removeListener(_wake);
    _ticker.dispose();
    _air.dispose();
    for (final (stream, listener) in _streams) {
      stream.removeListener(listener);
    }
    for (final scene in _scenes) {
      scene.dispose();
    }
    _moon?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, box) {
          _stage(box.maxHeight >= box.maxWidth * 1.05);
          for (final scene in _scenes) {
            scene.shader ??= LivingShader.program?.fragmentShader();
          }
          return ClipRect(
            child: CustomPaint(
              size: Size.infinite,
              painter: _StoryPainter(
                widget.position,
                _air,
                [..._scenes],
                _moon,
                [for (final part in lotusParts) Cutouts.of(part)],
                widget.clear,
                MaterialLocalizations.of(context),
                (tr(context, 'welcomeInhale'), tr(context, 'welcomeExhale')),
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _StoryPainter extends CustomPainter {
  _StoryPainter(
    this.position,
    this.air,
    this.scenes,
    this.moon,
    this.lotus,
    this.clear,
    this.words,
    this.breath,
  ) : super(repaint: Listenable.merge([position, air]));
  final Animation<double> position;
  final ValueNotifier<(double, double)> air;
  final List<_Scene> scenes;
  final ui.Image? moon;
  final List<ui.Image?> lotus;
  final EdgeInsets clear;
  final MaterialLocalizations words;
  final (String, String) breath;

  static double _ease(
    double t,
    double from,
    double to, [
    Curve curve = Curves.easeInOutCubic,
  ]) => curve.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  static double _mix(double a, double b, double t) => a + (b - a) * t;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final v = position.value;
    final page = v <= 0 ? 0 : math.min(v.ceil() - 1, 3);
    final t = v - page;
    final room = clear.deflateRect(Offset.zero & size);
    final k = math.min(room.width / 360, room.height / 440);
    canvas.drawRect(Offset.zero & size, Paint()..color = background);
    switch (page) {
      case 0:
        _places(canvas, size, room, k, t);
      case 1:
        _mixed(canvas, size, room, k, t);
      case 2:
        _breathe(canvas, size, room, k, t);
      default:
        _night(canvas, size, room, k, t);
    }
  }

  /// Place [i] over [to], cut to [radius].
  void _place(
    Canvas canvas,
    int i,
    Rect to, {
    double radius = 0,
    double rain = 0,
    double wind = 0,
    double piano = 0,
    double glow = 1,
    double closer = 1,
    double low = 0,
    double? breath,
  }) {
    final scene = scenes[i];
    final image = scene.image;
    canvas.save();
    if (radius > .5) {
      canvas.clipRRect(RRect.fromRectAndRadius(to, Radius.circular(radius)));
    }
    if (image == null) {
      canvas.drawRect(to, Paint()..color = raised);
    } else {
      final (time, strong) = air.value;
      canvas.translate(to.left, to.top);
      paintPlace(
        canvas,
        to.size,
        image: image,
        map: scene.map,
        shader: scene.shader,
        place: scene.place,
        alignment: Alignment(scene.staging.crop, low),
        time: time,
        life: strong,
        rain: rain * strong,
        wind: wind * strong,
        piano: piano * strong,
        glow: glow,
        closer: closer,
        breath: breath,
      );
    }
    canvas.restore();
  }

  /// Opens [draw] in a circle from [from]; [open] 1 is the whole picture.
  void _iris(
    Canvas canvas,
    Size size,
    Offset from,
    double open,
    VoidCallback draw, {
    double start = 0,
  }) {
    if (open <= 0 && start <= 0) return;
    if (open >= 1) return draw();
    final far = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height),
    ].map((corner) => (corner - from).distance).reduce(math.max);
    final r = _mix(start, far, open);
    canvas
      ..save()
      ..clipPath(Path()..addOval(Rect.fromCircle(center: from, radius: r)));
    draw();
    canvas.restore();
    // The light of the opening runs ahead on the picture that goes.
    canvas.drawCircle(
      from,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12)
        ..color = paper.withValues(alpha: .28 * (1 - open)),
    );
  }

  /// Dark enough at the head for Skip and at the foot for the words.
  void _shade(Canvas canvas, Size size, [double foot = 0]) {
    if (clear.bottom <= 0 && foot <= 0) return;
    final h = size.height;
    final words = (h - clear.bottom) / h;
    final from = (words - .2 - .16 * foot).clamp(.2, .9);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          [
            background.withValues(alpha: clear.top > 0 ? .55 : 0),
            background.withValues(alpha: 0),
            background.withValues(alpha: 0),
            background.withValues(alpha: clear.bottom > 0 ? .86 : .55 * foot),
            background.withValues(alpha: clear.bottom > 0 ? 1 : .8 * foot),
          ],
          [0, .16, from, words.clamp(from + .01, .98), 1],
        ),
    );
  }

  // ------------------------------------------------- 1. the moon opens places

  static const _slot = Size(78, 110);

  Rect _card(Rect room, double k, int i) => Rect.fromCenter(
    center: Offset(
      room.center.dx + (i - 1) * 94 * k,
      room.bottom - (_slot.height / 2 + 12) * k,
    ),
    width: _slot.width * k,
    height: _slot.height * k,
  );

  static const _weather = [(.8, .3), (.0, .2), (.12, .8)];

  void _places(Canvas canvas, Size size, Rect room, double k, double t) {
    final at = Offset(room.center.dx, room.top + room.height * .36);
    final r = 74 * k;
    final open = _ease(t, .07, .27);
    final steps = [0.0, _ease(t, .42, .56), _ease(t, .7, .84)];
    if (t < .27) {
      // Moonlight around the disc before it opens.
      canvas.drawCircle(
        at,
        r * 2.3,
        Paint()
          ..shader = ui.Gradient.radial(at, r * 2.3, [
            paper.withValues(alpha: .16),
            paper.withValues(alpha: 0),
          ]),
      );
    }
    if (steps[1] < 1) {
      _iris(canvas, size, at, open, start: r, () {
        _place(
          canvas,
          0,
          Offset.zero & size,
          rain: _weather[0].$1,
          wind: _weather[0].$2,
          closer: _mix(1.3, 1.02, _ease(t, .05, .42, Curves.easeOutCubic)),
        );
      });
      final disc = 1 - _ease(t, .06, .17);
      if (disc > 0) _moon(canvas, at, r * _mix(1.5, 1, disc), alpha: disc);
    }
    final come = [
      for (var i = 0; i < 3; i++)
        _ease(t, .22 + i * .04, .36 + i * .04, Curves.easeOutBack),
    ];
    for (var i = 1; i < 3; i++) {
      if (steps[i] <= 0 || (i == 1 && steps[2] >= 1)) continue;
      _place(
        canvas,
        i,
        Rect.lerp(_card(room, k, i), Offset.zero & size, steps[i])!,
        radius: 14 * k * (1 - steps[i]),
        rain: _weather[i].$1,
        wind: _weather[i].$2,
        // The hearth stands low in its room: its fire comes up over the cards.
        closer:
            _mix(1.24, 1, steps[i]) * (i == 1 && clear.bottom > 0 ? 1.36 : 1),
        low: i == 1 ? .95 : 0,
      );
    }
    _shade(canvas, size);
    final now = steps[2] > .5
        ? 2
        : steps[1] > .5
        ? 1
        : 0;
    // They come up from behind the words.
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(0, 0, size.width, room.bottom + 4 * k));
    for (var i = 0; i < 3; i++) {
      if (come[i] <= 0) continue;
      final lift = i == now ? 6 * k : 0.0;
      final rect = _card(room, k, i).translate(
        0,
        (1 - come[i]) * (size.height - room.bottom + 130 * k) - lift,
      );
      final shape = RRect.fromRectAndRadius(rect, Radius.circular(14 * k));
      canvas.drawRRect(
        shape.shift(Offset(0, 5 * k)),
        Paint()
          ..color = const Color(0x99000000)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 8 * k),
      );
      _thumb(canvas, i, shape);
      canvas.drawRRect(
        shape.inflate(i == now ? 1.5 : 0),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == now ? 2.4 : 1
          ..color = paper.withValues(alpha: i == now ? 1 : .35),
      );
    }
    canvas.restore();
  }

  /// The still painting on a card.
  void _thumb(Canvas canvas, int i, RRect to) {
    final image = scenes[i].image;
    canvas
      ..save()
      ..clipRRect(to)
      ..drawRRect(to, Paint()..color = raised);
    if (image != null) {
      final crop = coverCrop(
        Size(image.width.toDouble(), image.height.toDouble()),
        to.outerRect.size,
        Alignment(scenes[i].staging.crop, 0),
      );
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(
          crop.left * image.width,
          crop.top * image.height,
          crop.width * image.width,
          crop.height * image.height,
        ),
        to.outerRect,
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    canvas.restore();
  }

  void _moon(
    Canvas canvas,
    Offset at,
    double r, {
    double alpha = 1,
    double lit = 1,
  }) {
    final image = moon;
    if (image == null || alpha <= 0 || r <= 0) return;
    final disc = Rect.fromCircle(center: at, radius: r);
    canvas
      ..save()
      ..clipPath(Path()..addOval(disc))
      ..drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        disc,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(0, 0, 0, alpha.clamp(0, 1)),
      );
    if (lit < .999) {
      canvas.drawPath(
        moonShadow(disc.inflate(1), lit),
        Paint()
          ..color = background.withValues(alpha: .9)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .024),
      );
    }
    canvas.restore();
  }

  // ------------------------------------------------------- 2. the mix is heard

  void _mixed(Canvas canvas, Size size, Rect room, double k, double t) {
    final open = _ease(t, 0, .2);
    final rain = _mix(.12, 1, _ease(t, .34, .52));
    final wind = _mix(.7, 0, _ease(t, .54, .68));
    final piano = _mix(.12, .8, _ease(t, .7, .86));
    if (open < 1) {
      _place(
        canvas,
        2,
        Offset.zero & size,
        rain: _weather[2].$1,
        wind: _weather[2].$2,
      );
    }
    _iris(canvas, size, room.center, open, () {
      _place(
        canvas,
        3,
        Offset.zero & size,
        rain: rain,
        wind: wind,
        piano: piano,
        glow: _mix(.35, 1, piano / .8),
        closer: _mix(1.16, 1, _ease(t, 0, .9, Curves.easeOutCubic)),
      );
    });
    final drawn = _ease(t, .14, .34);
    _shade(canvas, size, drawn);
    _strands(canvas, room, k, t, [rain, wind, piano]);
  }

  void _strands(
    Canvas canvas,
    Rect room,
    double k,
    double t,
    List<double> levels,
  ) {
    final left = room.center.dx - 106 * k, width = 246 * k;
    for (var i = 0; i < 3; i++) {
      final drawn = _ease(t, .14 + i * .05, .32 + i * .05);
      if (drawn <= 0) continue;
      final y = room.bottom - (30 + (2 - i) * 54) * k;
      final level = levels[i];
      final end = left + width * math.min(level, .94);
      final glyph = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(layerIcons[i].codePoint),
          style: TextStyle(
            fontFamily: layerIcons[i].fontFamily,
            package: layerIcons[i].fontPackage,
            fontSize: 26 * k,
            color: layerColors[i].withValues(
              alpha: drawn * (level < .02 ? .45 : 1),
            ),
          ),
        ),
      )..layout();
      glyph.paint(canvas, Offset(left - 46 * k, y - glyph.height / 2));
      glyph.dispose();
      canvas.drawLine(
        Offset(end, y),
        Offset(math.max(end, left + width * drawn), y),
        Paint()
          ..strokeWidth = 2 * k
          ..color = paper.withValues(alpha: .28 * drawn),
      );
      final path = Path()..moveTo(left, y);
      final to = math.min(end, left + width * drawn);
      for (var x = left; x <= to; x += 2) {
        path.lineTo(
          x,
          // Still at both ends, where it meets its knob.
          y +
              (2 + 11 * level) *
                  k *
                  math.min(1, math.min(x - left, end - x) / (24 * k)) *
                  math.sin((x - left) / (13 * k) - air.value.$1 * 2.6 + i * 2),
        );
      }
      canvas
        ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3 * k
            ..strokeCap = StrokeCap.round
            ..color = layerColors[i].withValues(alpha: drawn),
        )
        ..drawCircle(
          Offset(end, y),
          9 * k,
          Paint()..color = layerColors[i].withValues(alpha: drawn),
        );
    }
  }

  // ---------------------------------------------------- 3. the lotus breathes

  /// How far the flower is open during part three.
  static double _bloom(double t) {
    if (t < .54) return _ease(t, .16, .5, Curves.easeInOutSine);
    if (t < .82) {
      return 1 - .86 * _ease(t, .56, .8, Curves.easeInOutSine);
    }
    return _mix(.14, 1, _ease(t, .82, 1, Curves.easeInOutSine));
  }

  static double _flowerSide(Rect room) =>
      math.min(room.width * .9, room.height * .78);

  /// On the water, under what the room says.
  Offset _flowerAt(Rect room) => room.center.translate(0, room.height * .1);

  void _breathe(Canvas canvas, Size size, Rect room, double k, double t) {
    final open = _ease(t, 0, .18);
    final o = _bloom(t);
    final at = _flowerAt(room);
    if (open < 1) {
      _place(canvas, 3, Offset.zero & size, rain: 1, piano: .8);
      _shade(canvas, size, 1);
    }
    _iris(canvas, size, at, open, () {
      _place(canvas, 4, Offset.zero & size, rain: .3, breath: o);
      _shade(canvas, size);
      _flower(canvas, room, o, _ease(t, .04, .2, Curves.easeOutBack));
    });
    // What the room says, as in the practice itself.
    final said = t < .55 || t >= .82 ? breath.$1 : breath.$2;
    final turn = [
      _ease(t, .18, .24),
      1 - _ease(t, .5, .54) + _ease(t, .56, .6),
      1 - _ease(t, .78, .815) + _ease(t, .83, .87),
    ].reduce(math.min);
    if (turn > 0) {
      final text = TextPainter(
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        text: TextSpan(
          text: said,
          style: display(26 * k).copyWith(
            color: paper.withValues(alpha: turn),
            shadows: const [Shadow(blurRadius: 10)],
          ),
        ),
      )..layout(maxWidth: room.width);
      text.paint(
        canvas,
        Offset(room.center.dx - text.width / 2, room.top + room.height * .02),
      );
      text.dispose();
    }
  }

  void _flower(Canvas canvas, Rect room, double open, double grown) {
    final side = _flowerSide(room) * grown;
    if (side <= 0) return;
    final at = _flowerAt(room);
    canvas
      ..save()
      ..translate(at.dx - side / 2, at.dy - side / 2);
    paintLotus(canvas, Size.square(side), lotus, open, air.value.$1);
    canvas.restore();
  }

  // ------------------------------------------- 4. the lamps and the moon wane

  void _night(Canvas canvas, Size size, Rect room, double k, double t) {
    final open = _ease(t, 0, .2);
    final wane = _ease(t, .28, .8, Curves.easeInOutSine);
    final dark = _ease(t, .4, .82);
    final rest = _ease(t, .62, .84);
    final flower = _flowerAt(room);
    if (open < 1) {
      _place(canvas, 4, Offset.zero & size, rain: .3, breath: 1);
      _shade(canvas, size);
      _flower(canvas, room, 1 - .5 * open, 1);
    }
    _iris(canvas, size, flower, open, () {
      _place(
        canvas,
        5,
        Offset.zero & size,
        rain: .85 * (1 - wane),
        glow: 1 - wane,
        closer: _mix(1.12, 1, _ease(t, 0, .7, Curves.easeOutCubic)),
      );
    });
    if (dark > 0) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = Colors.black.withValues(alpha: dark),
      );
    }
    _shade(canvas, size);

    // The moon comes out of the heart of the flower and carries the timer.
    final grown = _ease(t, .1, .28, Curves.easeOutBack);
    final r = _mix(62, 40, rest) * k * grown;
    final at = Offset(
      room.center.dx,
      _mix(
        flower.dy,
        _mix(room.top + room.height * .3, room.center.dy - 76 * k, rest),
        _ease(t, .1, .3),
      ),
    );
    if (r <= 0) return;
    final lit = 1 - .84 * wane;
    canvas.drawCircle(
      at,
      r * 2.2,
      Paint()
        ..shader = ui.Gradient.radial(at, r * 2.2, [
          paper.withValues(alpha: .24 * lit),
          paper.withValues(alpha: 0),
        ]),
    );
    _moon(canvas, at, r, lit: lit, alpha: _mix(1, .8, rest));
    final ring = _ease(t, .22, .32) * (1 - _ease(t, .78, .86));
    if (ring > 0) {
      final around = Rect.fromCircle(center: at, radius: r + 13 * k);
      final pen = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3 * k
        ..color = paper.withValues(alpha: .2 * ring);
      canvas
        ..drawArc(around, 0, math.pi * 2, false, pen)
        ..drawArc(
          around,
          -math.pi / 2,
          math.pi * 2 * (1 - wane),
          false,
          pen..color = amber.withValues(alpha: ring),
        );
    }
    _clock(canvas, room, k, _ease(t, .66, .88));
  }

  void _clock(Canvas canvas, Rect room, double k, double shown) {
    if (shown <= 0) return;
    // Half past midnight, as this language writes it; the clock itself
    // follows the phone.
    const time = TimeOfDay(hour: 0, minute: 30);
    final text = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text:
            '${words.formatHour(time, alwaysUse24HourFormat: true)}:${words.formatMinute(time)}',
        style: display(112 * k).copyWith(
          height: 1.1,
          color: amber.withValues(alpha: .66 * shown),
          fontFeatures: figures,
        ),
      ),
    )..layout();
    text.paint(
      canvas,
      Offset(
        room.center.dx - text.width / 2,
        room.center.dy - 16 * k + (1 - shown) * 14 * k,
      ),
    );
    text.dispose();
  }

  @override
  bool shouldRepaint(_StoryPainter old) => true;
}
