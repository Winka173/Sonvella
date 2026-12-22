import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/now_playing.dart';
import 'package:sonvella/rituals/rituals_view.dart';
import 'package:sonvella/strings.dart';
import 'package:sonvella/ui/stage.dart';

import 'harness.dart';

const landscape = Size(740, 360);

Future<void> press(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await settle(t);
}

/// The button names a screen reader gets.
Set<String> spoken(WidgetTester t) {
  final labels = <String>{};
  void visit(SemanticsNode node) {
    if (node.label.isNotEmpty) labels.add(node.label);
    if (node.tooltip.isNotEmpty) labels.add(node.tooltip);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(t.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
  return labels;
}

bool focusOn(WidgetTester t, String tooltip) {
  final node = FocusManager.instance.primaryFocus!;
  return !node.skipTraversal &&
      node.rect.size.longestSide < 80 &&
      node.rect.overlaps(t.getRect(find.byTooltip(tooltip)));
}

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  // MINH33-sonvella-01
  for (final size in [landscape, const Size(360, 740), const Size(1280, 800)]) {
    testWidgets('hidden controls take no key and no reader at $size', (
      t,
    ) async {
      final handle = t.ensureSemantics();
      final s = sampleSession();
      await s.start();
      await boot(t, size: size, route: '/listen', session: s);
      final before = (s.rain, s.sheltered, s.gains, s.master);
      await t.tap(find.byTooltip('Hide controls'));
      await settle(t);
      expect(spoken(t), contains('Show controls'));
      expect(spoken(t), isNot(contains('Close player')));
      expect(spoken(t), isNot(contains('Hide controls')));

      // Enter on the bare artwork brings the controls back, nothing else.
      await press(t, LogicalKeyboardKey.enter);
      expect(spoken(t), contains('Close player'));
      expect(focusOn(t, 'Close player'), isTrue);

      // So does Tab; the ring starts on the first control.
      await t.tap(find.byTooltip('Hide controls'));
      await settle(t);
      await press(t, LogicalKeyboardKey.tab);
      expect(spoken(t), contains('Close player'));
      expect(focusOn(t, 'Close player'), isTrue);

      expect(s.playing, isTrue);
      expect((s.rain, s.sheltered, s.gains, s.master).toString(), '$before');
      handle.dispose();
    });
  }

  testWidgets('Hide controls pressed by keyboard leaves no control focused', (
    t,
  ) async {
    final s = sampleSession();
    await s.start();
    await boot(t, size: landscape, route: '/listen', session: s);
    for (var i = 0; i < 6 && !focusOn(t, 'Hide controls'); i++) {
      await press(t, LogicalKeyboardKey.tab);
    }
    expect(focusOn(t, 'Hide controls'), isTrue);
    await press(t, LogicalKeyboardKey.enter);
    expect(FocusManager.instance.primaryFocus!.debugLabel, 'shell keys');
    await press(t, LogicalKeyboardKey.escape);
    expect(find.byTooltip('Close player').hitTestable(), findsOneWidget);
  });

  for (final size in [landscape, const Size(390, 844), const Size(1280, 800)]) {
    testWidgets('every Tab stop of the player is in view at $size', (t) async {
      final s = sampleSession();
      await s.start();
      await boot(t, size: size, route: '/listen', session: s);
      var tops = <double>[];
      for (var i = 0; i < 45; i++) {
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
        final rect = FocusManager.instance.primaryFocus!.rect;
        tops.add(rect.top);
        expect(rect.top, greaterThanOrEqualTo(0), reason: 'stop $i $tops');
        expect(rect.bottom, lessThanOrEqualTo(size.height), reason: 'stop $i');
        if (i > 5 && focusOn(t, 'Close player')) return;
      }
      fail('Tab never came back to Close player');
    });
  }

  // MINH33-sonvella-02
  for (final size in [
    landscape,
    const Size(840, 1000),
    const Size(1280, 800),
  ]) {
    for (final route in ['/library', '/rituals', '/settings']) {
      testWidgets('the rail is spoken on $route at $size', (t) async {
        final handle = t.ensureSemantics();
        await boot(t, size: size, route: route);
        for (final name in ['Library', 'Rituals', 'Settings']) {
          expect(
            find.semantics.byPredicate(
              (n) => n.label == name && n.flagsCollection.isButton,
            ),
            findsOne,
            reason: name,
          );
        }
        handle.dispose();
      });
    }
  }

  // MINH33-sonvella-03
  for (final timer in [false, true]) {
    testWidgets('a finished journey obeys a running timer=$timer', (t) async {
      var now = DateTime.now();
      debugRitualNow = () => now;
      addTearDown(() => debugRitualNow = null);
      final s = sampleSession();
      await boot(t, size: landscape, route: '/rituals', session: s);
      await t.ensureVisible(find.text('Journey'));
      await t.tap(find.text('Journey'));
      await settle(t);
      await t.ensureVisible(find.text('Begin journey'));
      await settle(t);
      await t.tap(find.text('Begin journey'));
      await settle(t);
      expect(s.playing, isTrue);
      if (timer) s.setSleep(const Duration(minutes: 15));
      now = now.add(const Duration(minutes: 10));
      await settle(t);
      expect(s.hasJourneyGains, isFalse);
      expect(s.playing, timer);
      s.setSleep(null);
      await settle(t);
    });
  }

  // MINH33-sonvella-04
  testWidgets('the player opens at its top after it was scrolled', (t) async {
    final s = sampleSession();
    await boot(t, size: landscape, route: '/listen', session: s);
    final last = find.descendant(
      of: find.byType(Stage),
      matching: find.text('Master volume'),
    );
    final position = Scrollable.of(t.element(last.first)).position;
    position.jumpTo(position.maxScrollExtent);
    await settle(t);
    await t.binding.handlePopRoute();
    await settle(t);
    final play = find.byKey(ValueKey('mix-play-${s.mixes.first.name}'));
    await t.ensureVisible(play);
    await settle(t);
    await t.tap(play);
    await settle(t);
    expect(find.byTooltip('Close player').hitTestable(), findsOneWidget);
    expect(position.pixels, 0);
  });

  // MINH33-sonvella-05
  testWidgets('a playing saved mix is called by its name', (t) async {
    final s = sampleSession();
    await boot(t, size: landscape, route: '/library', session: s);
    final mix = s.mixes.first;
    final bar = find.descendant(
      of: find.bySemanticsLabel(RegExp('Open player')),
      matching: find.text(mix.name),
    );
    expect(bar, findsNothing);
    final play = find.byKey(ValueKey('mix-play-${mix.name}'));
    await t.ensureVisible(play);
    await settle(t);
    await t.tap(play);
    await settle(t);
    final title = find.descendant(
      of: find.byType(Stage),
      matching: find.text(mix.name),
    );
    expect(title, findsWidgets);
    final strings = Strings.of(t.element(find.byType(Stage)));
    expect(nowPlaying(s, strings).title, mix.name);
    // A renamed mix keeps up; one that no longer sounds like it does not.
    s.renameMix(mix, 'Quiet flat');
    await settle(t);
    expect(nowPlaying(s, strings).title, 'Quiet flat');
    s.changeGain(0, .11);
    await settle(t);
    expect(nowPlaying(s, strings).title, 'Rain Observatory');
    expect(title, findsNothing);
  });

  // MINH33-sonvella-06
  testWidgets('no switched off download card in the Library', (t) async {
    await boot(t, size: const Size(360, 740), route: '/library');
    expect(find.text('Collections to download'), findsNothing);
    expect(find.text('Downloads & Storage'), findsNothing);
  });

  // MINH33-sonvella-07: the widget picker previews a cell 136 dp wide.
  test('the 2 x 2 widget fits a narrow cell', () {
    final xml = File('android/app/src/main/res/layout/widget_tall.xml')
        .readAsStringSync();
    double of(String id, String attribute) => double.parse(
      RegExp(
        '@\\+id/$id"[^>]*?$attribute="([0-9.]+)[sd]p"',
        dotAll: true,
      ).firstMatch(xml)!.group(1)!,
    );
    const inner = 136 - 28.0;
    expect(
      of('moon', 'layout_width') + of('pill', 'layout_width'),
      lessThanOrEqualTo(inner),
    );
    // "Observatory" in the serif face is about 5.9 em wide.
    expect(of('title', 'textSize') * 5.9, lessThanOrEqualTo(inner));
  });
}
