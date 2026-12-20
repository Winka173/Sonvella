import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/ui/focus_ring.dart';

/// Mac session M3: Tab shows where the focus is in Sonvella.
void main() {
  testWidgets('Tab draws the focus ring; a tap does not', (t) async {
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => FocusRing(child: child!),
        home: Scaffold(
          body: Column(
            children: [
              TextButton(onPressed: () {}, child: const Text('A')),
              TextButton(onPressed: () {}, child: const Text('B')),
            ],
          ),
        ),
      ),
    );
    const screen = Size(800, 600);
    await t.tap(find.text('A'));
    await t.pump();
    expect(focusRingRect(screen), isNull, reason: 'touch: no ring');
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    expect(focusRingRect(screen), isNotNull);
  });

  testWidgets('KeyRing: light line outside, dark line inside', (t) async {
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => FocusRing(child: child!),
        home: Scaffold(
          body: Center(
            child: KeyRing(
              child: FilledButton(onPressed: () {}, child: const Text('Play')),
            ),
          ),
        ),
      ),
    );
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    final rings = t
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .where((d) => d.position == DecorationPosition.foreground)
        .map((d) => d.decoration)
        .whereType<BoxDecoration>()
        .where((d) => d.border != null)
        .map((d) => (d.border! as Border).top)
        .toList();
    expect(rings.length, 2);
    expect(rings.first.strokeAlign, BorderSide.strokeAlignOutside);
    expect(rings.first.color.computeLuminance(), greaterThan(.8));
    expect(rings.last.color.computeLuminance(), lessThan(.1));
  });
}
