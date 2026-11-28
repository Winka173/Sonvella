import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/session.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _narrow = Size(320, 640);
const _desktop = Size(1280, 800);

Future<ListeningSession> _open(
  WidgetTester tester, {
  required Size size,
  String lang = 'en',
  String route = '/listen',
  bool play = true,
}) async {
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

  {
    for (final lang in ['en', 'vi']) {
      testWidgets('stage with the line mixer, $lang', (tester) async {
        final tag = 'lines-$lang';
        var s = await _open(tester, size: _phone, lang: lang);
        await shot(tester, 'stage-$tag-390');
        await _toMixer(tester, lang);
        await shot(tester, 'stage-$tag-390-mixer');
        await _close(tester, s);

        s = await _open(tester, size: _desktop, lang: lang);
        await shot(tester, 'stage-$tag-1280');
        await _close(tester, s);

        // Nothing may clip at 320: an overflow fails the test.
        s = await _open(tester, size: _narrow, lang: lang);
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
        size: _phone,
        lang: lang,
        route: '/library',
        play: false,
      );
      await shot(tester, 'library-$lang-390');
      await _close(tester, s);
      s = await _open(
        tester,
        size: _phone,
        lang: lang,
        route: '/settings',
        play: false,
      );
      await shot(tester, 'settings-$lang-390');
      await _close(tester, s);
      s = await _open(tester, size: _phone, lang: lang);
      await tester.tap(
        find.byTooltip(lang == 'vi' ? 'Ẩn nút điều khiển' : 'Hide controls'),
      );
      await settle(tester);
      await shot(tester, 'immersive-$lang-390');
      await _close(tester, s);
    });
  }

  testWidgets('the strands follow the finger', (tester) async {
    final session = await _open(tester, size: _phone);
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
