import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:material_ui/material_ui.dart';

/// What the finger on a slider turned out to do.
enum _Touch { unsure, drag, scroll }

/// A slider on a page that scrolls. A finger on it sets nothing until it is
/// plain what it does: a drag sideways or a tap sets the value, a scroll of
/// the page leaves it. The slider itself jumps to a finger after a tenth of a
/// second. Keys and screen readers set the value at once.
class SureSlider extends StatefulWidget {
  const SureSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.max = 1,
    this.padding,
    this.activeColor,
    this.thumbColor,
    this.semanticFormatterCallback,
  });
  final double value, max;
  final ValueChanged<double>? onChanged, onChangeStart, onChangeEnd;
  final EdgeInsetsGeometry? padding;
  final Color? activeColor, thumbColor;
  final String Function(double)? semanticFormatterCallback;

  @override
  State<SureSlider> createState() => _SureSliderState();
}

class _SureSliderState extends State<SureSlider> {
  /// Null while no finger is on the slider.
  _Touch? _touch;
  var _from = Offset.zero;

  /// The slider has taken the finger, and where it would go.
  bool _started = false;
  double? _wanted;

  bool get _held => _touch == _Touch.unsure || _touch == _Touch.scroll;

  void _pressed(PointerDownEvent event) {
    _touch = _Touch.unsure;
    _from = event.position;
    _started = false;
    _wanted = null;
  }

  void _moved(PointerMoveEvent event) {
    if (_touch != _Touch.unsure) return;
    final by = event.position - _from;
    final slop =
        MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    if (by.dy.abs() > slop && by.dy.abs() >= by.dx.abs()) {
      _touch = _Touch.scroll;
    } else if (by.dx.abs() > slop) {
      _touch = _Touch.drag;
      _apply();
    }
  }

  void _lifted(PointerUpEvent event) {
    if (_touch == _Touch.unsure) _apply();
    // After a scroll the slider may still have its say about this finger.
    if (_touch != _Touch.scroll) _touch = null;
  }

  void _apply() {
    if (_started) widget.onChangeStart?.call(widget.value);
    if (_wanted case final v?) widget.onChanged?.call(v);
    _started = false;
    _wanted = null;
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _pressed,
    onPointerMove: _moved,
    onPointerUp: _lifted,
    onPointerCancel: (_) => _touch = null,
    child: Slider(
      padding: widget.padding,
      value: widget.value,
      max: widget.max,
      activeColor: widget.activeColor,
      thumbColor: widget.thumbColor,
      semanticFormatterCallback: widget.semanticFormatterCallback,
      onChangeStart: (v) =>
          _held ? _started = true : widget.onChangeStart?.call(v),
      onChangeEnd: (v) {
        if (!_held) widget.onChangeEnd?.call(v);
      },
      onChanged: widget.onChanged == null
          ? null
          : (v) => _held ? _wanted = v : widget.onChanged!(v),
    ),
  );
}
