import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/ui/strands.dart';

import 'download_layers_test.dart' show LayerAudio;
import 'harness.dart';

/// Round 47 of the user test (docs/user-test/r47-sonvella-minh.md).
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  // MINH47-sonvella-02.
  test('back to the mix brings its own rain back', () async {
    final session = ListeningSession(LayerAudio(), MemoryStore());
    await session.chooseRain(RainEdition.window);
    await session.listenToRain(RainEdition.terrace);
    expect(session.rain, RainEdition.terrace);
    await session.listenToRain(RainEdition.roof);
    session.selectMix();
    await pumpEventQueue();
    expect(session.rain, RainEdition.window);
    expect(session.selectedLayer, isNull);

    // A level touched while it plays: that rain is the mix's from now on.
    await session.listenToRain(RainEdition.terrace);
    session.changeGain(1, .4);
    session.selectMix();
    await pumpEventQueue();
    expect(session.rain, RainEdition.terrace);
    session.dispose();
  });

  test('the mix keeps its rain over a restart too', () async {
    final store = MemoryStore();
    final session = ListeningSession(LayerAudio(), store);
    await session.chooseRain(RainEdition.window);
    await session.listenToRain(RainEdition.terrace);
    await session.flush();
    session.dispose();
    final again = ListeningSession(LayerAudio(), store);
    await again.restore();
    expect(again.rain, RainEdition.terrace);
    await again.listenTo(null);
    expect(again.rain, RainEdition.window);
    again.dispose();
  });

  // MINH47-sonvella-01, LAN48-sonvella-01 and -02.
  for (final rest in [0, 60, 120, 160, 300, 700])
    testWidgets('a finger that rests $rest ms on a strand and then scrolls '
        'changes nothing', (tester) async {
      final session = sampleSession()..changeGain(1, .28);
      await boot(
        tester,
        size: const Size(390, 844),
        route: '/listen',
        session: session,
        reduceMotion: true,
      );
      final strand = find.byType(Strand).at(1);
      await tester.ensureVisible(strand);
      await settle(tester);
      final heard = <double>[];
      session.addListener(() => heard.add(session.gains[1]));
      final box = tester.getRect(strand);
      final finger = await tester.startGesture(
        Offset(box.right - 20, box.center.dy),
      );
      await tester.pump(Duration(milliseconds: rest));
      for (var i = 0; i < 8; i++) {
        await finger.moveBy(const Offset(0, -6));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await finger.up();
      await settle(tester);
      // Not even for a moment: it is heard.
      expect(heard.where((v) => (v - .28).abs() > .001), isEmpty);
      expect(session.gains[1], closeTo(.28, .001));
    });

  testWidgets('a tap, a long press and a drag still set the level', (
    tester,
  ) async {
    final session = sampleSession()..changeGain(1, .28);
    await boot(
      tester,
      size: const Size(390, 844),
      route: '/listen',
      session: session,
      reduceMotion: true,
    );
    final strand = find.byType(Strand).at(1);
    await tester.ensureVisible(strand);
    await settle(tester);
    final box = tester.getRect(strand);
    Offset at(double share) =>
        Offset(box.left + box.width * share, box.center.dy);
    await tester.tapAt(at(.8));
    await settle(tester);
    expect(session.gains[1], closeTo(.8, .05));
    final press = await tester.startGesture(at(.4));
    await tester.pump(const Duration(milliseconds: 600));
    await press.up();
    await settle(tester);
    expect(session.gains[1], closeTo(.4, .05));
    final drag = await tester.startGesture(at(.2));
    await tester.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(Offset(box.width * .05, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await drag.up();
    await settle(tester);
    expect(session.gains[1], closeTo(.65, .08));
  });
}
