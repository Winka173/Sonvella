import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../design.dart';
import '../session.dart';
import 'common.dart';
import 'sky.dart';
import 'strands.dart';

/// The three mixer designs the owner is comparing. Internal only: set with
/// `--dart-define=SONVELLA_MIXER=scene|dials|lines`, or by tests and review
/// builds through [mixerVariant]. Not a user setting.
enum MixerVariant { scene, dials, lines }

final mixerVariant = ValueNotifier<MixerVariant>(
  MixerVariant.values.firstWhere(
    (v) => v.name == const String.fromEnvironment('SONVELLA_MIXER'),
    orElse: () => MixerVariant.lines,
  ),
);

const _names = ['strandRain', 'strandAir', 'strandScore'];
const _step = .05;

/// Levels as screen readers and keyboards adjust them.
String _percent(double v) => '${(v * 100).round()}%';

/// Claims the pointer on contact, so a drag on the sky or a knob is never
/// taken by the page's scroll.
class _EagerPan extends PanGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _EagerVertical extends VerticalDragGestureRecognizer {
  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

/// The layer controls for the current variant (the scene's own gesture is
/// [SceneDrag], wrapped around the sky by the stage).
class MixerControls extends StatelessWidget {
  const MixerControls(this.session, {super.key});
  final ListeningSession session;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<MixerVariant>(
    valueListenable: mixerVariant,
    builder: (context, variant, _) => switch (variant) {
      MixerVariant.scene => SceneReadouts(session),
      MixerVariant.dials => DialMixer(session),
      MixerVariant.lines => StrandMixer(session),
    },
  );
}

// ---------------------------------------------------------------- A. Scene

const hintKey = 'sonvella.hint.skyDrag.v1';

/// Variant A: drag on the sky. Down makes the rain heavier, sideways makes
/// the wind stronger, and a drag that starts on the moon raises the piano.
/// A readout names the layer while the finger moves; a first-time hint
/// explains the three moves.
class SceneDrag extends StatefulWidget {
  const SceneDrag(
    this.session, {
    super.key,
    required this.moonDiameter,
    required this.moonY,
    required this.child,
  });
  final ListeningSession session;
  final double moonDiameter, moonY;
  final Widget child;

  @override
  State<SceneDrag> createState() => _SceneDragState();
}

class _SceneDragState extends State<SceneDrag> {
  final _readout = ValueNotifier<(int, double)?>(null);
  final _hint = ValueNotifier(false);
  Timer? _fade;
  Size _size = Size.zero;
  Offset _travel = Offset.zero;
  bool _onMoon = false;
  int? _layer;

  @override
  void initState() {
    super.initState();
    unawaited(_loadHint());
  }

  Future<void> _loadHint() async {
    try {
      final seen = await SharedPreferencesAsync().getBool(hintKey);
      if (mounted && seen != true) _hint.value = true;
    } catch (_) {
      // No preference store: the hint simply does not show.
    }
  }

  void _dismissHint() {
    if (!_hint.value) return;
    _hint.value = false;
    unawaited(
      SharedPreferencesAsync().setBool(hintKey, true).catchError((_) {}),
    );
  }

  @override
  void dispose() {
    _fade?.cancel();
    _readout.dispose();
    _hint.dispose();
    super.dispose();
  }

  void _start(DragStartDetails d) {
    _fade?.cancel();
    _travel = Offset.zero;
    _layer = null;
    final moon = moonRectIn(_size, widget.moonDiameter, widget.moonY);
    _onMoon = (d.localPosition - moon.center).distance <= moon.width / 2;
  }

  void _update(DragUpdateDetails d) {
    _travel += d.delta;
    if (_layer == null) {
      if (_travel.distance < 6) return;
      _layer = _onMoon ? 2 : (_travel.dy.abs() >= _travel.dx.abs() ? 0 : 1);
      _dismissHint();
    }
    final i = _layer!;
    final span = i == 1 ? _size.width * .8 : _size.height * .8;
    final delta = switch (i) {
      0 => d.delta.dy, // pull the rain down
      1 => d.delta.dx, // push the wind across
      _ => -d.delta.dy, // raise the moon's piano
    };
    final session = widget.session;
    if (session.muted.contains(i)) session.toggleMute(i);
    final next = (session.gains[i] + delta / math.max(span, 1)).clamp(0.0, 1.0);
    session.changeGain(i, next);
    _readout.value = (i, next);
  }

