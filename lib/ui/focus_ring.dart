import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../design.dart';

import 'package:material_ui/material_ui.dart';

/// Whether the keyboard (Tab, arrows, Enter, Space) was the last thing the
/// user used, rather than a touch. Flutter's own highlight mode is not used:
/// on Android it ignores keys that arrive with the virtual keyboard's device
/// id (adb, some remote and Bluetooth keyboards), so Tab moved the focus and
/// no ring appeared.
class KeyboardUse extends ChangeNotifier {
  KeyboardUse._() {
    HardwareKeyboard.instance.addHandler(_key);
  }
  static final instance = KeyboardUse._();

  bool _active = false;
  bool get active => _active;

  static final _navigation = {
    LogicalKeyboardKey.tab,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
  };

  bool _key(KeyEvent event) {
    if (event is KeyDownEvent && _navigation.contains(event.logicalKey)) {
      _set(true);
    }
    return false;
  }

  /// A touch or a click: the ring goes away.
  void pointer() => _set(false);

  void _set(bool value) {
    if (_active == value) return;
    _active = value;
    notifyListeners();
  }
}

/// The same ring as the Handy apps and Sticky Wall (Mac session M3: Tab moved the focus on
/// the wall with nothing to show where). Colours: the theme's primary
/// inside, its surface around.
///
/// The keyboard's place on the screen: a ring around whatever holds the
/// focus, drawn over the whole app (pages, sheets and dialogs alike), so
/// no control needs a ring of its own and none is left without one.
///
/// Shown only while the keyboard is in use (Tab, arrows), never for a
/// touch or a click. The ring is two lines, the teal inside and the
/// surface colour around it, so it parts from any ground by at least 3:1:
/// on the pale page the teal reads, on the deep band the pale line does.
/// A text field keeps its own thicker border instead.
class FocusRing extends StatefulWidget {
  final Widget child;
  const FocusRing({super.key, required this.child});
  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  final _tick = ValueNotifier(0);

  /// Frames still to repaint after a change, so the ring follows a page
  /// or a sheet sliding in; it ends, so nothing runs while idle.
  int _follow = 0;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_changed);
    KeyboardUse.instance.addListener(_changed);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_changed);
    KeyboardUse.instance.removeListener(_changed);
    _tick.dispose();
    super.dispose();
  }

  /// Tab from a fixed header into a list that was scrolled down stops on the
  /// list's first control without scrolling back to it: the framework only
  /// looks past the far edge. With keys in use the control in focus is
  /// always brought into view.
  FocusNode? _seen;

  void _show() {
    final node = FocusManager.instance.primaryFocus;
    if (node == _seen) return;
    _seen = node;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = node?.context;
      if (!mounted ||
          node != FocusManager.instance.primaryFocus ||
          context == null ||
          !context.mounted ||
          focusRingRect(MediaQuery.sizeOf(this.context)) == null) {
        return;
      }
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
    });
  }

  void _changed() {
    if (!mounted) return;
    _show();
    final start = _follow == 0;
    _follow = 24;
    if (start) _next();
  }

  /// Repaints at the start of each of the next frames (before the frame
  /// is built and painted, so nothing is left dirty after it).
  void _next() {
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      if (!mounted) return;
      _tick.value++;
      if (--_follow > 0) _next();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => KeyboardUse.instance.pointer(),
      child: NotificationListener<ScrollNotification>(
        onNotification: (_) {
          // The focused row moves with its list.
          _tick.value++;
          return false;
        },
        child: CustomPaint(
          foregroundPainter: _RingPainter(
            repaint: _tick,
            host: context,
            line: paper,
            halo: background,
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// The rectangle the ring goes around, in global coordinates, or null
/// when nothing should be ringed.
Rect? focusRingRect(Size screen) {
  if (!KeyboardUse.instance.active) return null;
  final node = FocusManager.instance.primaryFocus;
  final context = node?.context;
  if (node == null || context == null || node is FocusScopeNode) return null;
  // A holder of shortcuts that Tab skips is not a control: no ring.
  if (node.skipTraversal) return null;
  if (!context.mounted) return null;
  // A text field draws its own focused border.
  if (context.widget is EditableText ||
      context.findAncestorWidgetOfExactType<EditableText>() != null) {
    return null;
  }
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.attached || !box.hasSize) return null;
  final rect = node.rect;
  if (rect.isEmpty) return null;
  // A page's own focus (shortcuts) spans the screen: not a control.
  if (rect.width >= screen.width * .9 && rect.height >= screen.height * .6) {
    return null;
  }
  return rect;
}

class _RingPainter extends CustomPainter {
  final BuildContext host;
  final Color line, halo;
  _RingPainter({
    required Listenable repaint,
    required this.host,
    required this.line,
    required this.halo,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final global = focusRingRect(size);
    final self = host.findRenderObject();
    if (global == null || self is! RenderBox || !self.attached) return;
    final rect = (self.globalToLocal(global.topLeft) & global.size)
        .inflate(2)
        .intersect(Offset.zero & size);
    if (rect.isEmpty) return;
    // Round things (icon buttons, chips) get a round ring; the rest, the
    // controls' own corner.
    final r = rect.shortestSide <= 56 ? rect.shortestSide / 2 : 14.0;
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(r));
    canvas.drawRRect(
      shape.inflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0xFF10131C),
    );
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = const Color(0xFFFFF1D6),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.line != line || old.halo != halo || old.host != host;
}

/// A ring drawn on the control itself while the keyboard holds focus on it
/// or inside it: a pale line with a dark outline, so it reads on the cream
/// Play button as well as on the night scene. Used on the player controls
/// that sit on bright or moving grounds.
class KeyRing extends StatefulWidget {
  const KeyRing({
    super.key,
    required this.child,
    this.radius = 24,
    this.circle = false,
  });
  final Widget child;
  final double radius;
  final bool circle;

  @override
  State<KeyRing> createState() => _KeyRingState();
}

class _KeyRingState extends State<KeyRing> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    KeyboardUse.instance.addListener(_modeChanged);
  }

  @override
  void dispose() {
    KeyboardUse.instance.removeListener(_modeChanged);
    super.dispose();
  }

  void _modeChanged() {
    if (_focused) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final showRing = _focused && KeyboardUse.instance.active;
    BoxDecoration ring(
      Color color, {
      double align = BorderSide.strokeAlignInside,
    }) => BoxDecoration(
      shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: widget.circle ? null : BorderRadius.circular(widget.radius),
      border: showRing
          ? Border.all(color: color, width: 2.5, strokeAlign: align)
          : null,
    );
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) {
        if (focused != _focused) setState(() => _focused = focused);
      },
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ring(
          const Color(0xFFFFF1D6),
          align: BorderSide.strokeAlignOutside,
        ),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          // Light outside, dark inside: one of the two parts from any ground
          // (the pale Play pill hid a pale inner line; cork-dark pages hid a
          // dark outer one).
          decoration: ring(const Color(0xFF10131C)),
          child: widget.child,
        ),
      ),
    );
  }
}
