import 'dart:convert';

import 'downloaded_layers.dart';
import 'rain_edition.dart';

// SV1 serializes stable mixer slots, including the historical name of the music slot.
const _slots = ['rain_glass', 'mountain_air', 'sidereal_hours'];

/// Mix codes store only settings. They contain no media, file paths or account data.
/// Downloaded layers travel as catalog ids and levels; older readers ignore them.
class MixCode {
  static const _prefix = 'SV1.';
  static const maxLength = 1024;

  static String encode(
    List<double> levels, {
    RainEdition? rain,
    bool? sheltered,
    List<MixDownload> downloads = const [],
  }) {
    if (levels.length != _slots.length ||
        levels.any((level) => !level.isFinite || level < 0 || level > 1)) {
      throw const FormatException('Invalid levels');
    }
    final payload = jsonEncode({
      'world': 'rain-observatory',
      'gains': {for (var i = 0; i < levels.length; i++) _slots[i]: levels[i]},
      'rain': ?rain?.asset,
      'sheltered': ?sheltered,
      if (downloads.isNotEmpty)
        'downloads': downloads.map((d) => d.toJson()).toList(),
    });
    return _prefix + base64UrlEncode(utf8.encode(payload)).replaceAll('=', '');
  }

  static List<double> decode(String value) => decodeSettings(value).levels;

  static ({
    List<double> levels,
    RainEdition? rain,
    bool? sheltered,
    List<MixDownload> downloads,
  })
  decodeSettings(String value) {
    final code = value.trim();
    if (code.length > maxLength || !code.startsWith(_prefix)) {
      throw const FormatException('Unsupported mix code');
    }
    final payload = code.substring(_prefix.length);
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(payload)) {
      throw const FormatException('Malformed mix code');
    }
    final data = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(payload))),
    );
    if (data is! Map<String, dynamic> ||
        data['world'] != 'rain-observatory' ||
        data['gains'] is! Map<String, dynamic>) {
      throw const FormatException('Unavailable soundscape');
    }
    final gains = data['gains'] as Map<String, dynamic>;
    if (gains.length != _slots.length) {
      throw const FormatException('Unexpected audio layers');
    }
    final levels = _slots.map((slot) {
      final gain = gains[slot];
      if (gain is! num || !gain.isFinite || gain < 0 || gain > 1) {
        throw const FormatException('Invalid audio level');
      }
      return gain.toDouble();
    }).toList();
    final rain = RainEdition.fromAsset(data['rain']);
    final sheltered = data['sheltered'];
    if ((data.containsKey('rain') && rain == null) ||
        (data.containsKey('sheltered') && sheltered is! bool)) {
      throw const FormatException('Unavailable rain settings');
    }
    return (
      levels: levels,
      rain: rain,
      sheltered: sheltered as bool?,
      downloads: MixDownload.parseList(data['downloads']),
    );
  }
}
