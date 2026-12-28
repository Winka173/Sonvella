import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/scene/art.dart';
import 'package:sonvella/scene/living.dart';
import 'package:sonvella/scene/sleep_moon.dart';

/// The shader compiles, moves while sound plays, and gives the untouched
/// painting back at rest. With `SHOTS_DIR` every place is drawn to a file.
void main() {
  final dir = Platform.environment['SHOTS_DIR'];
  final key = GlobalKey();

  Future<ByteData> shot(WidgetTester tester, [String? name]) async =>
      (await tester.runAsync(() async {
        final box =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await box.toImage(pixelRatio: dir == null ? 1 : 2);
        if (dir != null && name != null) {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/$name.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(png!.buffer.asUint8List());
        }
        return (await image.toByteData())!;
      }))!;

  Future<void> show(
    WidgetTester tester,
    String path,
    ValueListenable<SceneMood> mood, {
    ValueListenable<SleepPhase>? lamp,
    Size size = const Size(390, 560),
    bool still = false,
  }) async {
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(size: size, disableAnimations: still),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox.fromSize(
                size: size,
                child: LivingScene(
                  art: (path: path, crop: 0),
                  mood: mood,
                  lamp: lamp,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      await LivingShader.load();
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> play(WidgetTester tester, double seconds) async {
    for (var i = 0; i < seconds * 30; i++) {
      await tester.pump(const Duration(milliseconds: 34));
    }
  }

  setUp(() => ArtShelf.instance.load(rootBundle));

  testWidgets('a painting lives while sound plays and comes to rest', (
    tester,
  ) async {
    final mood = ValueNotifier(SceneMood.still);
    addTearDown(mood.dispose);
    await show(tester, 'assets/art/rain_observatory.webp', mood);
    expect(LivingShader.program, isNotNull);
    final rest = await shot(tester);
    mood.value = const SceneMood(playing: true, rain: .8, wind: .5);
    await play(tester, 2);
    expect(tester.binding.hasScheduledFrame, isTrue);
    final live = await shot(tester);
    expect(
      listEquals(rest.buffer.asUint8List(), live.buffer.asUint8List()),
      isFalse,
    );
    mood.value = SceneMood.still;
    await play(tester, 5);
    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'no idle frames');
  });

  testWidgets('reduced motion shows the painting and draws no frames', (
    tester,
  ) async {
    final mood = ValueNotifier(const SceneMood(playing: true, rain: 1));
    addTearDown(mood.dispose);
    await show(tester, 'assets/art/rain_observatory.webp', mood, still: true);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  if (dir != null) {
    testWidgets('every place', (tester) async {
      final only = Platform.environment['ONLY'];
      for (final file in [
        if (Directory('assets/art/tall').existsSync())
          ...Directory('assets/art/tall').listSync().whereType<File>(),
        for (final f in Directory('assets/art').listSync().whereType<File>())
          if (RegExp('rain_|scene_|wind_|aria|ritual|journey').hasMatch(f.path))
            f,
      ]) {
        final path = file.path.replaceAll(r'\', '/');
        if (only != null && !RegExp(only).hasMatch(path)) continue;
        final tall = path.contains('/tall/');
        final mood = ValueNotifier(
          const SceneMood(playing: true, rain: .7, wind: .4),
        );
        await show(
          tester,
          path,
          mood,
          size: tall ? const Size(390, 560) : const Size(640, 400),
        );
        // A tenth of a second a step: the CPU draws the shader here.
        for (var i = 0; i < 40; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        final name = path.split('/').last.split('.').first;
        await shot(tester, '${tall ? 'tall_' : ''}$name');
        await tester.pumpWidget(const SizedBox());
        mood.dispose();
      }
    });
  }
}
