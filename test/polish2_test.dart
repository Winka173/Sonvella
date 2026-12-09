import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/rituals/rituals_view.dart';
import 'package:sonvella/rituals/timeline.dart';
import 'package:sonvella/scene/sleep_moon.dart';

import 'harness.dart';

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);
  tearDown(() => debugOwnJourneyPremium = null);

  group('own journey', () {
    final own = OwnJourney([(mix: 'A', minutes: 2), (mix: 'B', minutes: 3)]);
    const a = [.8, .2, .1], b = [.2, .6, .4], start = [.5, .5, .5];

    test('steps add up and ease from one mix into the next', () {
      expect(own.duration, 300);
      expect(own.startOf(1), 120);
      expect(own.stage(119), 0);
      expect(own.stage(120), 1);
      expect(own.gains(0, start, [a, b]), start);
      expect(own.gains(8, start, [a, b]), a);
      expect(own.gains(128, start, [a, b]), b);
      expect(own.gains(124, start, [a, b])[0], closeTo((.8 + .2) / 2, 1e-9));
    });

    test('reads only 2 to 4 valid steps', () {
      expect(OwnJourney.parse(own.toJson())!.steps, own.steps);
      expect(OwnJourney.parse([own.toJson().first]), isNull);
      expect(
        OwnJourney.parse([
          {'mix': 'A', 'minutes': 0},
          {'mix': 'B', 'minutes': 3},
        ]),
        isNull,
      );
      expect(OwnJourney.parse('nope'), isNull);
    });
  });

  test('the stars go out over the chosen fade, not a fixed 20 s', () {
    const length = Duration(minutes: 30);
    const fade = Duration(minutes: 3);
    expect(sleepPhaseOf(length, length, fade: fade).stars, 1);
    expect(
      sleepPhaseOf(const Duration(seconds: 90), length, fade: fade).stars,
      closeTo(.12 + .88 * .5, 1e-9),
    );
    expect(sleepPhaseOf(Duration.zero, length, fade: fade).stars, .12);
    // Before the fade starts the stars are all there.
    expect(
      sleepPhaseOf(const Duration(minutes: 10), length, fade: fade).stars,
      1,
    );
  });

  Future<void> openJourney(WidgetTester tester) async {
    await boot(tester, size: const Size(390, 1400), route: '/rituals');
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await settle(tester);
    }
    await tester.tap(find.text('Journey').last);
    await settle(tester);
  }

  testWidgets('Premium makes an own journey from saved mixes', (tester) async {
    debugOwnJourneyPremium = true;
    await openJourney(tester);
    final make = find.byKey(const ValueKey('own-journey-make'));
    await tester.ensureVisible(make);
    await settle(tester);
    await tester.tap(make);
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('own-journey-save')));
    await settle(tester);
    expect(find.text('Your journey'), findsWidgets);
    expect(find.textContaining('1. Evening, window open'), findsOneWidget);
    expect(find.byKey(const ValueKey('own-journey-edit')), findsOneWidget);
  });

  testWidgets('without Premium the journey asks for Premium', (tester) async {
    debugOwnJourneyPremium = false;
    await openJourney(tester);
    final make = find.byKey(const ValueKey('own-journey-make'));
    await tester.ensureVisible(make);
    await settle(tester);
    await tester.tap(make);
    await settle(tester);
    expect(find.text('Your own journeys are Premium'), findsOneWidget);
    expect(find.byKey(const ValueKey('own-journey-save')), findsNothing);
  });
}
