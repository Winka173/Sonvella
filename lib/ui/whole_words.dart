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

  static final _gap = RegExp(r'[\s\u2010\u2013-]+');

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    Widget plain([TextScaler? smaller]) => Text(
      text,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
      textScaler: smaller,
    );
    if (scaler.scale(16) <= 16.5) return plain();
    return LayoutBuilder(
      builder: (context, box) {
        if (!box.maxWidth.isFinite) return plain();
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
        if (wide <= box.maxWidth) return plain();
        // Letter spacing keeps its size, so one division is not quite enough.
        for (var i = 0; i < 4 && wide > box.maxWidth && scale > 1; i++) {
          scale = math.max(1, scale * (box.maxWidth - 1) / wide);
          wide = widest(TextScaler.linear(scale));
        }
        return plain(TextScaler.linear(scale));
      },
    );
  }
}
