import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/design.dart';

import 'harness.dart';

/// Reads a TrueType `cmap` and answers whether a code point has a glyph.
class Cmap {
  Cmap(Uint8List bytes) : _d = ByteData.sublistView(bytes) {
    final tables = _d.getUint16(4);
    int? cmap;
    for (var i = 0; i < tables; i++) {
      final r = 12 + i * 16;
      if (String.fromCharCodes(bytes.sublist(r, r + 4)) == 'cmap') {
        cmap = _d.getUint32(r + 8);
      }
    }
    if (cmap == null) throw StateError('no cmap table');
    final count = _d.getUint16(cmap + 2);
    int? format4, format12;
    for (var i = 0; i < count; i++) {
      final r = cmap + 4 + i * 8;
      final platform = _d.getUint16(r), encoding = _d.getUint16(r + 2);
      final at = cmap + _d.getUint32(r + 4);
      final format = _d.getUint16(at);
      final unicode = platform == 0 || (platform == 3 && encoding != 0);
      if (!unicode) continue;
      if (format == 12) format12 ??= at;
      if (format == 4) format4 ??= at;
    }
    _format12 = format12;
    _format4 = format4;
    if (format12 == null && format4 == null) {
      throw StateError('no Unicode cmap subtable');
    }
  }

  final ByteData _d;
  int? _format12, _format4;

  bool covers(int rune) {
    if (_format12 != null) {
      final at = _format12!;
      final groups = _d.getUint32(at + 12);
      for (var i = 0; i < groups; i++) {
        final g = at + 16 + i * 12;
        final start = _d.getUint32(g), end = _d.getUint32(g + 4);
        if (rune >= start && rune <= end) {
          return _d.getUint32(g + 8) + (rune - start) != 0;
        }
      }
      return false;
    }
    if (rune > 0xffff) return false;
    final at = _format4!;
    final segments = _d.getUint16(at + 6) ~/ 2;
    final ends = at + 14;
    final starts = ends + segments * 2 + 2;
    final deltas = starts + segments * 2;
    final ranges = deltas + segments * 2;
    for (var i = 0; i < segments; i++) {
      final end = _d.getUint16(ends + i * 2);
      if (rune > end) continue;
      final start = _d.getUint16(starts + i * 2);
      if (rune < start) return false;
      final delta = _d.getInt16(deltas + i * 2);
      final rangeAt = ranges + i * 2;
      final range = _d.getUint16(rangeAt);
      if (range == 0) return (rune + delta) & 0xffff != 0;
      final glyph = _d.getUint16(rangeAt + range + (rune - start) * 2);
      return glyph != 0 && (glyph + delta) & 0xffff != 0;
    }
    return false;
  }
}

const pangram =
    'Thức khuya nghe mưa rơi, gió thổi qua rặng tre; '
    'đàn dương cầm ngân nhẹ — ẳẵặỡợữựỷỹ';

/// Every precomposed Vietnamese letter: twelve vowels in both cases, each
/// bare and with the five tone marks, and đ / Đ (146 letters).
const vietnamese =
    'aàáãảạăằắẵẳặâầấẫẩậeèéẽẻẹêềếễểệiìíĩỉị'
    'oòóõỏọôồốỗổộơờớỡởợuùúũủụưừứữửựyỳýỹỷỵ'
    'AÀÁÃẢẠĂẰẮẴẲẶÂẦẤẪẨẬEÈÉẼẺẸÊỀẾỄỂỆIÌÍĨỈỊ'
    'OÒÓÕỎỌÔỒỐỖỔỘƠỜỚỠỞỢUÙÚŨỦỤƯỪỨỮỬỰYỲÝỸỶỴ'
    'đĐ';

/// Languages written in Latin script, whose every string the bundled faces
/// must draw (file names `<code>.json` and `rituals_<code>.json`).
const latinLanguages = [
  'en', 'vi', 'de', 'es', 'fil', 'fr', 'id', 'it', 'ms', 'nl', 'pl', //
  'pt-BR', 'tr',
];

const faces = {
  'Be Vietnam Pro': [
    'assets/fonts/BeVietnamPro-Regular.ttf',
    'assets/fonts/BeVietnamPro-Medium.ttf',
    'assets/fonts/BeVietnamPro-SemiBold.ttf',
  ],
  'Spectral': [
    'assets/fonts/Spectral-Light.ttf',
    'assets/fonts/Spectral-Regular.ttf',
  ],
};

void main() {
  setUpAll(loadFonts);

  for (final MapEntry(key: family, value: files) in faces.entries) {
    for (final file in files) {
      test('$file covers Vietnamese, the pangram and every UI string', () {
        final cmap = Cmap(File(file).readAsBytesSync());
        final letters = vietnamese.runes.toSet();
        expect(letters, hasLength(146));
        final missing = [
          for (final r in letters)
            if (!cmap.covers(r)) String.fromCharCode(r),
        ];
        expect(missing, isEmpty, reason: '$family lacks Vietnamese letters');
        final text = StringBuffer(pangram);
        // The bundled faces draw the Latin-script languages; Arabic, Bengali,
        // Cyrillic, Devanagari, CJK, Thai and Urdu text falls back to the
        // platform's own fonts, as in every Flutter app.
        for (final f in Directory('assets/l10n').listSync().where(
          (f) => latinLanguages.any(
            (code) => f.uri.pathSegments.last.endsWith('$code.json'),
          ),
        )) {
          final strings = jsonDecode(File(f.path).readAsStringSync()) as Map;
          strings.values.forEach(text.write);
        }
        final absent = {
          for (final r in text.toString().runes)
            if (r > 0x20 && !cmap.covers(r)) String.fromCharCode(r),
        };
        expect(absent, isEmpty, reason: '$family has no glyph for $absent');
      });
    }
  }

  testWidgets('the pangram renders in both faces', (tester) async {
    tester.view.physicalSize = const Size(900, 420);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepaintBoundary(
        key: const ValueKey('sample'),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: makeTheme(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(pangram, style: display(34)),
                  const SizedBox(height: 20),
                  Text(pangram, style: display(22)),
                  const SizedBox(height: 20),
                  for (final w in [
                    FontWeight.w400,
                    FontWeight.w500,
                    FontWeight.w600,
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        pangram,
                        style: TextStyle(fontSize: 17, fontWeight: w),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final boundary = tester.renderObject(
      find.byKey(const ValueKey('sample')),
    ) as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      shotsDir.createSync(recursive: true);
      File('${shotsDir.path}/fonts-pangram.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
    });
    final face = tester.widget<Text>(find.text(pangram).first).style!;
    expect(face.fontFamily, serif);
  });
}
