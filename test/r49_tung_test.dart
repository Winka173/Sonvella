import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/listening.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/ui/focus_ring.dart';

import 'download_layers_test.dart' show LayerAudio;
import 'harness.dart';

class _Bar extends LayerAudio {
  Duration at = const Duration(seconds: 47);
  @override
  Duration position(int index) => at;
  @override
  Duration duration(int index) => const Duration(minutes: 1);
  @override
  void seek(int index, Duration position) => at = position;
}

/// Round 49 of the user test (docs/user-test/r49-sonvella-tung.md).
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  testWidgets('Tab from a fixed header brings the scrolled list back to the '
      'control in focus', (t) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final rows = [for (var i = 0; i < 30; i++) FocusNode()];
    for (final n in rows) {
      addTearDown(n.dispose);
    }
    final close = FocusNode();
    addTearDown(close.dispose);
    await t.pumpWidget(
      MaterialApp(
        builder: (_, child) => FocusRing(child: child!),
        home: Scaffold(
          body: FocusTraversalGroup(
            policy: WidgetOrderTraversalPolicy(),
            child: Column(
              children: [
                TextButton(
                  focusNode: close,
                  onPressed: () {},
                  child: const Text('Close'),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: scroll,
                    child: Column(
                      children: [
                        for (final (i, n) in rows.indexed)
                          SizedBox(
                            height: 60,
                            child: TextButton(
                              focusNode: n,
                              onPressed: () {},
                              child: Text('Row $i'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    scroll.jumpTo(scroll.position.maxScrollExtent);
    close.requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    expect(rows.first.hasFocus, isTrue);
    expect(scroll.offset, 0);
    // The row in focus moves on; the page follows only as far as it must.
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pumpAndSettle();
    expect(scroll.offset, 0);
  });

  // TUNG49-sonvella-02.
  testWidgets('a scroll that starts on the position bar never seeks', (
    tester,
  ) async {
    final session = ListeningSession(_Bar(), MemoryStore());
    await session.listenToRain(RainEdition.terrace);
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/listen',
      session: session,
      reduceMotion: true,
    );
    expect(session.duration, greaterThan(Duration.zero));
    final bar = find.descendant(
      of: find.byType(TrackProgress),
      matching: find.byType(Slider),
    );
    await tester.ensureVisible(bar);
    await settle(tester);
    final before = session.position;
    for (final rest in [0, 60, 160, 700]) {
      await tester.ensureVisible(bar);
      await settle(tester);
      final box = tester.getRect(bar);
      final finger = await tester.startGesture(
        Offset(box.right - 30, box.center.dy),
      );
      await tester.pump(Duration(milliseconds: rest));
      for (var i = 0; i < 8; i++) {
        await finger.moveBy(const Offset(0, -6));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up();
      await settle(tester);
      expect(session.position, before, reason: 'after $rest ms');
    }
    // A tap and a drag still do.
    await tester.ensureVisible(bar);
    await settle(tester);
    var box = tester.getRect(bar);
    await tester.tapAt(Offset(box.left + box.width * .6, box.center.dy));
    await settle(tester);
    double share() =>
        session.position.inMilliseconds / session.duration.inMilliseconds;
    expect(share(), closeTo(.6, .05));
    box = tester.getRect(bar);
    await tester.dragFrom(
      Offset(box.left + box.width * .6, box.center.dy),
      Offset(-box.width * .3, 0),
    );
    await settle(tester);
    expect(share(), closeTo(.3, .08));
  });
}
