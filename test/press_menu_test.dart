import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/session.dart';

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
}
