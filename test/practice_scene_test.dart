import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonvella/rituals/figures.dart';
import 'package:sonvella/rituals/rituals_view.dart';
import 'package:sonvella/scene/living.dart';
import 'package:sonvella/session.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _wide = Size(1280, 800);

void main() {
  setUpAll(loadFonts);
  late DateTime now;
  setUp(() {
    resetForTest();
    now = DateTime(2026, 12, 28, 21);
    debugRitualNow = () => now;
  });
  tearDown(() {
    debugRitualNow = null;
    debugOwnJourneyPremium = null;
  });

  Future<void> pass(WidgetTester tester, Duration time) async {
    now = now.add(time);
    await tester.pump(const Duration(milliseconds: 260));
    await settle(tester);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pump();
    await tester.tap(find.text(text).last);
    await settle(tester);
  }

  Future<void> close(WidgetTester tester, ListeningSession session) async {
    await session.pause();
    await tester.pumpWidget(const SizedBox());
    await settle(tester);
  }

  testWidgets('sessions kept by 0.2.12 still load, without their count', (
    tester,
  ) async {
    await SharedPreferencesAsync().setString(
      'sonvella.rituals.v1',
      jsonEncode({
        'v': 1,
        'work': 40,
        'rest': 5,
        'longRest': 15,
        'tag': 'writing',
        'distractions': 3,
        'start': null,
        'history': [
          {
            'at': '2026-12-27T08:00:00.000Z',
            'seconds': 1500,
            'count': 7,
            'tag': 'coding',
          },
          // As a later version may write it.
          {'at': '2026-12-26T08:00:00.000Z', 'seconds': 60, 'tag': 'study'},
        ],
      }),
    );
    final session = sampleSession();
    await boot(tester, size: _phone, route: '/rituals', session: session);
    expect(find.text('40 min'), findsOneWidget);
    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(find.textContaining('istraction'), findsNothing);
    await tap(tester, 'Start focus');
    expect(find.textContaining('istraction'), findsNothing);
    await pass(tester, const Duration(minutes: 2));
    await tap(tester, 'End session');
    // Older versions on the same Drive refuse a row without a count.
    final saved = jsonDecode(
      (await SharedPreferencesAsync().getString('sonvella.rituals.v1'))!,
    ) as Map;
    expect((saved['history'] as List).first['count'], 0);
    expect((saved['history'] as List), hasLength(3));
    await close(tester, session);
  });

  testWidgets('an own journey that is not opened leaves Start usable', (
    tester,
  ) async {
    debugOwnJourneyPremium = false;
    await SharedPreferencesAsync().setString(
      'sonvella.rituals.v1',
      jsonEncode({
        'v': 1,
        'work': 25,
        'rest': 5,
        'longRest': 15,
        'tag': 'reading',
        'distractions': 0,
        'history': <Object>[],
        'own': [
          {'mix': 'Reading at the desk', 'minutes': 5},
          {'mix': 'Evening, window open', 'minutes': 5},
        ],
        'useOwn': true,
      }),
    );
    final session = sampleSession();
    await boot(tester, size: _phone, route: '/rituals', session: session);
    await tap(tester, 'Journey');
    if (find.text('Your own journey').evaluate().isEmpty &&
        find.byKey(const ValueKey('own-journey-edit')).evaluate().isEmpty) {
      fail('the stored journey did not load');
    }
    await tap(tester, 'Begin journey');
    await tap(tester, 'Cancel');
    final start = tester.widget<ButtonStyleButton>(
      find
          .ancestor(
            of: find.text('Begin journey'),
            matching: find.bySubtype<ButtonStyleButton>(),
          )
          .first,
    );
    expect(start.onPressed, isNotNull);
    await close(tester, session);
  });

  testWidgets('the breath swells and sinks with the real phases', (
    tester,
  ) async {
    final session = sampleSession();
    await boot(tester, size: _phone, route: '/rituals', session: session);
    await tap(tester, 'Breathe');
    Animation<double> breath() =>
        tester.widget<BreathFlower>(find.byType(BreathFlower)).breath;
    expect(breath().value, BreathPace.waiting);
    await shot(tester, 'breathe-rest-390');
    await tap(tester, 'Begin breathing');
    for (var i = 0; i < 4; i++) {
      await pass(tester, const Duration(seconds: 1));
    }
    expect(find.text('Breathe out'), findsOneWidget);
    final top = breath().value;
    expect(top, greaterThan(.8));
    await shot(tester, 'breathe-in-390');
    for (var i = 0; i < 5; i++) {
      await pass(tester, const Duration(seconds: 1));
    }
    expect(breath().value, lessThan(top - .4));
    await shot(tester, 'breathe-out-390');
    await close(tester, session);
  });

  testWidgets('without motion the breath only changes state', (tester) async {
    final session = sampleSession();
    await boot(
      tester,
      size: _phone,
      route: '/rituals',
      session: session,
      reduceMotion: true,
    );
    await tap(tester, 'Breathe');
    await tap(tester, 'Begin breathing');
    await pass(tester, const Duration(seconds: 1));
    expect(
      tester.widget<BreathFlower>(find.byType(BreathFlower)).breath.value,
      BreathPace.full,
    );
    for (final element in find.byType(LivingScene).evaluate()) {
      expect(
        ((element as StatefulElement).state as LivingSceneState).moving,
        isFalse,
      );
    }
    await close(tester, session);
  });

  for (final (name, size) in [('390', _phone), ('1280', _wide)]) {
    testWidgets('focus and journey in their places, $name', (tester) async {
      final session = sampleSession();
      unawaited(session.start());
      await boot(tester, size: size, route: '/rituals', session: session);
      await shot(tester, 'focus-rest-$name');
      await tap(tester, 'Start focus');
      await pass(tester, const Duration(minutes: 9));
      expect(find.text('16:00'), findsOneWidget);
      await shot(tester, 'focus-run-$name');
      await pass(tester, const Duration(minutes: 17));
      await shot(tester, 'focus-break-$name');
      await tap(tester, 'End session');
      await tap(tester, 'Journey');
      await shot(tester, 'journey-rest-$name');
      await tap(tester, 'Begin journey');
      await pass(tester, const Duration(minutes: 4));
      await shot(tester, 'journey-run-$name');
      await close(tester, session);
    });
  }
}
