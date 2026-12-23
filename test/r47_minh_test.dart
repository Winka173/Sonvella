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

  // MINH47-sonvella-01.
  testWidgets('a finger that rests on a strand and then scrolls leaves its '
      'level alone; a drag still sets it', (tester) async {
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
    final finger = await tester.startGesture(
      Offset(box.right - 20, box.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 6; i++) {
      await finger.moveBy(const Offset(0, -15));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await finger.up();
    await settle(tester);
    expect(session.gains[1], closeTo(.28, .001));

    await tester.ensureVisible(strand);
    await settle(tester);
    final now = tester.getRect(strand);
    final drag = await tester.startGesture(
      Offset(now.left + 60, now.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 200));
    for (var i = 0; i < 10; i++) {
      await drag.moveBy(const Offset(20, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await drag.up();
    await settle(tester);
    expect(session.gains[1], greaterThan(.5));
  });
}
