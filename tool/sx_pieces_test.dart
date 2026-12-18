// Renders isolated high-res (4x) real Flutter UI highlight pieces for SX4
// store pictures — no pixel crops from screenshots, no changes under lib/.
//
//   $env:FLUTTER_ROOT='C:\src\sdks\flutter-3.50.1'
//   $env:SHOTS_DIR='C:\Users\Winka\Projects\Handy-Suite\store-shots-sx\pieces\sonvella'
//   C:\src\sdks\flutter-3.50.1\bin\flutter.bat test --no-pub tool/sx_pieces_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/design.dart' hide settle;
import 'package:sonvella/rain_edition.dart';
import 'package:sonvella/scene/art.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/strings.dart';
import 'package:sonvella/ui/common.dart';
import 'package:sonvella/ui/strands.dart';

import '../test/harness.dart';

const double _ratio = 4.0;
const _cardBg = Color(0xff141822);
const _chipBg = Color(0xff1e2332);

Directory _outDir() =>
    Directory(Platform.environment['SHOTS_DIR'] ?? 'build/sx-pieces')
      ..createSync(recursive: true);

Future<void> _saveBoundary(
  WidgetTester tester,
  RenderRepaintBoundary render,
  String name,
) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });
  await tester.pump(const Duration(milliseconds: 16));
  await tester.runAsync(() async {
    final image = await render.toImage(pixelRatio: _ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('${_outDir().path}/$name.png')
        .writeAsBytesSync(bytes!.buffer.asUint8List());
    image.dispose();
  });
}

Future<Map<String, dynamic>> _loadRituals(String lang) async {
  final en = jsonDecode(
    await rootBundle.loadString('assets/l10n/rituals_en.json'),
  ) as Map<String, dynamic>;
  if (lang == 'en') return en;
  final loc = jsonDecode(
    await rootBundle.loadString('assets/l10n/rituals_$lang.json'),
  ) as Map<String, dynamic>;
  return {...en, ...loc};
}

Widget _cardShell({required Widget child, EdgeInsets? padding}) => Material(
      color: _cardBg,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(20),
        child: child,
      ),
    );

