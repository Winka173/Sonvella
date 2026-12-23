import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Text whose longest word fits its width: where large text would break a
/// word in two ("Regenobservat-orium"), it is drawn just small enough not to,
/// never under its size at the normal text setting. Otherwise it is a plain [Text].
class WholeWords extends StatelessWidget {
  const WholeWords(
    this.text, {
    super.key,
    this.style,
    this.maxLines,
    this.overflow,
  });
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  /// The scaler [text] is drawn with in [width]: the reader's own, or a
  /// smaller one that keeps its longest word whole.
  static TextScaler scalerFor(
    BuildContext context,
    String text,
    TextStyle? style,
    double width,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    if (scaler.scale(16) <= 16.5 || !width.isFinite) return scaler;
    final full = DefaultTextStyle.of(context).style.merge(style);
    final words = text.split(_gap);
    double widest(TextScaler scaler) {
      var wide = 0.0;
      for (final word in words) {
        final painter = TextPainter(
          text: TextSpan(text: word, style: full),
          textDirection: Directionality.of(context),
          textScaler: scaler,
        )..layout();
        wide = math.max(wide, painter.width);
        painter.dispose();
      }
      return wide;
    }

    final size = full.fontSize ?? 16;
    var scale = scaler.scale(size) / size;
    var wide = widest(scaler);
    if (wide <= width) return scaler;
    // Letter spacing keeps its size, so one division is not quite enough.
    for (var i = 0; i < 4 && wide > width && scale > 1; i++) {
      scale = math.max(1, scale * (width - 1) / wide);
      wide = widest(TextScaler.linear(scale));
    }
    return TextScaler.linear(scale);
  }

  static final _gap = RegExp(r'[\s\u2010\u2013-]+');

  @override
  Widget build(BuildContext context) {
    Widget line([TextScaler? scaler]) => Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      textScaler: scaler,
    );
    // Measured only when there is a need: a LayoutBuilder has no size of its
    // own to give a button.
    if (MediaQuery.textScalerOf(context).scale(16) <= 16.5) return line();
    return LayoutBuilder(
      builder: (context, box) =>
          line(scalerFor(context, text, style, box.maxWidth)),
    );
  }
}
