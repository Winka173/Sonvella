import 'dart:async';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/ui/mixer.dart';
import 'package:sonvella/ui/sky.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _narrow = Size(320, 640);
const _desktop = Size(1280, 800);

Future<ListeningSession> _open(
  WidgetTester tester, {
  required MixerVariant variant,
  required Size size,
  String lang = 'en',
  String route = '/listen',
  bool hint = false,
  bool play = true,
}) async {
  mixerVariant.value = variant;
  if (!hint) await SharedPreferencesAsync().setBool(hintKey, true);
  final session = sampleSession();
  if (lang != 'en') session.changeLocale(lang);
  await boot(tester, size: size, route: route, session: session);
  if (play) {
    unawaited(session.start());
    await settle(tester);
  }
  return session;
}

Future<void> _close(WidgetTester tester, ListeningSession session) async {
  await session.pause();
  await settle(tester);
  // The next boot starts from a fresh tree, not this one's state.
  await tester.pumpWidget(const SizedBox());
  await settle(tester);
}

/// Scrolls the stage so the mixer heading is at the top of the screen.
Future<void> _toMixer(WidgetTester tester, String lang) async {
  await tester.ensureVisible(find.text(lang == 'vi' ? 'Bản phối' : 'Your mix'));
  await settle(tester);
}

