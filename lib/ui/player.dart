import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../controls.dart';
import '../design.dart';
import '../scene/art.dart';
import '../scene/places.dart';
import '../scene/stage_scene.dart';
import '../session.dart';
import 'common.dart';
import 'motion.dart';
import 'stage.dart';
import 'sure_slider.dart';

/// Critically damped: the panel settles without bouncing past its rest.
final _spring = SpringDescription.withDampingRatio(
  mass: 1,
  stiffness: 340,
  ratio: 1,
);

/// The persistent player. Collapsed it is a bar; expanded it is the stage.
/// One controller (0 = bar, 1 = stage) drives both, so a drag, a tap, the
/// back button and a URL all move the same object. The artwork flies between
/// the bar's cover and the stage ("the window opens").
class PlayerPanel extends StatefulWidget {
  const PlayerPanel(
    this.session, {
    super.key,
    required this.progress,
    required this.onSettled,
    required this.barHeight,
    required this.bottomReserve,
    required this.barInset,
    required this.wide,
    required this.desktop,
  });
  final ListeningSession session;
  final AnimationController progress;
  final ValueChanged<bool> onSettled;
  final double barHeight, bottomReserve, barInset;
  final bool wide, desktop;

  @override
  State<PlayerPanel> createState() => PlayerPanelState();
}

class PlayerPanelState extends State<PlayerPanel> {
  final _artKey = GlobalKey();
  final _contentKey = GlobalKey();
  final _barCoverKey = GlobalKey();
  final _hostKey = GlobalKey();
  final _immersive = ValueNotifier(false);
  final _scroll = ScrollController();
  // Derived flags change a few times per transition, never per frame.
  final _atRest = ValueNotifier<double?>(0);
  final _stageActive = ValueNotifier(false);
  late final _showArt = _atRest.map((rest) => rest == 1);
  late final _showBarCover = _atRest.map((rest) => rest == 0);
  Rect? _from;
  double _travel = 1;

  AnimationController get _t => widget.progress;
  bool get expanded => _t.value > .5;
  bool get immersive => _immersive.value;

  @override
  void initState() {
    super.initState();
    _t.addListener(_derive);
    _derive();
  }

