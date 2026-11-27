import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/mix_code.dart';
import 'package:sonvella/rain_edition.dart';

void main() {
  test('versioned mix code round trips different layer levels', () {
    const levels = [.78, 0.0, 1.0];
    final code = MixCode.encode(levels);
    expect(MixCode.decode('  $code\n'), levels);
    final legacy = MixCode.decodeSettings(code);
    expect(legacy.rain, isNull);
    expect(legacy.sheltered, isNull);
  });

  test('mix code retains the chosen recording and listening perspective', () {
    const levels = [.4, .2, .1];
    final mix = MixCode.decodeSettings(
      MixCode.encode(levels, rain: RainEdition.roof, sheltered: false),
    );
    expect(mix.levels, levels);
    expect(mix.rain, RainEdition.roof);
    expect(mix.sheltered, false);
  });

  test('mix decoder rejects unknown assets, malformed payloads and extreme levels', () {
    String payload(Map<String, Object> gains) =>
        'SV1.${base64UrlEncode(utf8.encode(jsonEncode({'world': 'rain-observatory', 'gains': gains}))).replaceAll('=', '')}';
    for (final code in [
      'SV2.ABC',
      'SV1.!',
      'SV1.${'A' * 1024}',
      payload({
        'private/path.wav': 1,
        'mountain_air': .5,
        'sidereal_hours': .6,
      }),
      payload({'rain_glass': -1, 'mountain_air': .5, 'sidereal_hours': .6}),
    ]) {
      expect(() => MixCode.decode(code), throwsFormatException);
    }
  });
}