void _frames(String variant) =>
    Directory('${shotsDir.path}/gif/$variant').createSync(recursive: true);

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);
  tearDown(() => mixerVariant.value = MixerVariant.lines);

  for (final variant in MixerVariant.values) {
    for (final lang in ['en', 'vi']) {
      testWidgets('stage with ${variant.name} mixer, $lang', (tester) async {
        final tag = '${variant.name}-$lang';
        var s = await _open(tester, variant: variant, size: _phone, lang: lang);
        await shot(tester, 'stage-$tag-390');
        await _toMixer(tester, lang);
        await shot(tester, 'stage-$tag-390-mixer');
        await _close(tester, s);

        s = await _open(tester, variant: variant, size: _desktop, lang: lang);
        await shot(tester, 'stage-$tag-1280');
        await _close(tester, s);

        // Nothing may clip at 320: an overflow fails the test.
        s = await _open(tester, variant: variant, size: _narrow, lang: lang);
        await shot(tester, 'stage-$tag-320');
        await _toMixer(tester, lang);
        await shot(tester, 'stage-$tag-320-mixer');
        await _close(tester, s);
      });
    }
  }

  for (final lang in ['en', 'vi']) {
    testWidgets('library, settings and immersive sky, $lang', (tester) async {
      var s = await _open(
        tester,
        variant: MixerVariant.lines,
        size: _phone,
        lang: lang,
        route: '/library',
        play: false,
      );
      await shot(tester, 'library-$lang-390');
      await _close(tester, s);
      s = await _open(
        tester,
        variant: MixerVariant.lines,
        size: _phone,
        lang: lang,
        route: '/settings',
        play: false,
      );
      await shot(tester, 'settings-$lang-390');
      await _close(tester, s);
      s = await _open(
        tester,
        variant: MixerVariant.lines,
        size: _phone,
        lang: lang,
      );
      await tester.tap(
        find.byTooltip(lang == 'vi' ? 'Ẩn nút điều khiển' : 'Hide controls'),
      );
      await settle(tester);
      await shot(tester, 'immersive-$lang-390');
      await _close(tester, s);
    });
  }

  testWidgets('A: the sky is the mixer, with a first-time hint', (
    tester,
  ) async {
    for (final lang in ['en', 'vi']) {
      resetForTest();
      final s = await _open(
        tester,
        variant: MixerVariant.scene,
        size: _phone,
        lang: lang,
        hint: true,
      );
      expect(find.text(lang == 'vi' ? 'Đã hiểu' : 'Got it'), findsOneWidget);
      await shot(tester, 'stage-scene-$lang-390-hint');
      await _close(tester, s);
    }

    final session = await _open(
      tester,
      variant: MixerVariant.scene,
      size: _phone,
      hint: true,
    );
    _frames('scene');
    final sky = tester.getRect(find.byType(SceneDrag));
    final moon = moonRectIn(sky.size, 1, .5).center + sky.topLeft;
    var frame = 0;
    Future<void> drag(Offset from, Offset step, int steps) async {
      final g = await tester.startGesture(from);
      for (var i = 0; i < steps; i++) {
        await g.moveBy(step);
        await tester.pump(const Duration(milliseconds: 60));
        await shot(tester, 'gif/scene/${(frame++).toString().padLeft(3, '0')}');
      }
      await g.up();
      await tester.pump(const Duration(milliseconds: 400));
    }

    final rain = session.gains[0], wind = session.gains[1];
    await drag(sky.topLeft + const Offset(48, 40), const Offset(0, 9), 14);
    expect(session.gains[0], greaterThan(rain));
    expect(session.gains[1], wind);
    expect(find.text('Got it'), findsNothing);
    await drag(
      sky.topLeft + Offset(24, sky.height - 40),
      const Offset(13, 0),
      14,
    );
    expect(session.gains[1], greaterThan(wind));
    await drag(moon, const Offset(0, -10), 14);
    expect(session.gains[2], greaterThan(.3));
    await settle(tester);

    // The readouts are sliders for screen readers and the keyboard.
    final handle = tester.ensureSemantics();
    final before = session.gains[1];
    final node = tester.getSemantics(find.bySemanticsLabel('Wind').first);
    node.owner!.performAction(node.id, SemanticsAction.decrease);
    await settle(tester);
    expect(session.gains[1], closeTo(before - .05, .001));
    handle.dispose();
    await tester.tap(find.text('Fine-tune levels'));
    await settle(tester);
    expect(find.text('Master volume'), findsOneWidget);
    await _close(tester, session);
  });

  testWidgets('B: a knob turns with a drag and for screen readers', (
    tester,
  ) async {
    final session = await _open(
      tester,
      variant: MixerVariant.dials,
      size: _phone,
    );
    await _toMixer(tester, 'en');
    _frames('dials');
    var frame = 0;
    Future<void> turn(int knob, Offset step, int steps) async {
      final g = await tester.startGesture(
        tester.getCenter(find.byType(Dial).at(knob)),
      );
      for (var i = 0; i < steps; i++) {
        await g.moveBy(step);
        await tester.pump(const Duration(milliseconds: 60));
        await shot(tester, 'gif/dials/${(frame++).toString().padLeft(3, '0')}');
      }
      await g.up();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await turn(2, const Offset(0, -12), 16);
    expect(session.gains[2], greaterThan(.6));
    final wind = session.gains[1];
    await turn(1, const Offset(0, 8), 12);
    expect(session.gains[1], lessThan(wind));
    await tester.tap(find.byTooltip('Mute · Rain'));
    await settle(tester);
    expect(session.muted.contains(0), isTrue);

    final handle = tester.ensureSemantics();
    final rain = session.gains[0];
    final node = tester.getSemantics(find.bySemanticsLabel('Rain').first);
    node.owner!.performAction(node.id, SemanticsAction.decrease);
    await settle(tester);
    expect(session.gains[0], closeTo(rain - .05, .001));
    handle.dispose();
    await _close(tester, session);
  });

  testWidgets('C: the strands follow the finger', (tester) async {
    final session = await _open(
      tester,
      variant: MixerVariant.lines,
      size: _phone,
    );
    await _toMixer(tester, 'en');
    _frames('lines');
    var frame = 0;
    final strand = tester.getRect(find.byType(Slider).at(2));
    final g = await tester.startGesture(strand.centerLeft + const Offset(9, 0));
    for (var i = 0; i < 18; i++) {
      await g.moveBy(Offset(strand.width / 20, 0));
      await tester.pump(const Duration(milliseconds: 60));
      await shot(tester, 'gif/lines/${(frame++).toString().padLeft(3, '0')}');
    }
    await g.up();
    await settle(tester);
    expect(session.gains[2], greaterThan(.7));
    await _close(tester, session);
  });
}