  @override
  void didUpdateWidget(PlayerPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      oldWidget.progress.removeListener(_derive);
      widget.progress.addListener(_derive);
    }
  }

  @override
  void dispose() {
    _t.removeListener(_derive);
    _immersive.dispose();
    _scroll.dispose();
    (_showArt as ChangeNotifier).dispose();
    (_showBarCover as ChangeNotifier).dispose();
    _atRest.dispose();
    _stageActive.dispose();
    super.dispose();
  }

  void _derive() {
    final v = _t.value;
    _atRest.value = v == 0 ? 0 : (v == 1 ? 1 : null);
    _stageActive.value = v > .5;
    if (v == 0) {
      _immersive.value = false;
      // Next time it opens on the title and the transport, not where the
      // mixer was left (MINH33-sonvella-04).
      for (final position in _scroll.positions) {
        if (position.hasPixels && position.pixels != 0) position.jumpTo(0);
      }
    }
  }

  /// Opens the stage, optionally flying the artwork from [from] (a cover on
  /// screen, in global coordinates).
  void open({Rect? from}) {
    from ??= StageOrigin.take();
    final host = _hostKey.currentContext?.findRenderObject() as RenderBox?;
    _from = from == null || host == null
        ? null
        : Rect.fromPoints(
            host.globalToLocal(from.topLeft),
            host.globalToLocal(from.bottomRight),
          );
    _settle(1);
  }

  void close() {
    _from = null;
    _immersive.value = false;
    _settle(0);
  }

  void toggleImmersive() => _immersive.value = !_immersive.value;

  void _dragBy(double dy) {
    if (_t.isAnimating) _t.stop();
    _from = null;
    _t.value = (_t.value - dy / _travel).clamp(0.0, 1.0);
  }

  void _dragEnd(double velocity) {
    final v = -velocity / _travel;
    final target = v > .6
        ? 1.0
        : v < -.6
        ? 0.0
        : (_t.value > .5 ? 1.0 : 0.0);
    // The sheet clicks into place, opened or closed.
    touch();
    _settle(target, velocity: v);
  }

  void _settle(double target, {double velocity = 0}) {
    if (!motionOf(context)) {
      _t.value = target;
      widget.onSettled(target == 1);
      return;
    }
    if (_t.value == target && !_t.isAnimating) {
      widget.onSettled(target == 1);
      return;
    }
    _t
        .animateWith(SpringSimulation(_spring, _t.value, target, velocity))
        .whenCompleteOrCancel(() {
          if (!mounted) return;
          if ((_t.value - target).abs() < .02) {
            _t.value = target;
            if (target == 1) _from = null;
            widget.onSettled(target == 1);
          }
        });
  }

  Rect _artRect() {
    final art = _artKey.currentContext?.findRenderObject() as RenderBox?;
    final content =
        _contentKey.currentContext?.findRenderObject() as RenderBox?;
    if (art == null || content == null || !art.attached) return Rect.zero;
    return art.localToGlobal(Offset.zero, ancestor: content) & art.size;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    key: _hostKey,
    builder: (context, box) {
      final h = box.maxHeight, w = box.maxWidth;
      final top0 = h - widget.bottomReserve - widget.barHeight;
      _travel = top0 <= 0 ? 1 : top0;
      final host = StageHost(
        collapse: close,
        dragBy: _dragBy,
        dragEnd: _dragEnd,
        immersive: _immersive,
        toggleImmersive: toggleImmersive,
        scroll: _scroll,
      );
      final stage = ValueListenableBuilder<bool>(
        valueListenable: _stageActive,
        builder: (context, active, child) => IgnorePointer(
          ignoring: !active,
          child: ExcludeFocus(
            excluding: !active,
            child: ExcludeSemantics(excluding: !active, child: child),
          ),
        ),
        child: ValueListenableBuilder<double?>(
          valueListenable: _atRest,
          // Atmosphere and strands tick only once the stage is at rest.
          builder: (context, rest, child) =>
              TickerMode(enabled: rest == 1, child: child!),
          child: SizedBox(
            key: _contentKey,
            width: w,
            height: h,
            child: Stage(
              widget.session,
              host: host,
              artKey: _artKey,
              showArt: _showArt,
              wide: widget.wide,
            ),
          ),
        ),
      );
      final bar = ValueListenableBuilder<bool>(
        valueListenable: _stageActive,
        builder: (context, active, child) => IgnorePointer(
          ignoring: active,
          child: ExcludeFocus(
            excluding: active,
            child: ExcludeSemantics(excluding: active, child: child),
          ),
        ),
        child: _Bar(
          widget.session,
          coverKey: _barCoverKey,
          showCover: _showBarCover,
          height: widget.barHeight,
          desktop: widget.desktop,
          onOpen: () => open(),
          onDragBy: _dragBy,
          onDragEnd: _dragEnd,
        ),
      );
      return AnimatedBuilder(
        animation: _t,
        builder: (context, _) {
          final t = _t.value;
          final top = lerpDouble(top0, 0, t)!;
          final inset = lerpDouble(widget.barInset, 0, t)!;
          final radius = lerpDouble(widget.barInset > 0 ? 16 : 0, 0, t)!;
          final barOpacity = (1 - t / .35).clamp(0.0, 1.0);
          final stageOpacity = ((t - .45) / .55).clamp(0.0, 1.0);
          final flying = t > 0 && t < 1;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: inset,
                right: inset,
                top: top,
                height: h - top + (t < 1 ? widget.bottomReserve : 0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color.lerp(surface, background, t),
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(radius),
                      bottom: Radius.circular(radius),
                    ),
                  ),
                ),
              ),
              // Under the stage: its title settles onto the arriving picture.
              if (flying) _flight(t, inset, top0),
              Positioned(
                // Kept by key: the flight comes and goes before it.
                key: const ValueKey('stage'),
                left: 0,
                top: 0,
                width: w,
                height: h,
                child: Transform.translate(
                  offset: Offset(0, top),
                  child: Opacity(opacity: stageOpacity, child: stage),
                ),
              ),
              Positioned(
                key: const ValueKey('bar'),
                left: inset,
                right: inset,
                top: top,
                height: widget.barHeight,
                child: Opacity(opacity: barOpacity, child: bar),
              ),
            ],
          );
        },
      );
    },
  );

  /// The window opens: the cover leaves the bar (or the tapped picture) and
  /// grows until it is the stage's painting, edge to edge.
  Widget _flight(double t, double inset, double top0) {
    final pad = (widget.barHeight - _Bar.cover) / 2;
    final barCover = Rect.fromLTWH(
      inset + 12,
      top0 + pad,
      _Bar.cover,
      _Bar.cover,
    );
    final from = _from ?? barCover;
    final to = _artRect();
    if (to.isEmpty) return const SizedBox.shrink();
    final e = Curves.easeInOutCubic.transform(t);
    final rect = Rect.lerp(from, to, e)!;
    final art = sceneArt(playingVisual(widget.session), widget.session);
    final staging = stagingOf(art, tall: to.height >= to.width * 1.05);
    final corner = widget.wide ? 20.0 : 0.0;
    return Positioned.fromRect(
      rect: rect,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(
              lerpDouble(
                _from == null ? _Bar.cover / 2 : 16,
                corner,
                Curves.easeIn.transform(e),
              )!,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  staging.path,
                  fit: BoxFit.cover,
                  alignment: Alignment(staging.crop, 0),
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.low,
                ),
                Opacity(opacity: e, child: const StageShade()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

extension<T> on ValueListenable<T> {
  ValueListenable<R> map<R>(R Function(T value) f) => _Mapped(this, f);
}

class _Mapped<T, R> extends ChangeNotifier implements ValueListenable<R> {
  _Mapped(this.source, this.f) : _value = f(source.value) {
    source.addListener(_update);
  }
  final ValueListenable<T> source;
  final R Function(T value) f;
  R _value;
  void _update() {
    final next = f(source.value);
    if (next != _value) {
      _value = next;
      notifyListeners();
    }
  }

  @override
  R get value => _value;

  @override
  void dispose() {
    source.removeListener(_update);
    super.dispose();
  }
}

/// The collapsed player. Tap or drag up to open the stage.
class _Bar extends StatelessWidget {
  const _Bar(
    this.session, {
    required this.coverKey,
    required this.showCover,
    required this.height,
    required this.desktop,
    required this.onOpen,
    required this.onDragBy,
    required this.onDragEnd,
  });
  static const cover = 44.0;
  final ListeningSession session;
  final GlobalKey coverKey;
  final ValueListenable<bool> showCover;
  final double height;
  final bool desktop;
  final VoidCallback onOpen;
  final ValueChanged<double> onDragBy;
  final ValueChanged<double> onDragEnd;

  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => (
      visual: playingVisual(s),
      rain: s.rain,
      download: s.downloadedTrack?.id,
      art: sceneArt(playingVisual(s), s),
      issue: s.issue,
      failed: s.playbackFailed,
      waiting: s.waitingToResume,
      timerFinished: s.sleepFinished,
      mix: s.playingMix?.name,
      scene: s.playingScene?.id,
    ),
    builder: (context, v) {
      // The bar says what plays; the sleep countdown has one place, the
      // timer button in the page header (and in this bar on a desktop).
      final subtitle = v.failed
          ? tr(context, 'playError')
          : v.issue != null
          ? tr(context, v.issue!)
          : v.waiting
          ? tr(context, 'playWaiting')
          : v.timerFinished
          ? tr(context, 'timerFinished')
          : playingDetail(context, session);
      return Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onOpen,
          child: GestureDetector(
            onVerticalDragUpdate: (d) => onDragBy(d.delta.dy),
            onVerticalDragEnd: (d) => onDragEnd(d.primaryVelocity ?? 0),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  ValueListenableBuilder<bool>(
                    valueListenable: showCover,
                    builder: (context, show, child) =>
                        Opacity(opacity: show ? 1 : 0, child: child),
                    child: Cover(v.art, key: coverKey, size: cover),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: tr(context, 'openPlayer'),
                      // The bar has a fixed height: its two lines grow a
                      // little with Dynamic Type, never past it (Mac T11).
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: height < 64 ? 1.35 : 1.65,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              playingTitle(context, session),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.24,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.24,
                                color: v.issue != null ? negative : soft,
                                fontFeatures: figures,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (desktop) ...[
                    _MasterLevel(session),
                    TimerButton(session),
                    IconButton(
                      tooltip: tr(context, 'openPlayer'),
                      onPressed: onOpen,
                      icon: const Icon(Icons.keyboard_arrow_up_rounded),
                    ),
                    const SizedBox(width: 8),
                  ],
                  PlayControl(
                    session,
                    round: true,
                    diameter: desktop ? 48 : 44,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _MasterLevel extends StatelessWidget {
  const _MasterLevel(this.session);
  final ListeningSession session;
  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => s.master,
    builder: (context, master) => SizedBox(
      width: 170,
      child: Row(
        children: [
          const Icon(Icons.volume_up_outlined, size: 18, color: soft),
          Expanded(
            child: Semantics(
              label: tr(context, 'master'),
              child: SureSlider(
                value: master,
                onChanged: session.changeMaster,
                semanticFormatterCallback: (v) => '${(v * 100).round()}%',
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
