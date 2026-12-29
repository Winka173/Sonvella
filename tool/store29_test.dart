/// The Play pictures' screens of 29/12, English and Vietnamese (STORE_LOCALES=ja,ko
/// for others, STORE29_FORM=tablet or pc for the wide screens; every word on them is the app's own):
///   FLUTTER_ROOT=C:/src/sdks/flutter-3.50.1 STORE29_DIR=<dir> \
///     flutter test --no-pub tool/store29_test.dart
/// Writes `<dir>/<lang>-*.png` (1080 x 2340), which Handy-Suite's
/// tooling/store-shots/sx8_content_2912.py lays out.
library;

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/design.dart' show scriptFallback;
import 'package:sonvella/session.dart';
import 'package:sonvella/ui/bed_clock.dart';
import 'package:sonvella/ui/shelves.dart';

import '../test/download_layers_test.dart' show LayerAudio;
import '../test/harness.dart';
import '../test/scenes_shelf_test.dart' show ScenePacks, sceneDelivery, warm;

final _env = Platform.environment;

/// Windows' faces stand in for the phone's Arabic, Indic, Thai and Han ones.
Future<void> _faces() async {
  const faces = {
    'Segoe UI': ['segoeui.ttf', 'segoeuib.ttf'],
    'Nirmala UI': ['Nirmala.ttc'],
    'Leelawadee UI': ['LeelawUI.ttf', 'LeelaUIb.ttf'],
    'Yu Gothic UI': ['YuGothM.ttc', 'YuGothB.ttc'],
    'Malgun Gothic': ['malgun.ttf', 'malgunbd.ttf'],
    'Microsoft JhengHei UI': ['msjh.ttc', 'msjhbd.ttc'],
  };
  for (final MapEntry(key: family, value: files) in faces.entries) {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('C:/Windows/Fonts/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// Han shapes follow the language, as on a phone set to it.
List<String> _fallback(String code) => [
  'Segoe UI',
  'Nirmala UI',
  'Leelawadee UI',
  ...switch (code) {
    'ko' => ['Malgun Gothic', 'Yu Gothic UI', 'Microsoft JhengHei UI'],
    'zh' ||
    'zh-Hant' => ['Microsoft JhengHei UI', 'Yu Gothic UI', 'Malgun Gothic'],
    _ => ['Yu Gothic UI', 'Microsoft JhengHei UI', 'Malgun Gothic'],
  },
];

/// `STORE29_FORM`: phone (default), tablet or pc, the wide ones in a folder.
final _form = _env['STORE29_FORM'] ?? 'phone';
final _size = switch (_form) {
  'tablet' => const Size(1024, 768),
  'pc' => const Size(1080, 675),
  _ => const Size(360, 780),
};
final _top = switch (_form) {
  'tablet' => 22.0,
  'pc' => 0.0,
  _ => 26.0,
};
final _folder =
    '${_env['STORE29_DIR'] ?? 'build/store29'}${_form == 'phone' ? '' : '/$_form'}';

/// Every scene's recordings downloaded and playable.
class _Packs extends ScenePacks {
  @override
  Future<String?> path(String pack, String path, int bytes) async => '/$path';
}

void main() {
  setUpAll(() async {
    await loadFonts();
    await _faces();
  });
  setUp(resetForTest);

  for (final code in (_env['STORE_LOCALES'] ?? 'en,vi').split(',')) {
    Future<ListeningSession> open(WidgetTester t, String route) async {
      scriptFallback = _fallback(code);
      if (_form == 'pc') {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      }
      t.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        const BasicMessageChannel<Object?>(
          'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
          StandardMessageCodec(),
        ),
        (_) async => <Object?>[null],
      );
      final packs = _Packs()
        ..premium = true
        ..ready.addAll([
          'free_cozy_1',
          'free_cozy_2',
          'cozy_library',
          'cozy_fireplace',
          'worlds_medieval_2',
          'worlds_cyberpunk',
          'cozy_transportation',
          'nature_rain',
          'nature_thunder_storm',
          'worlds_science_fiction',
        ]);
      final session = ListeningSession(LayerAudio(), MemoryStore())
        ..changeLocale(code);
      await boot(
        t,
        size: _size,
        route: route,
        session: session,
        // Windows has no downloadable packs.
        content: _form == 'pc' ? null : sceneDelivery(packs),
      );
      t.view.devicePixelRatio = 3;
      t.view.physicalSize = _size * 3;
      t.view.padding = FakeViewPadding(top: _top * 3);
      addTearDown(t.view.reset);
      await warm(t);
      return session;
    }

    Future<void> snap(WidgetTester t, String name) async {
      for (var i = 0; i < 4; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await settle(t);
      }
      void repaint(RenderObject o) {
        o.markNeedsPaint();
        o.visitChildren(repaint);
      }

      debugDisableShadows = false;
      repaint(t.binding.renderViews.single);
      await t.pump();
      final boundary = t.renderObject(
        find.byKey(const ValueKey('app')),
      ) as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await boundary.toImage(
          pixelRatio: _form == 'phone' ? 3 : 2,
        );
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('$_folder/$code-$name.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(data!.buffer.asUint8List());
      });
      debugDisableShadows = true;
      repaint(t.binding.renderViews.single);
      await t.pump();
    }

    Future<void> end(WidgetTester t, ListeningSession session) async {
      debugDefaultTargetPlatformOverride = null;
      session.setSleep(null);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    }

    testWidgets('store29 $code stage', (t) async {
      final session = await open(t, '/listen');
      await session.start();
      session.changeGain(2, .34);
      await snap(t, 'stage');
      for (final (name, dy) in [('mix', -330.0), ('mix-low', -420.0)]) {
        await t.drag(find.byType(SingleChildScrollView).last, Offset(0, dy));
        await snap(t, name);
      }
      await end(t, session);
    });

    if (_form != 'pc')
      testWidgets('store29 $code library', (t) async {
        final session = await open(t, '/library');
        await snap(t, 'library');
        await t.ensureVisible(find.byKey(const ValueKey('all-scenes')));
        await t.pump();
        await t.tap(find.byKey(const ValueKey('all-scenes')));
        await snap(t, 'scenes');
        await end(t, session);
      });

    for (final id in [if (_form != 'pc') 'attic_rain']) {
      testWidgets('store29 $code $id', (t) async {
        final session = await open(t, '/library');
        await t.ensureVisible(find.byKey(const ValueKey('all-scenes')));
        await t.pump();
        await t.tap(find.byKey(const ValueKey('all-scenes')));
        await settle(t);
        final card = find.byKey(ValueKey('scene-$id'));
        await t.scrollUntilVisible(
          card,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await t.ensureVisible(card);
        await settle(t);
        await t.tap(card);
        await settle(t);
        final play = find.byKey(const ValueKey('scene-play'));
        if (play.evaluate().isNotEmpty) await t.tap(play);
        await snap(t, 'scene-$id');
        await end(t, session);
      });
    }

    testWidgets('store29 $code clock', (t) async {
      final session = await open(t, '/library');
      await session.start();
      session.setSleep(const Duration(minutes: 30));
      openBedClock(t.element(find.byType(NoiseShelf)), session);
      await snap(t, 'clock');
      await t.tap(find.byKey(const ValueKey('close-clock')));
      await settle(t);
      await end(t, session);
    });

    testWidgets('store29 $code timer', (t) async {
      final session = await open(t, '/listen');
      await session.start();
      await t.tap(
        find
            .byWidgetPredicate(
              (w) =>
                  w is Icon &&
                  (w.icon == Icons.timer_outlined ||
                      w.icon == Icons.timer_rounded),
            )
            .hitTestable()
            .first,
      );
      await settle(t);
      session.setSleep(const Duration(minutes: 45));
      await snap(t, 'timer');
      await end(t, session);
    });

    testWidgets('store29 $code rituals', (t) async {
      final session = await open(t, '/rituals');
      await snap(t, 'focus');
      for (final (at, name) in const [(1, 'breathe'), (2, 'journey')]) {
        final tabs = find.byWidgetPredicate(
          (w) => '${w.runtimeType}'.startsWith('Segmented<'),
        );
        final r = t.getRect(tabs.first);
        await t.tapAt(Offset(r.left + r.width * (at * 2 + 1) / 6, r.center.dy));
        await snap(t, name);
      }
      await end(t, session);
    });
  }
}
