import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every painting the living scenes and figures name is in the app, has its
/// movement map, and is listed and approved in the asset registry.
void main() {
  List<Map<String, dynamic>> rows(String name) =>
      ((jsonDecode(File('assets/registry/$name.json').readAsStringSync())
                  as Map)['assets']
              as List)
          .cast();

  test('the upright paintings and the figures are complete', () {
    final tall = [
      for (final f in Directory('assets/art/tall').listSync().whereType<File>())
        f.path.split(RegExp(r'[/\\]')).last.split('.').first,
    ];
    expect(tall, hasLength(27));
    final maps = {for (final row in rows('scene_maps')) row['file']};
    final art = {for (final row in rows('art')) row['file']: row};
    for (final name in tall) {
      expect(File('assets/art/maps/tall_$name.webp').existsSync(), isTrue);
      expect(maps, contains('assets/art/maps/tall_$name.webp'));
      expect(art, contains('assets/art/tall/$name.webp'));
    }
    for (final name in [
      'moon', 'candle', 'flame', 'lotus_outer', 'lotus_inner', //
      'lotus_heart', 'lotus_leaf',
    ]) {
      expect(File('assets/art/$name.webp').existsSync(), isTrue, reason: name);
      expect(art, contains('assets/art/$name.webp'));
    }
    expect([
      for (final row in [...rows('art'), ...rows('scene_maps')])
        if (row['licenseReview'] != 'approved') row['file'],
    ], isEmpty);
  });
}
