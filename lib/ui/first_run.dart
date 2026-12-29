import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../design.dart';

// As in the Handy apps (Handy-Suite, packages/handy_ui/lib/kit/first_run.dart).

/// The first page of an app: its welcome on a first run, then Home.
///
/// Home does not replace the welcome in one frame. When [welcoming] turns
/// off, Home is built and painted under the welcome, which stands still over
/// it until Home has its data and pictures (at most [cap]); then the welcome
/// lifts away in one move. The other way round (the welcome asked for again)
/// it comes back over Home the same way. Under reduced motion one gives way
/// to the other at once.
class FirstRun extends StatefulWidget {
  final bool welcoming;
  final WidgetBuilder welcome, home;
  final Duration cap;
  const FirstRun({
    super.key,
    required this.welcoming,
    required this.welcome,
    required this.home,
    this.cap = const Duration(milliseconds: 600),
  });

  /// How long the welcome takes to lift.
  static const lift = Duration(milliseconds: 480);

  @override
  State<FirstRun> createState() => _FirstRunState();
}

enum _Slot { home, welcome }

class _FirstRunState extends State<FirstRun> with TickerProviderStateMixin {
  /// 0: the welcome covers the page. 1: it is gone.
  late final AnimationController _gone;
  late final Ticker _watch;
  late final CurvedAnimation _seen;
  late final _opacity = Tween(begin: 1.0, end: 0.0).animate(_seen);
  late final _scale = Tween(begin: 1.0, end: 1.04).animate(_seen);

  /// The welcome as it was when it was left; it is not built again.
  Widget? _left;
  int _calm = 0;

  @override
  void initState() {
    super.initState();
    _gone = AnimationController(
      vsync: this,
      duration: FirstRun.lift,
      value: widget.welcoming ? 0 : 1,
    )..addStatusListener(_settled);
    _seen = CurvedAnimation(parent: _gone, curve: Curves.easeInOutCubic);
    _watch = createTicker(_look);
  }

  @override
  void didUpdateWidget(FirstRun old) {
    super.didUpdateWidget(old);
    if (old.welcoming == widget.welcoming) return;
    final still = !motionOf(context);
    if (widget.welcoming) {
      _watch.stop();
      _left = null;
      still ? _gone.value = 0 : _gone.reverse();
      return;
    }
    // Home takes the keyboard's focus as if it had come alone.
    FocusManager.instance.primaryFocus?.unfocus();
    if (still) {
      _gone.value = 1;
      return;
    }
    _left = old.welcome(context);
    _calm = 0;
    if (!_watch.isActive) _watch.start();
  }

  /// Each frame while Home gets ready under the welcome.
  void _look(Duration since) {
    _calm = PaintingBinding.instance.imageCache.pendingImageCount > 0
        ? 0
        : _calm + 1;
    if (_calm < 2 && since < widget.cap) return;
    _watch.stop();
    _gone.forward();
  }

  void _settled(AnimationStatus status) {
    if (status.isCompleted || status.isDismissed) {
      if (status.isCompleted) _left = null;
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _watch.dispose();
    _seen.dispose();
    _gone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leaving = !widget.welcoming;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        // Covered by a standing welcome, Home is not built at all.
        if (leaving || _gone.value > 0)
          KeyedSubtree(
            key: const ValueKey(_Slot.home),
            child: ExcludeFocus(
              excluding: !leaving,
              child: ExcludeSemantics(
                excluding: !leaving,
                child: RepaintBoundary(child: widget.home(context)),
              ),
            ),
          ),
        if (widget.welcoming || _left != null)
          KeyedSubtree(
            key: const ValueKey(_Slot.welcome),
            child: ExcludeFocus(
              excluding: leaving,
              child: ExcludeSemantics(
                excluding: leaving,
                // A second tap on the last button is not one for Home.
                child: AbsorbPointer(
                  absorbing: leaving,
                  child: FadeTransition(
                    opacity: _opacity,
                    child: ScaleTransition(
                      scale: _scale,
                      child: RepaintBoundary(
                        // A message shows on both pages while both are
                        // here; only Home's may fly to another page.
                        child: HeroMode(
                          enabled: false,
                          child: _left ?? widget.welcome(context),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
