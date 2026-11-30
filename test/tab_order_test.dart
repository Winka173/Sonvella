import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/focus_ring.dart';

import 'harness.dart';

/// Mac session M3: Tab on the stage moved the focus through stops that drew
/// no ring or an empty one. Each Tab must land on something you can see.
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  for (final size in const [Size(1100, 800), Size(515, 351), Size(390, 844)]) {
    testWidgets('every Tab stop on the stage draws a ring at ${size.width}', (
      tester,
    ) async {
      await boot(tester, size: size, route: '/listen');
      final screen = Offset.zero & size;
      final stops = <String>[];
      for (var i = 0; i < 14; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final node = FocusManager.instance.primaryFocus;
        if (node == null || node.context == null) {
          stops.add('$i: none');
          continue;
        }
        final ring = focusRingRect(size);
        // A text field shows its own focused border instead of the ring.
        final field =
            node.context!.widget is EditableText ||
            node.context!.findAncestorWidgetOfExactType<EditableText>() != null;
        if (field) {
          final r = node.rect;
          stops.add('$i: field $r ${screen.overlaps(r) ? 'ok' : 'HIDDEN'}');
          continue;
        }
        if (ring == null || ring.width < 8 || ring.height < 8) {
          final chain = <String>[];
          node.context!.visitAncestorElements((e) {
            chain.add(e.widget.runtimeType.toString());
            return chain.length < 8;
          });
          stops.add('$i: HIDDEN no ring ${node.rect} ${chain.join('<')}');
          continue;
        }
        final r = node.rect;
        final visible =
            r.width >= 8 &&
            r.height >= 8 &&
            screen.overlaps(r.intersect(screen));
        String? what;
        void look(Element e) {
          if (what != null) return;
          final w = e.widget;
          if (w is Tooltip) what = 'tip:${w.message}';
          if (w is Text) what = 'text:${w.data}';
          if (w is Icon) what = 'icon:${w.icon?.codePoint.toRadixString(16)}';
          e.visitChildren(look);
        }

        (node.context! as Element).visitChildren(look);
        stops.add(
          '$i: ${node.context!.widget.runtimeType} $r $what '
          '${visible ? 'ok' : 'HIDDEN'}',
        );
      }
      final bad = stops.where(
        (s) => s.contains('HIDDEN') || s.contains('none'),
      );
      expect(bad, isEmpty, reason: stops.join('\n'));
    });
  }
}
