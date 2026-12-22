import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/stage.dart';

import 'harness.dart';

ScrollPosition _page(WidgetTester t) => t
    .state<ScrollableState>(
      find
          .descendant(
            of: find.byType(Stage),
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axis == Axis.vertical,
            ),
          )
          .first,
    )
    .position;

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  // LAN34-sonvella-01
  for (final (size, scale) in [
    (const Size(740, 360), 1.0),
    (const Size(740, 360), 2.0),
    (const Size(568, 320), 1.0),
    (const Size(915, 412), 1.0),
  ]) {
    testWidgets('landscape $size at $scale: Pause in view, the moon scrolls', (
      t,
    ) async {
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final s = sampleSession();
      await s.start();
      await boot(t, size: size, route: '/listen', session: s);
      expect(t.takeException(), isNull);
      final pause = find.descendant(
        of: find.byType(Stage),
        matching: find.text('Pause'),
      );
      Offset sky() => Offset(size.width * .3, size.height * .4);
      void inView() {
        expect(pause.hitTestable(), findsOneWidget);
        expect(t.getRect(pause).bottom, lessThan(size.height));
      }

      inView();
      await shot(t, 'landscape-${size.width.round()}-$scale');
      await t.dragFrom(sky(), const Offset(0, -140));
      await settle(t);
      expect(_page(t).pixels, greaterThan(80));
      inView();
      await shot(t, 'landscape-scrolled-${size.width.round()}-$scale');

      // Down first returns to the top, then closes the player.
      _page(t).jumpTo(0);
      await t.pump();
      await t.dragFrom(sky(), const Offset(0, 200));
      await settle(t);
      expect(pause.hitTestable(), findsNothing);
    });
  }

  testWidgets('portrait: a swipe on the moon scrolls, a pull closes', (
    t,
  ) async {
    final s = sampleSession();
    await s.start();
    await boot(t, size: const Size(360, 740), route: '/listen', session: s);
    await t.dragFrom(const Offset(180, 220), const Offset(0, -150));
    await settle(t);
    expect(_page(t).pixels, greaterThan(80));
    _page(t).jumpTo(0);
    await t.pump();
    await t.dragFrom(const Offset(180, 220), const Offset(0, 450));
    await settle(t);
    expect(
      find
          .descendant(of: find.byType(Stage), matching: find.text('Pause'))
          .hitTestable(),
      findsNothing,
    );
  });

  // LAN34-sonvella-02
  testWidgets('Enter on Pause keeps the ring on the button', (t) async {
    final s = sampleSession();
    await s.start();
    await boot(t, size: const Size(740, 360), route: '/listen', session: s);
    final button = find.descendant(
      of: find.byType(Stage),
      matching: find.widgetWithText(FilledButton, 'Pause'),
    );
    Focus.of(
      t.element(find.descendant(of: button, matching: find.text('Pause'))),
    ).requestFocus();
    await t.pump();
    final node = FocusManager.instance.primaryFocus;
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(t);
    expect(s.playing, isFalse);
    expect(FocusManager.instance.primaryFocus, same(node));
  });
}
