import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/controls.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/strings.dart';

import 'download_layers_test.dart' show LayerAudio;
import 'harness.dart';

class _Piece extends LayerAudio {
  Duration at = Duration.zero;
  @override
  Duration position(int index) => at;
  @override
  Duration duration(int index) =>
      loaded ? const Duration(minutes: 5) : Duration.zero;
  bool loaded = true;
  @override
  void seek(int index, Duration position) => at = position;
}

/// Round 52 of the user test (docs/user-test/r52-sonvella-minh.md).
void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  // MINH52-sonvella-01.
  testWidgets('at large text a long German title is as large as the others', (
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
    final p = t.renderObject<RenderParagraph>(
      find.descendant(of: title.first, matching: find.byType(RichText)),
    );
    expect(p.textScaler.scale(10), greaterThanOrEqualTo(17));
    expect(t.takeException(), isNull);
  });

  // MINH52-sonvella-02.
  testWidgets(
    'a paused piece goes on from its place after the app was closed',
    (t) async {
      final audio = _Piece();
      final kept = MemoryStore();
      final session = ListeningSession(audio, kept);
      await session.restore();
      await session.listenTo(2);
      audio.at = const Duration(minutes: 3, seconds: 32);
      await session.pause();
      await session.flush();

      final fresh = _Piece()..loaded = false;
      final again = ListeningSession(fresh, kept);
      await again.restore();
      expect(again.position, const Duration(minutes: 3, seconds: 32));
      // LAN53-sonvella-02: the length is there too, and the bar can be moved.
      expect(again.duration, const Duration(minutes: 5));
      again.seek(const Duration(minutes: 1));
      expect(again.position, const Duration(minutes: 1));
      again.seek(const Duration(minutes: 3, seconds: 32));
      fresh.loaded = true;
      await again.start();
      expect(fresh.at, const Duration(minutes: 3, seconds: 32));
      // Another piece starts at its beginning.
      await again.listenTo(1);
      expect(fresh.at, Duration.zero);
      session.dispose();
      again.dispose();
    },
  );

  // MINH52-sonvella-03.
  testWidgets('Save mix opens ready to type', (t) async {
    final session = sampleSession();
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          Strings.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => modal<bool>(context, SaveSheet(session)),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await settle(t);
    await t.tap(find.text('open'));
    await settle(t);
    expect(t.testTextInput.isVisible, isTrue);
  });
}