  void _end([DragEndDetails? _]) {
    _fade?.cancel();
    _fade = Timer(const Duration(milliseconds: 900), () {
      if (mounted) _readout.value = null;
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      _size = box.biggest;
      return Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            label: tr(context, 'skyLabel'),
            child: RawGestureDetector(
              behavior: HitTestBehavior.opaque,
              gestures: {
                _EagerPan: GestureRecognizerFactoryWithHandlers<_EagerPan>(
                  _EagerPan.new,
                  (r) => r
                    ..onStart = _start
                    ..onUpdate = _update
                    ..onEnd = _end
                    ..onCancel = _end,
                ),
              },
              child: widget.child,
            ),
          ),
          Positioned(
            top: 12,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: ValueListenableBuilder<(int, double)?>(
                valueListenable: _readout,
                builder: (context, r, _) => AnimatedOpacity(
                  opacity: r == null ? 0 : 1,
                  duration: timed(context, quick),
                  child: r == null
                      ? const SizedBox(height: 36)
                      : Center(
                          child: _ReadoutChip(layer: r.$1, value: r.$2),
                        ),
                ),
              ),
            ),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: _hint,
            builder: (context, show, _) => show
                ? Positioned.fill(
                    child: _SkyHint(
                      moon: moonRectIn(
                        _size,
                        widget.moonDiameter,
                        widget.moonY,
                      ),
                      onDone: _dismissHint,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      );
    },
  );
}

class _ReadoutChip extends StatelessWidget {
  const _ReadoutChip({required this.layer, required this.value});
  final int layer;
  final double value;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: background.withValues(alpha: .82),
      shape: const StadiumBorder(),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(layerIcons[layer], size: 16, color: layerColors[layer]),
          const SizedBox(width: 8),
          Text(
            '${tr(context, _names[layer])}  ${_percent(value)}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              fontFeatures: figures,
            ),
          ),
        ],
      ),
    ),
  );
}

/// First-time hint, written on the sky where each move happens: rain at the
/// top left, wind along the bottom, piano on the moon. A small light rehearses
/// the rain move. The moon stays visible; "Got it" or any drag dismisses it.
class _SkyHint extends StatefulWidget {
  const _SkyHint({required this.moon, required this.onDone});
  final Rect moon;
  final VoidCallback onDone;
  @override
  State<_SkyHint> createState() => _SkyHintState();
}

