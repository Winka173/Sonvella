import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'harness.dart';

/// Round 50 of the user test (docs/user-test/r50-sonvella-minh.md).
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  // MINH50-sonvella-01.
  for (final still in [true, false])
    testWidgets('breathing started, the button that ends it is in view '
        '(motion ${still ? 'off' : 'on'})', (t) async {
      await boot(
        t,
        size: const Size(411, 914),
        route: '/rituals',
        reduceMotion: still,
      );
      await t.tap(find.text('Breathe'));
      await settle(t);
      final start = find.byIcon(Icons.play_arrow_rounded).first;
      await t.ensureVisible(start);
      await settle(t);
      await t.tap(start);
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      final stop = find.byIcon(Icons.stop_rounded);
      expect(stop.hitTestable(), findsOneWidget);
      expect(t.getRect(stop).bottom, lessThan(914 - 150));
      await t.tap(stop);
      await settle(t);
    });

  // MINH50-sonvella-02.
  for (final text in [1.6, 2.0])
    for (final route in ['/library', '/rituals'])
      testWidgets('German words stay whole at text $text: $route', (t) async {
        t.platformDispatcher
          ..textScaleFactorTestValue = text
          ..localesTestValue = const [Locale('de')]
          ..localeTestValue = const Locale('de');
        addTearDown(t.platformDispatcher.clearAllTestValues);
        await boot(t, size: const Size(411, 914), route: route);
        await settle(t);
        var long = 0;
        for (final p in t.renderObjectList<RenderParagraph>(
          find.byType(RichText),
        )) {
          final words = p.text.toPlainText();
          for (final m in RegExp(r'[^\s-]{12,}').allMatches(words)) {
            long++;
            final boxes = p.getBoxesForSelection(
              TextSelection(baseOffset: m.start, extentOffset: m.end),
            );
            expect(
              boxes.map((b) => b.top.round()).toSet().length,
              lessThanOrEqualTo(1),
              reason:
                  '${m[0]} in "$words" ${p.size} ${p.textScaler} ${p.text.style?.fontSize} ${p.debugCreator}',
            );
          }
        }
        expect(long, greaterThan(0));
      });
}
