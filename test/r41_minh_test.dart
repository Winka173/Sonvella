import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/media_transport.dart';
import 'package:sonvella/now_playing.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/strings.dart';

import 'harness.dart';

const _kotlin = 'android/app/src/main/kotlin/studio/sonvella/sonvella';
const _res = 'android/app/src/main/res';

Map<String, String> _words(String code) => Map<String, String>.from(
  jsonDecode(File('assets/l10n/$code.json').readAsStringSync()) as Map,
);

/// Every word of [text] stands on one line.
void _expectWholeWords(WidgetTester t, String text) {
  final finder = find.text(text, skipOffstage: false);
  expect(finder, findsWidgets, reason: text);
  final paragraph = t.renderObject<RenderParagraph>(
    find.descendant(of: finder.first, matching: find.byType(RichText)),
  );
  for (final word in RegExp(r'\S+').allMatches(text)) {
    final lines = paragraph
        .getBoxesForSelection(
          TextSelection(baseOffset: word.start, extentOffset: word.end),
        )
        .map((box) => box.top.round())
        .toSet();
    expect(lines, hasLength(1), reason: '"${word[0]}" in "$text"');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  setUp(resetForTest);

  // MINH41-sonvella-01. The loop itself needs Android's service lifecycle;
  // this holds the parts that end it in place.
  test('the audio service cannot rebuild itself in a loop', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:name=".SonvellaApp"'));
    final app = File('$_kotlin/SonvellaApp.kt').readAsStringSync();
    expect(app, contains('override fun bindService('));
    expect(app, contains('override fun unbindService('));
    expect(app, contains('main.postDelayed('));
    expect(app, contains('if (often) WINDOW_MS else LINGER_MS'));
    // The widgets speak to the engine that runs, not to one it replaced.
    final channels = File('$_kotlin/SonvellaChannels.kt').readAsStringSync();
    expect(channels, contains('PlayerWidgets.install(app, messenger)'));
    expect(channels, contains('PlayerWidgets.uninstall(messenger)'));
  });

  // MINH41-sonvella-02
  test('a language is kept after a restart, whichever it is', () async {
    for (final code in sonvellaLanguages) {
      final store = MemoryStore();
      final first = ListeningSession(FakeAudio(), store)..changeLocale(code);
      await first.flush();
      final again = ListeningSession(FakeAudio(), store);
      await again.restore();
      expect(again.locale, code);
      first.dispose();
      again.dispose();
    }
  });

  test('the notification follows the language while it shows', () async {
    final session = ListeningSession(FakeAudio(), MemoryStore())
      ..changeLocale('en');
    final strings = SystemStrings(
      session,
      load: (locale) async => Strings(_words(languageFile(locale))),
    );
    await strings.start();
    final handler = SonvellaMediaTransport(session, strings: strings)..attach();
    addTearDown(() {
      handler.detach();
      strings.dispose();
      session.dispose();
    });
    await session.start();
    for (final code in sonvellaLanguages) {
      session.changeLocale(code);
      await pumpEventQueue();
      final words = _words(code);
      expect(handler.mediaItem.value?.title, words['world'], reason: code);
      expect(handler.playbackState.value.controls.map((c) => c.label), [
        words['pause'],
        words['nextSound'],
        words['widgetStop'],
      ], reason: code);
    }
  });

  test('the widget picker speaks every language, as the app does', () {
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:supportsRtl="true"'),
    );
    const keys = {
      'widget_small_label': 'widgetPlayer',
      'widget_medium_label': 'widgetMixes',
      'widget_medium_description': 'widgetMixesDetail',
      'widget_quick': 'widgetQuick',
      'widget_sleep': 'timer',
      'widget_empty': 'widgetEmpty',
    };
    for (final code in sonvellaLanguages) {
      final folder = switch (code) {
        'en' => 'values',
        'pt-BR' => 'values-pt',
        'zh-Hant' => 'values-zh',
        'id' => 'values-in',
        _ => 'values-$code',
      };
      final xml = File('$_res/$folder/widget_strings.xml').readAsStringSync();
      final words = _words(code);
      for (final MapEntry(key: name, value: key) in keys.entries) {
        final text = RegExp('name="$name">(.*?)<').firstMatch(xml)![1]!;
        expect(text.replaceAll(r'\', ''), words[key], reason: '$code $name');
      }
    }
  });

  // MINH41-sonvella-04
  test('of two titles sent together the last is sent again', () async {
    final session = ListeningSession(FakeAudio(), MemoryStore())
      ..changeLocale('en');
    final strings = SystemStrings(
      session,
      load: (locale) async => Strings(_words(languageFile(locale))),
    );
    await strings.start();
    final handler = SonvellaMediaTransport(session, strings: strings)..attach();
    final sent = <String?>[];
    final listening = handler.mediaItem.listen((item) => sent.add(item?.title));
    addTearDown(() {
      listening.cancel();
      handler.detach();
      strings.dispose();
      session.dispose();
    });
    await session.start();
    await Future<void>.delayed(
      SonvellaMediaTransport.resendAfter + const Duration(milliseconds: 100),
    );
    sent.clear();
    await session.chooseRain(
      RainEdition.values.firstWhere((r) => r != session.rain),
    );
    await session.listenTo(0);
    await pumpEventQueue();
    final title = _words('en')[session.rain.title];
    expect(sent.last, title);
    final count = sent.length;
    await Future<void>.delayed(
      SonvellaMediaTransport.resendAfter + const Duration(milliseconds: 100),
    );
    expect(sent, hasLength(count + 1));
    expect(sent.last, title);
  });

  // MINH41-sonvella-03
  for (final code in ['vi', 'de', 'ru', 'ar']) {
    for (final scale in [1.0, 1.25, 1.6, 2.0]) {
      testWidgets('playing alone at $scale in $code: whole words', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        final session = sampleSession()..changeLocale(code);
        await session.listenTo(2);
        await boot(
          t,
          size: const Size(360, 780),
          route: '/listen',
          session: session,
        );
        final words = _words(code);
        _expectWholeWords(
          t,
          words['playingAlone']!.replaceAll('{name}', words['ariaTitle']!),
        );
        // UT 29/12: not a column of single words beside the button.
        final alone = t.renderObject<RenderBox>(
          find.text(
            words['playingAlone']!.replaceAll('{name}', words['ariaTitle']!),
          ),
        );
        expect(
          alone.size.width >= 120 ||
              alone.size.width >=
                  alone.getMaxIntrinsicWidth(double.infinity) - 1,
          isTrue,
          reason: '${alone.size.width} px',
        );
        _expectWholeWords(t, words['returnToMix']!);
        _expectWholeWords(t, words['mix']!);
        _expectWholeWords(t, words['reset']!);
        expect(t.takeException(), isNull);
        if (scale == 2 && code == 'vi') {
          await t.ensureVisible(find.text(words['returnToMix']!));
          await settle(t);
          await shot(t, 'alone-vi-2');
        }
      });
    }
  }
}