class _SkyHintState extends State<_SkyHint>
    with SingleTickerProviderStateMixin {
  late final _rehearse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOf(context)) {
      _rehearse.repeat();
    } else {
      _rehearse.stop();
    }
  }

  @override
  void dispose() {
    _rehearse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final moon = widget.moon;
    Widget label(int layer, IconData arrow, String key) => Semantics(
      container: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: background.withValues(alpha: .86),
          shape: const StadiumBorder(),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(arrow, size: 17, color: layerColors[layer]),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  tr(context, key),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return Semantics(
          liveRegion: true,
          label: tr(context, 'skyHintTitle'),
          child: Stack(
            children: [
              // A ghost fingertip rehearsing the rain move on the left.
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _Rehearsal(_rehearse, top: 52, x: 30),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: IgnorePointer(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: w * .62),
                    child: label(0, Icons.south_rounded, 'skyHintRain'),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: moon.center.dy - 18,
                child: IgnorePointer(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: math.max(moon.width * .92, 160),
                      ),
                      child: label(2, Icons.north_rounded, 'skyHintPiano'),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                bottom: 10,
                child: IgnorePointer(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: w * .7),
                    child: label(1, Icons.east_rounded, 'skyHintWind'),
                  ),
                ),
              ),
              Positioned(
                right: 4,
                top: 4,
                child: TextButton(
                  onPressed: widget.onDone,
                  style: TextButton.styleFrom(
                    backgroundColor: paper,
                    foregroundColor: background,
                  ),
                  child: Text(tr(context, 'gotIt')),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Rehearsal extends CustomPainter {
  _Rehearsal(this.t, {required this.top, required this.x}) : super(repaint: t);
  final Animation<double> t;
  final double top, x;
  @override
  void paint(Canvas canvas, Size size) {
    final travel = math.min(110.0, size.height * .45);
    final p = Curves.easeInOut.transform(t.value);
    final fade = math.sin(t.value * math.pi);
    final dot = Offset(x, top + travel * p);
    final trail = Paint()
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = layerColors[0].withValues(alpha: .35 * fade);
    canvas.drawLine(Offset(x, top), dot, trail);
    canvas.drawCircle(
      dot,
      9,
      Paint()..color = paper.withValues(alpha: .5 * fade),
    );
  }

  @override
  bool shouldRepaint(_Rehearsal old) => old.t != t;
}

/// Variant A's visible part: three levels as words, each one a slider for
/// screen readers and the keyboard, and the plain sliders on request.
class SceneReadouts extends StatefulWidget {
  const SceneReadouts(this.session, {super.key});
  final ListeningSession session;
  @override
  State<SceneReadouts> createState() => _SceneReadoutsState();
}

class _SceneReadoutsState extends State<SceneReadouts> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SessionSelect(
          session: session,
          select: (s) => (
            g0: s.gains[0],
            g1: s.gains[1],
            g2: s.gains[2],
            m0: s.muted.contains(0),
            m1: s.muted.contains(1),
            m2: s.muted.contains(2),
            solo: s.solo,
          ),
          builder: (context, v) {
            final gains = [v.g0, v.g1, v.g2];
            final muted = [v.m0, v.m1, v.m2];
            return Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Expanded(
                    child: _Readout(
                      layer: i,
                      value: gains[i],
                      silent: muted[i] || (v.solo != null && v.solo != i),
                      onChanged: (x) => session.changeGain(i, x),
                      onTap: () => setState(() => _open = true),
                    ),
                  ),
              ],
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
          child: Text(
            tr(context, 'skyCaption'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: faint, height: 1.4),
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => setState(() => _open = !_open),
            icon: AnimatedRotation(
              turns: _open ? .5 : 0,
              duration: timed(context, settle),
              child: const Icon(Icons.expand_more_rounded, size: 20),
            ),
            label: Text(tr(context, _open ? 'hideFineTune' : 'fineTune')),
          ),
        ),
        AnimatedSize(
          duration: timed(context, settle),
          curve: ease,
          alignment: Alignment.topCenter,
          child: _open
              ? StrandMixer(session)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

class _Readout extends StatelessWidget {
  const _Readout({
    required this.layer,
    required this.value,
    required this.silent,
    required this.onChanged,
    required this.onTap,
  });
  final int layer;
  final double value;
  final bool silent;
  final ValueChanged<double> onChanged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = tr(context, _names[layer]);
    return _Adjustable(
      label: name,
      value: value,
      onChanged: onChanged,
      builder: (context, focused) => InkWell(
        onTap: onTap,
        canRequestFocus: false,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: focused ? paper : Colors.transparent,
              width: 2,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    layerIcons[layer],
                    size: 16,
                    color: silent ? faint : layerColors[layer],
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, color: soft),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                _percent(value),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  fontFeatures: figures,
                  color: silent ? faint : paper,
                  decoration: silent ? TextDecoration.lineThrough : null,
                  decorationColor: faint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A focusable slider without a track: screen readers adjust it by 5 %,
/// arrow keys move it, Home and End go to the ends. [builder] learns when the
/// keyboard focus is on it, to draw the focus ring.
class _Adjustable extends StatefulWidget {
  const _Adjustable({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.builder,
  });
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final Widget Function(BuildContext context, bool focused) builder;

  @override
  State<_Adjustable> createState() => _AdjustableState();
}

class _AdjustableState extends State<_Adjustable> {
  bool _focused = false;

  void _set(double v) => widget.onChanged(v.clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    return FocusableActionDetector(
      onShowFocusHighlight: (f) => setState(() => _focused = f),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.arrowUp): _Nudge(_step),
        SingleActivator(LogicalKeyboardKey.arrowRight): _Nudge(_step),
        SingleActivator(LogicalKeyboardKey.arrowDown): _Nudge(-_step),
        SingleActivator(LogicalKeyboardKey.arrowLeft): _Nudge(-_step),
        SingleActivator(LogicalKeyboardKey.home): _Nudge(-1),
        SingleActivator(LogicalKeyboardKey.end): _Nudge(1),
      },
      actions: {
        _Nudge: CallbackAction<_Nudge>(onInvoke: (n) => _set(value + n.by)),
      },
      child: Semantics(
        slider: true,
        label: widget.label,
        value: _percent(value),
        increasedValue: _percent((value + _step).clamp(0.0, 1.0)),
        decreasedValue: _percent((value - _step).clamp(0.0, 1.0)),
        onIncrease: () => _set(value + _step),
        onDecrease: () => _set(value - _step),
        excludeSemantics: true,
        child: widget.builder(context, _focused),
      ),
    );
  }
}

class _Nudge extends Intent {
  const _Nudge(this.by);
  final double by;
}

// ---------------------------------------------------------------- B. Dials

/// Variant B: one knob per sound, like a mixing desk, with mute and solo
/// under each and the master as a thin line beneath.
class DialMixer extends StatelessWidget {
  const DialMixer(this.session, {super.key});
  final ListeningSession session;

  @override
  Widget build(BuildContext context) => SessionSelect(
    session: session,
    select: (s) => (
      g0: s.gains[0],
      g1: s.gains[1],
      g2: s.gains[2],
      m0: s.muted.contains(0),
      m1: s.muted.contains(1),
      m2: s.muted.contains(2),
      solo: s.solo,
      master: s.master,
    ),
    builder: (context, v) {
      final gains = [v.g0, v.g1, v.g2];
      final muted = [v.m0, v.m1, v.m2];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final knob = ((box.maxWidth - 16) / 3).clamp(84.0, 124.0);
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 3; i++)
                    SizedBox(
                      width: (box.maxWidth - 16) / 3,
                      child: _Channel(
                        layer: i,
                        size: knob,
                        value: gains[i],
                        muted: muted[i],
                        soloed: v.solo == i,
                        silent: muted[i] || (v.solo != null && v.solo != i),
                        session: session,
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(
                  tr(context, 'master'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                _percent(v.master),
                style: const TextStyle(fontSize: 14, fontFeatures: figures),
              ),
            ],
          ),
          Strand(
            label: tr(context, 'master'),
            value: v.master,
            color: paper,
            drift: kAlwaysDismissedAnimation,
            thin: true,
            onChanged: session.changeMaster,
          ),
        ],
      );
    },
  );
}

class _Channel extends StatelessWidget {
  const _Channel({
    required this.layer,
    required this.size,
    required this.value,
    required this.muted,
    required this.soloed,
    required this.silent,
    required this.session,
  });
  final int layer;
  final double size, value;
  final bool muted, soloed, silent;
  final ListeningSession session;

  @override
  Widget build(BuildContext context) {
    final name = tr(context, _names[layer]);
    return Column(
      children: [
        Dial(
          label: name,
          value: value,
          size: size,
          color: layerColors[layer],
          silent: silent,
          onChanged: (x) => session.changeGain(layer, x),
        ),
        const SizedBox(height: 6),
        // The knob already carries the name for screen readers.
        ExcludeSemantics(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: silent ? soft : paper,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _IconToggle(
              icon: Icons.volume_off_rounded,
              label: '${tr(context, 'mute')} · $name',
              selected: muted,
              onTap: () => session.toggleMute(layer),
            ),
            const SizedBox(width: 4),
            _IconToggle(
              icon: Icons.headphones_rounded,
              label: '${tr(context, 'solo')} · $name',
              selected: soloed,
              onTap: () => session.toggleSolo(layer),
            ),
          ],
        ),
      ],
    );
  }
}

class _IconToggle extends StatelessWidget {
  const _IconToggle({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    child: Semantics(
      button: true,
      toggled: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? paper : raised,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: 40,
            child: Icon(icon, size: 18, color: selected ? background : soft),
          ),
        ),
      ),
    ),
  );
}

