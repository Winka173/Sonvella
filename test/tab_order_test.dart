import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/focus_ring.dart';
import 'package:sonvella/ui/stage.dart';

import 'harness.dart';

/// Mac session M3: Tab on the stage moved the focus through stops that drew
/// no ring or an empty one. Each Tab must land on something you can see.
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  for (final playing in [false, true]) {
    testWidgets(
      'each player button has a visible Tab ring (playing=$playing)',
      (tester) async {
        final session = sampleSession();
        if (playing) await session.start();
        await boot(
          tester,
          size: const Size(390, 844),
          route: '/listen',
          session: session,
        );
        final stage = find.byType(Stage);
        final controls = <String, Finder>{
          playing ? 'Pause' : 'Listen now': find.text(
            playing ? 'Pause' : 'Listen now',
          ),
          'Reset levels': find.text('Reset levels'),
          for (final label in [
            'Close player',
            'Sleep timer',
            'Hide controls',
            'Remove from favorites',
            for (final layer in ['Rain', 'Wind', 'Piano']) ...[
              'Mute · $layer',
              'Solo · $layer',
            ],
          ])
            label: find.byTooltip(label),
        };
        final rings = {
          for (final MapEntry(:key, :value) in controls.entries)
            key: find.ancestor(
              of: find.descendant(of: stage, matching: value).first,
              matching: find.byType(KeyRing),
            ),
        };
        final visited = <String>{};
        for (var i = 0; i < 40 && visited.length < rings.length; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump(const Duration(milliseconds: 16));
          final FocusNode node = FocusManager.instance.primaryFocus!;
          final focusedRing = find
              .ancestor(
                of: find.byElementPredicate(
                  (element) => identical(element, node.context),
                ),
                matching: find.byType(KeyRing),
              )
              .evaluate()
              .firstOrNull;
          if (focusedRing == null) continue;
          for (final MapEntry(:key, :value) in rings.entries) {
            if (!value.evaluate().contains(focusedRing)) continue;
            final decoration = find
                .descendant(
                  of: value,
                  matching: find.byWidgetPredicate(
                    (widget) =>
                        widget is DecoratedBox &&
                        widget.position == DecorationPosition.foreground &&
                        widget.decoration is BoxDecoration &&
                        (widget.decoration as BoxDecoration)
                                .border
                                ?.isUniform ==
                            true,
                  ),
                )
                .hitTestable();
            expect(decoration, findsNWidgets(2), reason: key);
            visited.add(key);
          }
        }
        expect(visited, unorderedEquals(controls.keys));
      },
    );
  }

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

  testWidgets('Space toggles Mute on a focused control, like Enter', (
    tester,
  ) async {
    final session = sampleSession();
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/listen',
      session: session,
    );
    final mute = find.byTooltip('Mute · Rain');
    for (var i = 0; i < 40; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 16));
      final node = FocusManager.instance.primaryFocus;
      if (node?.context == null) continue;
      final here = find.descendant(
        of: find.byElementPredicate((e) => identical(e, node!.context)),
        matching: mute,
      );
      if (here.evaluate().isNotEmpty) break;
    }
    expect(session.muted, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 50));
    expect(session.muted, isNotEmpty);
    await tester.pump(const Duration(seconds: 1));
  });
}
