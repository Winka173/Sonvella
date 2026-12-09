import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/content/catalog.dart';
import 'package:sonvella/design.dart' show artPath, ariaArtPath;
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/scene/art.dart';
import 'package:sonvella/scene/scene_view.dart';
import 'package:sonvella/scene/sleep_moon.dart';
import 'package:sonvella/session.dart';

import 'harness.dart';

const _phone = Size(390, 844);
const _desktop = Size(1280, 800);

Uint8List _catalog({Object? packArt, Object? trackArt}) {
  final data = {
    'schema': 2,
    'mode': 'development',
    'version': 1,
    'minAppVersion': '0.1.0',
    'packs': [
      {
        'id': 'harbour',
        'title': 'Harbour at night',
        'bytes': 1044,
        'android': 'rain_harbour',
        'apple': 'sonvella.rain.harbour',
        'dependencies': <String>[],
        'art': ?packArt,
      },
    ],
    'assets': [
      {
        'id': 'harbour_rain',
        'pack': 'harbour',
        'title': 'Rain on the quay',
        'category': 'Nature',
        'sha256': 'a' * 64,
        'version': 1,
        'bytes': 1044,
        'sampleRate': 48000,
        'frames': 250,
        'codec': 'pcm_s16le',
        'mime': 'audio/wav',
        'channels': 2,
        'source': 'https://example.com/harbour',
        'author': 'Field recordist',
        'credit': 'Field recordist',
        'license': 'CC0-1.0',
        'art': ?trackArt,
      },
    ],
  };
  return Uint8List.fromList(utf8.encode(jsonEncode(data)));
}

/// A session on a clock the test moves, so the sleep timer is real time.
class _Clock {
  DateTime now = DateTime.utc(2026, 11, 28, 22);
}

ListeningSession _session(_Clock clock) =>
    ListeningSession(FakeAudio(), MemoryStore(), now: () => clock.now);

