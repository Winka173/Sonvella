import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/first_run.dart';

/// The owner, 29/12: the change from the welcome to the Library jumped.
void main() {
  Widget app(bool welcoming) => MaterialApp(
    home: FirstRun(
      welcoming: welcoming,
      welcome: (_) => const Scaffold(body: Text('Film')),
      home: (_) => const Scaffold(body: Text('Library')),
    ),
  );

  testWidgets('the film lifts off a Library that is already there', (t) async {
    await t.pumpWidget(app(true));
    expect(find.text('Library'), findsNothing);
    await t.pumpWidget(app(false));
    expect(find.text('Library'), findsOneWidget);
    var before = 1.0, frames = 0;
    while (find.text('Film').evaluate().isNotEmpty && frames < 80) {
      final now = t
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.text('Film'),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      expect(before - now, inInclusiveRange(0, .2));
      before = now;
      frames++;
      await t.pump(const Duration(milliseconds: 16));
    }
    expect(frames, inInclusiveRange(20, 79));
  });

  testWidgets('without a film it is plain', (t) async {
    await t.pumpWidget(app(false));
    expect(find.text('Library'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    expect(t.takeException(), isNull);
  });
}
