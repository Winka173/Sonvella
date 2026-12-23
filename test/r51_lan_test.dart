import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/strands.dart';

import 'harness.dart';

/// Round 51 of the user test (docs/user-test/r51-sonvella-lan.md).
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  // LAN51-sonvella-01: a journey plays and ends while the player is closed.
  testWidgets('a level changed and put back out of sight is drawn as it is', (
    t,
  ) async {
    late AnimationController drift;
    Future<void> show(double value, {required bool seen}) => t.pumpWidget(
      MaterialApp(
        home: Material(
          child: TickerMode(
            enabled: seen,
            child: Strand(
              label: 'Rain',
              value: value,
              color: Colors.white,
              drift: drift,
              offset: 0,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    drift = AnimationController(vsync: t, duration: const Duration(seconds: 7));
    addTearDown(drift.dispose);
    await show(.77, seen: true);
    await show(.77, seen: false);
    await show(.3, seen: false);
    await t.pump(const Duration(seconds: 1));
    await show(.77, seen: false);
    await show(.77, seen: true);
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 2));
    expect(drawnStrandLevel(t.state(find.byType(Strand))), .77);
  });

  // LAN51-sonvella-02.
  testWidgets('a long German title is never smaller than the line under it', (
    t,
  ) async {
    t.platformDispatcher
      ..textScaleFactorTestValue = 2
      ..localesTestValue = const [Locale('de')]
      ..localeTestValue = const Locale('de');
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await boot(t, size: const Size(411, 914), route: '/library');
    await settle(t);
    final title = find.textContaining('Regenobserv');
    await t.scrollUntilVisible(
      title,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(t);
    double size(RenderParagraph p) =>
        p.textScaler.scale(p.text.style!.fontSize!);
    final column = find.ancestor(
      of: title.first,
      matching: find.byType(Column),
    );
    final lines = t.renderObjectList<RenderParagraph>(
      find.descendant(of: column.first, matching: find.byType(RichText)),
    );
    expect(lines.length, greaterThan(1));
    expect(size(lines.first), greaterThan(size(lines.elementAt(1))));
  });
}
