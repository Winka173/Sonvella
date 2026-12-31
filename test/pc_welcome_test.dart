import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/ui/welcome.dart';

import '../tool/pc_welcome_test.dart' show bootPcWelcome;
import 'harness.dart' show loadFonts;

/// The first run in a PC window: nothing overflows, the place fills its side,
/// the pages turn from the keyboard.
void main() {
  setUpAll(loadFonts);
  // The words are read anew: a test never waits for the one before.
  setUp(rootBundle.clear);

  Future<void> windows(
    WidgetTester t,
    Size size,
    String locale,
    Future<void> Function() body, [
    VoidCallback? done,
  ]) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    try {
      await bootPcWelcome(t, locale, done);
      // The words are read from a file.
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await t.pump(const Duration(milliseconds: 100));
      }
      await body();
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  final button = find.byKey(const ValueKey('welcome-next'));
  final film = find.byType(WelcomeStory);
  for (final size in const [
    Size(720, 480),
    Size(800, 600),
    Size(1280, 720),
    Size(1920, 1080),
    Size(520, 720),
  ]) {
    for (final locale in const ['en', 'de', 'ar']) {
      testWidgets('fits ${size.width} $locale', (t) async {
        await windows(t, size, locale, () async {
          Offset? place;
          for (var i = 0; i < 4; i++) {
            expect(t.takeException(), isNull, reason: 'page $i');
            expect(button.hitTestable(), findsOneWidget, reason: 'page $i');
            if (size.width >= 800) {
              final room = t.getRect(film), at = t.getRect(button);
              expect(room.width, greaterThan(size.width * .5));
              expect(room.height, greaterThan(size.height * .9));
              expect(room.overlaps(at), isFalse);
              expect(at.topLeft, place ??= at.topLeft, reason: 'page $i');
            }
            await t.sendKeyEvent(LogicalKeyboardKey.pageDown);
            await t.pump(const Duration(milliseconds: 600));
            await t.pump(const Duration(milliseconds: 600));
          }
        });
      });
    }
  }

  testWidgets('turns and leaves from the keyboard', (t) async {
    var left = 0;
    await windows(t, const Size(1280, 720), 'en', () async {
      Future<void> press(LogicalKeyboardKey key) async {
        await t.sendKeyEvent(key);
        await t.pump(const Duration(milliseconds: 600));
      }

      for (var i = 0; i < 5; i++) {
        await press(LogicalKeyboardKey.arrowRight);
      }
      expect(left, 0);
      await press(LogicalKeyboardKey.enter);
      expect(left, 1);
      await press(LogicalKeyboardKey.escape);
      expect(left, 2);
    }, () => left++);
  });
}