/// One knob: a 270° arc lit in the layer's hue up to its level, a dark face
/// with a pointer and the level in figures. Drag up or down to turn it.
class Dial extends StatefulWidget {
  const Dial({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.onChanged,
    this.size = 112,
    this.silent = false,
  });
  final String label;
  final double value, size;
  final Color color;
  final bool silent;
  final ValueChanged<double> onChanged;

  @override
  State<Dial> createState() => _DialState();
}

class _DialState extends State<Dial> with SingleTickerProviderStateMixin {
  late final _level = AnimationController(vsync: this, value: widget.value);
  bool _dragging = false;
  double _start = 0, _travel = 0;

  @override
  void didUpdateWidget(Dial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == _level.value) return;
    if (_dragging || !motionOf(context)) {
      _level.value = widget.value;
    } else {
      _level.animateTo(
        widget.value,
        duration: const Duration(milliseconds: 650),
        curve: ease,
      );
    }
  }

  @override
  void dispose() {
    _level.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Adjustable(
    label: widget.label,
    value: widget.value,
    onChanged: widget.onChanged,
    builder: (context, focused) => RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        _EagerVertical: GestureRecognizerFactoryWithHandlers<_EagerVertical>(
          _EagerVertical.new,
          (r) => r
            ..onStart = (_) {
              _dragging = true;
              _start = widget.value;
              _travel = 0;
            }
            ..onUpdate = (d) {
              _travel -= d.delta.dy;
              // A full turn over about two knob heights.
              widget.onChanged(
                (_start + _travel / (widget.size * 1.9)).clamp(0.0, 1.0),
              );
            }
            ..onEnd = ((_) => _dragging = false)
            ..onCancel = (() => _dragging = false),
        ),
      },
      child: SizedBox.square(
        dimension: widget.size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: _DialPainter(
                  level: _level,
                  color: widget.color,
                  silent: widget.silent,
                  focused: focused,
                ),
              ),
            ),
            Center(
              child: Text(
                _percent(widget.value),
                style: TextStyle(
                  fontSize: widget.size >= 100 ? 15 : 13,
                  fontWeight: FontWeight.w500,
                  fontFeatures: figures,
                  color: widget.silent ? faint : paper,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.level,
    required this.color,
    required this.silent,
    required this.focused,
  }) : super(repaint: level);
  final Animation<double> level;
  final Color color;
  final bool silent, focused;

  static const _from = math.pi * .75, _sweep = math.pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 - 5;
    final v = level.value.clamp(0.0, 1.0);
    final arc = Rect.fromCircle(center: c, radius: r);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;
    canvas.drawArc(arc, _from, _sweep, false, pen..color = line);
    if (v > 0) {
      canvas.drawArc(
        arc,
        _from,
        _sweep * v,
        false,
        pen..color = silent ? color.withValues(alpha: .35) : color,
      );
    }
    // Twelve ticks like a desk's scale, the lit ones in the hue.
    final tick = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 10; i++) {
      final a = _from + _sweep * i / 10;
      final dir = Offset(math.cos(a), math.sin(a));
      tick.color = i / 10 <= v + .001 && !silent
          ? color.withValues(alpha: .7)
          : line;
      canvas.drawLine(c + dir * (r - 9), c + dir * (r - 6), tick);
    }
    final face = r * .66;
    canvas.drawCircle(c, face, Paint()..color = raised);
    if (focused) {
      canvas.drawCircle(
        c,
        face + 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = paper,
      );
    }
    final a = _from + _sweep * v;
    final dir = Offset(math.cos(a), math.sin(a));
    canvas.drawLine(
      c + dir * face * .64,
      c + dir * face * .9,
      Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..color = silent ? soft : paper,
    );
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.level != level ||
      old.color != color ||
      old.silent != silent ||
      old.focused != focused;
}
