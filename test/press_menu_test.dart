import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

/// A hold on a saved mix lifts its row and opens Play, Rename and Remove
/// beside it; a tap outside closes it and changes nothing.
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  testWidgets('a hold on a saved mix opens its choices beside it', (
    tester,
  ) async {
    final session = sampleSession();
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/library',
      session: session,
    );
    final mix = find.text(session.mixes.first.name);
    expect(mix, findsWidgets);
    await tester.ensureVisible(mix.first);
    await settle(tester);
    await tester.longPress(mix.first);
    await settle(tester);
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Remove mix'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(find.text('Rename'), findsNothing);
    expect(session.mixes, isNotEmpty);
  });

  testWidgets('Arrange mixes drags a mix to the top', (tester) async {
    final session = sampleSession();
    if (session.mixes.length < 2) return;
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/library',
      session: session,
    );
    // A finger gets no ⋯ on the row.
    expect(find.byIcon(Icons.more_vert_rounded), findsNothing);
    final second = session.mixes[1].name;
    final mix = find.text(session.mixes.first.name);
    await tester.ensureVisible(mix.first);
    await settle(tester);
    await tester.longPress(mix.first);
    await settle(tester);
    await tester.tap(find.text('Arrange mixes'));
    await settle(tester);
    final grip = find.descendant(
      of: find.byKey(ValueKey('arrange-mix-$second')),
      matching: find.byIcon(Icons.drag_handle_rounded),
    );
    final drag = await tester.startGesture(tester.getCenter(grip));
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await drag.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await drag.up();
    await settle(tester);
    expect(session.mixes.first.name, second);
  });
}
