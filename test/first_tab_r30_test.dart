import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/focus_ring.dart';
import 'package:sonvella/controls.dart';

import 'harness.dart';

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  testWidgets('first Tab in the player rings the first control', (t) async {
    const size = Size(390, 844);
    await boot(t, size: size, route: '/listen');
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    final node = FocusManager.instance.primaryFocus!;
    expect(
      focusRingRect(size),
      isNotNull,
      reason: '${node.rect} ${node.debugLabel}',
    );
    final close = t.getRect(find.byTooltip('Close player'));
    expect(node.rect.overlaps(close), isTrue, reason: '${node.rect} vs $close');
  });
  testWidgets(
    'first Tab after opening the player from the library (ring + first control)',
    (t) async {
      const size = Size(390, 844);
      await boot(t, size: size, route: '/');
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyL);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await t.pumpAndSettle();
      final close = t.getRect(find.byTooltip('Close player'));
      for (var i = 0; i < 3; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
        final node = FocusManager.instance.primaryFocus!;
        // ignore: avoid_print
        print('tab $i ${node.rect} ring=${focusRingRect(size)} $close');
        if (i == 0) {
          expect(focusRingRect(size), isNotNull);
          expect(node.rect.overlaps(close), isTrue);
        }
      }
    },
  );
  for (final route in ['/listen', '/']) {
    testWidgets('first Tab in a landscape player lands on Close ($route)', (
      t,
    ) async {
      const size = Size(800, 360);
      await boot(t, size: size, route: route);
      if (route == '/') {
        await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await t.sendKeyEvent(LogicalKeyboardKey.keyL);
        await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await t.pumpAndSettle();
      }
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      final node = FocusManager.instance.primaryFocus!;
      final close = t.getRect(find.byTooltip('Close player'));
      expect(
        node.rect.overlaps(close),
        isTrue,
        reason: '${node.rect} ${node.debugLabel} vs $close',
      );
    });
  }

  testWidgets('Esc closes the Sleep timer sheet', (t) async {
    await boot(t, size: const Size(390, 844), route: '/listen');
    await t.tap(find.byTooltip('Sleep timer').hitTestable().first);
    await t.pumpAndSettle();
    expect(find.byType(SleepSheet), findsOneWidget);
    // A touch-opened sheet leaves the focus on the shell, not in the sheet.
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(SleepSheet), findsNothing);
    // Only the sheet closed; the player stays open behind it.
    expect(find.byTooltip('Close player').hitTestable(), findsOneWidget);
  });

  testWidgets('Esc closes the Sleep timer sheet from the library', (t) async {
    await boot(t, size: const Size(390, 844), route: '/');
    await t.tap(find.byTooltip('Sleep timer').hitTestable().first);
    await t.pumpAndSettle();
    expect(find.byType(SleepSheet), findsOneWidget);
    // A touch-opened sheet leaves the focus on the shell, not in the sheet.
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(SleepSheet), findsNothing);
  });
}