Future<void> _pumpPiece(
  WidgetTester tester,
  String lang,
  double logicalWidth,
  Widget Function(BuildContext context) builder,
  String name, {
  List<String> artAssets = const [],
}) async {
  final pieceKey = GlobalKey();
  tester.view.physicalSize = Size(logicalWidth + 80, 1200);
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: makeTheme(),
      locale: localeOf(lang),
      supportedLocales: [for (final l in sonvellaLanguages) localeOf(l)],
      localizationsDelegates: const [
        Strings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Material(
        type: MaterialType.transparency,
        child: Center(
          child: RepaintBoundary(
            key: pieceKey,
            child: SizedBox(
              width: logicalWidth,
              child: Builder(
                builder: (context) => Localizations.of<Strings>(context, Strings) == null
                    ? const SizedBox.shrink()
                    : builder(context),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  for (var i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump();
    final ctx = pieceKey.currentContext;
    if (ctx != null && Localizations.of<Strings>(ctx, Strings) != null) {
      break;
    }
  }

  await tester.runAsync(() async {
    await ArtShelf.instance.load(rootBundle);
    final ctx = pieceKey.currentContext!;
    for (final a in {artPath, ariaArtPath, ...artAssets}) {
      try {
        await precacheImage(AssetImage(a), ctx);
      } catch (_) {}
    }
  });
  await settle(tester);
  expect(tester.takeException(), isNull, reason: name);

  final render =
      pieceKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await _saveBoundary(tester, render, name);
}

Widget _chip(String label, {bool selected = false, Color accent = paper}) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? const Color(0xff262c3d) : _chipBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selected ? accent.withValues(alpha: .72) : line,
          width: selected ? 1.2 : 1.0,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: sans,
          fontSize: 13,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? paper : soft,
        ),
      ),
    );

void main() {
  setUpAll(() async {
    await loadFonts();
  });

  setUp(resetForTest);

  for (final lang in ['en', 'vi']) {
    testWidgets('sx pieces $lang', (tester) async {
      addTearDown(tester.view.reset);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      final rituals = await tester.runAsync(() => _loadRituals(lang));
      final r = rituals!;
      final session = ListeningSession(FakeAudio(), MemoryStore());
      session.changeGain(0, 0.77);
      session.changeGain(1, 0.46);
      session.changeGain(2, 0.34);

      final worldArt = ArtShelf.instance.resolve(ArtSlot.world);
      final ariaArt = ArtShelf.instance.resolve(ArtSlot.piano);
      final terraceArt = ArtShelf.instance.resolve(ArtSlot.rainTerrace);
      final focusArt = ArtShelf.instance.resolve(ArtSlot.ritualFocus);
      const stormArt = 'assets/art/pack_nature_thunder_storm.webp';

      // 1. Observatory hero player card (Slide 1)
      await _pumpPiece(
        tester,
        lang,
        344,
        (context) => _cardShell(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        colors: [
                          amber.withValues(alpha: .70),
                          mint.withValues(alpha: .45),
                          const Color(0xff9cc4ea).withValues(alpha: .65),
                          amber.withValues(alpha: .70),
                        ],
                      ),
                    ),
                    child: Cover(worldArt, size: 78),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tr(context, 'kindSoundscape'),
                          style: const TextStyle(
                            fontFamily: sans,
                            fontSize: 11.5,
                            color: amber,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(context, 'world'),
                          style: display(22),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tr(context, 'instruments'),
                          style: const TextStyle(
                            fontFamily: sans,
                            fontSize: 12.5,
                            color: soft,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: paper,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.play_arrow_rounded,
                            color: background,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            tr(context, 'listen'),
                            style: const TextStyle(
                              fontFamily: sans,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: background,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: _chipBg,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.favorite_rounded,
                      color: amber,
                      size: 19,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        '$lang-observatory-card',
        artAssets: [worldArt.path],
      );

      // 2. Real StrandMixer widget (Slide 2)
      await _pumpPiece(
        tester,
        lang,
        356,
        (context) => _cardShell(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr(context, 'mix'), style: display(21)),
                  Text(
                    tr(context, 'reset'),
                    style: const TextStyle(
                      fontFamily: sans,
                      fontSize: 12,
                      color: soft,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              StrandMixer(session),
            ],
          ),
        ),
        '$lang-strand-mixer',
      );

      // 3. Collection rows with real circular art (Slide 3 on light moonlight paper)
      Widget libRow(
        ArtChoice art,
        String title,
        String detail, {
        bool active = false,
      }) =>
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(
              children: [
                Cover(art, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: sans,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: paper,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: sans,
                          fontSize: 12,
                          color: soft,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: active ? paper : _chipBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.play_arrow_rounded,
                    size: 18,
                    color: active ? background : paper,
                  ),
                ),
              ],
            ),
          );

      await _pumpPiece(
        tester,
        lang,
        344,
        (context) => _cardShell(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr(context, 'collectionTitle'), style: display(21)),
                  const Text(
                    '4 / 4',
                    style: TextStyle(
                      fontFamily: sans,
                      fontSize: 12.5,
                      color: soft,
                      fontFeatures: figures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              libRow(
                worldArt,
                tr(context, 'world'),
                tr(context, 'instruments'),
                active: true,
              ),
              const Divider(color: line, height: 1),
              libRow(
                ariaArt,
                tr(context, 'ariaTitle'),
                tr(context, 'ariaCredits'),
              ),
              const Divider(color: line, height: 1),
              libRow(
                terraceArt,
                tr(context, RainEdition.terrace.title),
                tr(context, RainEdition.terrace.detail),
              ),
            ],
          ),
        ),
        '$lang-library-card',
        artAssets: [worldArt.path, ariaArt.path, terraceArt.path],
      );

      // 4. Focus Ritual card (Slide 4)
      await _pumpPiece(
        tester,
        lang,
        344,
        (context) => _cardShell(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _chip(r['focus'] as String, selected: true, accent: amber),
                  const SizedBox(width: 8),
                  _chip(r['breathe'] as String),
                  const SizedBox(width: 8),
                  _chip(r['journey'] as String),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r['focusTitle'] as String, style: display(23)),
                        const SizedBox(height: 6),
                        Text(
                          r['focusIntro'] as String,
                          style: const TextStyle(
                            fontFamily: sans,
                            fontSize: 12.5,
                            color: soft,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Cover(focusArt, size: 68),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final seg in [
                    (25, amber),
                    (5, mint),
                    (25, amber),
                    (5, mint),
                    (25, amber),
                    (5, mint),
                    (25, amber),
                    (15, const Color(0xff9cc4ea)),
                  ])
                    Expanded(
                      flex: seg.$1,
                      child: Container(
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: seg.$2,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    (r['minutes'] as String).replaceAll('{n}', '0'),
                    style: const TextStyle(
                      fontFamily: sans,
                      fontSize: 11.5,
                      color: soft,
                      fontFeatures: figures,
                    ),
                  ),
                  Text(
                    (r['minutes'] as String).replaceAll('{n}', '130'),
                    style: const TextStyle(
                      fontFamily: sans,
                      fontSize: 11.5,
                      color: soft,
                      fontFeatures: figures,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: paper,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.play_arrow_rounded,
                        size: 18,
                        color: background,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        r['startFocus'] as String,
                        style: const TextStyle(
                          fontFamily: sans,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: background,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        '$lang-ritual-card',
        artAssets: [focusArt.path],
      );

      // 5. Sleep timer card (Slide 5)
      await _pumpPiece(
        tester,
        lang,
        344,
        (context) {
          String minLabel(int m) => tr(context, 'min').replaceAll('{n}', '$m');
          String secLabel(int s) =>
              tr(context, 'secondsShort').replaceAll('{n}', '$s');
          return _cardShell(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.bedtime_outlined,
                      color: amber,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Text(tr(context, 'timer'), style: display(24)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  tr(context, 'timerInfoFade').replaceAll('{fade}', minLabel(1)),
                  style: const TextStyle(
                    fontFamily: sans,
                    fontSize: 12.5,
                    color: soft,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _chip(minLabel(15)),
                    _chip(minLabel(30), selected: true, accent: amber),
                    _chip(minLabel(45)),
                    _chip(minLabel(60)),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    _chip(secLabel(20)),
                    const SizedBox(width: 8),
                    _chip(minLabel(1), selected: true, accent: mint),
                    const SizedBox(width: 8),
                    _chip(minLabel(3)),
                  ],
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: paper,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      tr(context, 'setTimer'),
                      style: const TextStyle(
                        fontFamily: sans,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: background,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        '$lang-sleep-timer',
      );

      // 6. Rain surfaces & storm mix card (Slide 6)
      await _pumpPiece(
        tester,
        lang,
        344,
        (context) => _cardShell(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr(context, 'rainEdition'), style: display(21)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip(tr(context, RainEdition.rainfall.title)),
                  _chip(
                    tr(context, RainEdition.terrace.title),
                    selected: true,
                    accent: const Color(0xff9cc4ea),
                  ),
                  _chip(tr(context, RainEdition.window.title)),
                  _chip(tr(context, RainEdition.roof.title)),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: line, height: 1),
              const SizedBox(height: 14),
              Row(
                children: [
                  ClipOval(
                    child: Image.asset(
                      stormArt,
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Cover(worldArt, size: 50),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                tr(context, 'natureBeforeStorm'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: sans,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  color: paper,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: mint.withValues(alpha: .7),
                                ),
                              ),
                              child: Text(
                                tr(context, 'contentFree'),
                                style: const TextStyle(
                                  fontFamily: sans,
                                  fontSize: 11,
                                  color: mint,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          tr(context, 'natureBeforeStormDetail'),
                          style: const TextStyle(
                            fontFamily: sans,
                            fontSize: 12,
                            color: soft,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        '$lang-rain-editions',
        artAssets: [stormArt, worldArt.path],
      );
    });
  }
}