void main() {
  group('art lookup', () {
    tearDown(() => ArtShelf.instance.debugBundled = null);

    test('every recording, ritual and stage has its own path', () {
      final paths = ArtSlot.values.map((s) => s.path).toSet();
      expect(paths, hasLength(ArtSlot.values.length));
      expect(ArtSlot.values.where((s) => s.planned), hasLength(13));
      expect(
        RainEdition.values.map(ArtSlot.forRain).toSet(),
        hasLength(RainEdition.values.length),
      );
      expect(ArtSlot.journeyStages, hasLength(3));
      for (final slot in ArtSlot.values) {
        expect([artPath, ariaArtPath], contains(slot.fallback));
        expect(ArtSlot.byId(slot.id), slot);
      }
    });

    test('a missing file falls back to the shipped painting', () {
      ArtShelf.instance.debugBundled = {artPath, ariaArtPath};
      final shelf = ArtShelf.instance;
      expect(shelf.resolve(ArtSlot.rainWindow), (path: artPath, crop: .67));
      expect(shelf.resolve(ArtSlot.wind), (path: artPath, crop: -.66));
      expect(shelf.resolve(ArtSlot.ritualFocus), (
        path: ariaArtPath,
        crop: .66,
      ));
      expect(shelf.resolve(ArtSlot.piano).path, ariaArtPath);
      // Before the manifest is read, nothing planned is assumed to exist.
      ArtShelf.instance.debugBundled = null;
      expect(shelf.resolve(ArtSlot.rainRoof).path, artPath);
    });

    test('a delivered file is used, centred', () {
      ArtShelf.instance.debugBundled = {
        artPath,
        ariaArtPath,
        ArtSlot.rainWindow.path,
      };
      final shelf = ArtShelf.instance;
      expect(shelf.resolve(ArtSlot.rainWindow), (
        path: 'assets/art/rain_window.webp',
        crop: 0.0,
      ));
      expect(shelf.resolve(ArtSlot.rainGutter).path, artPath);
    });

    test('catalog art: slot id, bundled path, or the fallback', () {
      ArtShelf.instance.debugBundled = {
        artPath,
        ariaArtPath,
        'assets/art/harbour.webp',
        ArtSlot.rainWindow.path,
      };
      final shelf = ArtShelf.instance;
      expect(
        shelf.resolveCatalog('rain.window', ArtSlot.rainOutdoor).path,
        ArtSlot.rainWindow.path,
      );
      expect(
        shelf.resolveCatalog('assets/art/harbour.webp', ArtSlot.rainOutdoor),
        (path: 'assets/art/harbour.webp', crop: 0.0),
      );
      expect(
        shelf.resolveCatalog('assets/art/absent.webp', ArtSlot.rainOutdoor),
        shelf.resolve(ArtSlot.rainOutdoor),
      );
      expect(
        shelf.resolveCatalog(null, ArtSlot.wind),
        shelf.resolve(ArtSlot.wind),
      );
    });

    test(
      'every scene slot is registered, and a registered file matches its hash',
      () {
        final rows =
            (jsonDecode(
                  File('assets/registry/scene_art.json').readAsStringSync(),
                ) as Map<String, dynamic>)['assets']
                as List;
        final planned = {
          for (final slot in ArtSlot.values.where((s) => s.planned))
            slot.id: slot.path,
        };
        expect({for (final r in rows) r['slot']: r['file']}, planned);
        for (final r in rows) {
          final file = File(r['file'] as String);
          if (r['status'] == 'planned') {
            // Not drawn yet: the lookup falls back to the shared pictures.
            expect(r['sha256'], isNull);
          } else {
            // Drawn: a candidate until the owner releases it (D30, 29/11:
            // every artwork row is now delivered).
            expect(r['status'], isIn(['candidate', 'delivered']));
            expect(file.existsSync(), isTrue, reason: '${r['file']}');
            expect(
              sha256.convert(file.readAsBytesSync()).toString(),
              r['sha256'],
              reason: '${r['file']}',
            );
          }
        }
      },
    );
  });

  group('catalog art field', () {
    test('parsed on packs and tracks; the track wins', () {
      final catalog = ContentCatalog.parse(
        _catalog(packArt: 'assets/art/harbour.webp', trackArt: 'rain.window'),
        'android',
        true,
      );
      expect(catalog.packs['harbour']!.art, 'assets/art/harbour.webp');
      expect(catalog.assets.single.art, 'rain.window');
      expect(catalog.assets.single.artIn(catalog), 'rain.window');
    });

    test('a track without art takes its pack\'s', () {
      final catalog = ContentCatalog.parse(
        _catalog(packArt: 'rain.roof'),
        'android',
        true,
      );
      expect(catalog.assets.single.art, isNull);
      expect(catalog.assets.single.artIn(catalog), 'rain.roof');
    });

    test('old catalogs without art still load', () {
      final catalog = ContentCatalog.parse(_catalog(), 'android', true);
      expect(catalog.packs['harbour']!.art, isNull);
      expect(catalog.assets.single.artIn(catalog), isNull);
    });

    test('an unreadable value is ignored, not fatal', () {
      for (final bad in [
        42,
        '../secret.webp',
        'https://example.com/a.webp',
        'assets/art/x.gif',
      ]) {
        final catalog = ContentCatalog.parse(
          _catalog(packArt: bad, trackArt: bad),
          'android',
          true,
        );
        expect(catalog.assets.single.artIn(catalog), isNull, reason: '$bad');
      }
    });
  });

  group('moon phase', () {
    test('wanes with the share of time left', () {
      const length = Duration(minutes: 30);
      expect(sleepPhaseOf(length, length), (lit: 1.0, dim: 0.0, stars: 1.0));
      expect(
        sleepPhaseOf(const Duration(minutes: 15), length).lit,
        closeTo(.54, 1e-9),
      );
      expect(
        sleepPhaseOf(const Duration(minutes: 3), length).lit,
        closeTo(.172, 1e-9),
      );
      expect(sleepPhaseOf(Duration.zero, length).lit, crescent);
      expect(sleepPhaseOf(Duration.zero, Duration.zero), fullMoon);
    });

    test('dims gently, then with the audio fade', () {
      const length = Duration(minutes: 10);
      expect(
        sleepPhaseOf(const Duration(minutes: 5), length).dim,
        closeTo(.1, 1e-9),
      );
      // The last 20 s are the session's audio fade.
      expect(
        sleepPhaseOf(const Duration(seconds: 10), length).dim,
        closeTo(.2 * (1 - 10 / 600) + .15, 1e-9),
      );
      expect(sleepPhaseOf(Duration.zero, length).dim, closeTo(.5, 1e-9));
    });

    test('reads the session timer; cancelling restores the full moon', () {
      final clock = _Clock();
      final session = _session(clock);
      expect(sleepPhaseFor(session), fullMoon);
      session.setSleep(const Duration(minutes: 20));
      expect(sleepPhaseFor(session).lit, 1);
      clock.now = clock.now.add(const Duration(minutes: 10));
      session.checkSleep();
      expect(sleepPhaseFor(session).lit, closeTo(.54, 1e-9));
      session.setSleep(null);
      expect(sleepPhaseFor(session), fullMoon);
      expect(session.sleepLength, isNull);
      session.dispose();
    });

    test('the shadow covers the right limb as the moon wanes', () {
      final disc = Rect.fromCircle(center: Offset.zero, radius: 100);
      final gibbous = moonShadow(disc, .8);
      expect(gibbous.contains(const Offset(95, 0)), isTrue);
      expect(gibbous.contains(const Offset(40, 0)), isFalse);
      final thin = moonShadow(disc, .1);
      expect(thin.contains(const Offset(-60, 0)), isTrue);
      expect(thin.contains(const Offset(-95, 0)), isFalse);
    });
  });

  group('effects on the stage', () {
    setUpAll(loadFonts);
    setUp(resetForTest);

    Future<ListeningSession> open(
      WidgetTester tester,
      _Clock clock, {
      bool reduce = false,
      Size size = _phone,
      String route = '/listen',
      String lang = 'en',
    }) async {
      final session = _session(clock);
      if (lang != 'en') session.changeLocale(lang);
      await boot(
        tester,
        size: size,
        route: route,
        session: session,
        reduceMotion: reduce,
      );
      return session;
    }

    Future<void> close(WidgetTester tester, ListeningSession s) async {
      s.setSleep(null);
      await s.pause();
      await settle(tester);
      await tester.pumpWidget(const SizedBox());
      await settle(tester);
    }

    Future<void> sleepHalfway(
      WidgetTester tester,
      ListeningSession s,
      _Clock c,
    ) async {
      s.setSleep(const Duration(minutes: 30));
      await settle(tester);
      c.now = c.now.add(const Duration(minutes: 15));
      s.checkSleep();
      await settle(tester);
    }

    AnimationController drift(WidgetTester tester) =>
        tester
                .widget<MatrixTransition>(
                  find
                      .descendant(
                        of: find.byType(ScenePicture),
                        matching: find.byType(MatrixTransition),
                      )
                      .first,
                )
                .animation
            as AnimationController;

    double overlayOpacity(WidgetTester tester) => tester
        .widget<AnimatedOpacity>(
          find
              .descendant(
                of: find.byType(SceneOverlay),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;

    Duration fade(WidgetTester tester) => tester
        .widget<AnimatedSwitcher>(
          find
              .descendant(
                of: find.byType(ScenePicture),
                matching: find.byType(AnimatedSwitcher),
              )
              .first,
        )
        .duration;

    testWidgets('all three effects run with motion', (tester) async {
      final clock = _Clock();
      final s = await open(tester, clock);
      unawaited(s.listenTo(0));
      await settle(tester);
      await sleepHalfway(tester, s, clock);
      expect(drift(tester).isAnimating, isTrue);
      expect(overlayOpacity(tester), 1);
      expect(fade(tester), crossfade);
      final shade = tester.widget<MoonShade>(find.byType(MoonShade).first);
      expect(shade.phase.value.lit, closeTo(.54, .01));
      final dim = tester.widget<SleepDim>(find.byType(SleepDim));
      expect(dim.phase.value.dim, closeTo(.1, .01));
      // The overlay is off at zero.
      s.changeGain(0, 0);
      s.changeGain(1, 0);
      s.changeGain(2, 0);
      await settle(tester);
      expect(overlayOpacity(tester), 0);
      await close(tester, s);
    });

    testWidgets('reduced motion disables all three effects', (tester) async {
      final clock = _Clock();
      final s = await open(tester, clock, reduce: true);
      unawaited(s.listenTo(0));
      await settle(tester);
      await sleepHalfway(tester, s, clock);
      expect(drift(tester).isAnimating, isFalse);
      expect(drift(tester).value, 0);
      expect(overlayOpacity(tester), 0);
      expect(fade(tester), const Duration(milliseconds: 1));
      final shade = tester.widget<MoonShade>(find.byType(MoonShade).first);
      expect(shade.phase.value, fullMoon);
      final dim = tester.widget<SleepDim>(find.byType(SleepDim));
      expect(dim.phase.value, fullMoon);
      await close(tester, s);
    });

    testWidgets('pauses while the app is hidden', (tester) async {
      final clock = _Clock();
      final s = await open(tester, clock);
      unawaited(s.listenTo(0));
      await settle(tester);
      expect(drift(tester).isAnimating, isTrue);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(drift(tester).isAnimating, isFalse);
      expect(overlayOpacity(tester), 0);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await settle(tester);
      expect(drift(tester).isAnimating, isTrue);
      await close(tester, s);
    });

    for (final lang in ['en', 'vi']) {
      for (final size in [_phone, _desktop]) {
        final w = size.width.round();
        testWidgets('scene shots, $lang $w', (tester) async {
          final clock = _Clock();
          final s = await open(tester, clock, size: size, lang: lang);
          await s.chooseRain(RainEdition.window);
          unawaited(s.listenTo(0));
          await settle(tester);
          await shot(tester, 'rain-window-$lang-$w');
          unawaited(s.listenTo(1));
          await settle(tester);
          await shot(tester, 'wind-mist-$lang-$w');
          unawaited(s.listenTo(0));
          await settle(tester);
          s.setSleep(const Duration(minutes: 30));
          await settle(tester);
          await shot(tester, 'moon-100-$lang-$w');
          clock.now = clock.now.add(const Duration(minutes: 15));
          s.checkSleep();
          await settle(tester);
          await shot(tester, 'moon-50-$lang-$w');
          clock.now = clock.now.add(const Duration(minutes: 12));
          s.checkSleep();
          await settle(tester);
          await shot(tester, 'moon-10-$lang-$w');
          await close(tester, s);

          final r = await open(
            tester,
            clock,
            size: size,
            lang: lang,
            route: '/rituals',
          );
          await shot(tester, 'rituals-$lang-$w');
          await close(tester, r);
        });
      }
    }

    testWidgets('gif frames: crossfade, window drops, wind mist', (
      tester,
    ) async {
      final clock = _Clock();
      final s = await open(tester, clock);
      unawaited(s.listenTo(0));
      await settle(tester);
      Future<void> film(String name, int frames, Duration step) async {
        Directory('${shotsDir.path}/gif/$name').createSync(recursive: true);
        for (var i = 0; i < frames; i++) {
          await tester.pump(step);
          await shot(tester, 'gif/$name/${i.toString().padLeft(3, '0')}');
        }
      }

      unawaited(s.chooseRain(RainEdition.window));
      await tester.pump();
      await film('crossfade', 14, const Duration(milliseconds: 70));
      await settle(tester);
      await film('window', 24, const Duration(milliseconds: 80));
      unawaited(s.listenTo(1));
      await settle(tester);
      await film('wind', 24, const Duration(milliseconds: 120));
      await close(tester, s);
    });
  });
}
