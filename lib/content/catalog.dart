import 'dart:convert';
import 'dart:typed_data';

const contentAppVersion = String.fromEnvironment(
  'FLUTTER_BUILD_NAME',
  defaultValue: '0.1.0',
);
const maxCatalogBytes = 32 * 1024 * 1024;
const maxAudioBytes = 32 * 1024 * 1024;

/// Long beds and music ship as lossless stereo 16-bit FLAC and are streamed
/// from the pack file, so they may be larger than an in-memory WAV.
const maxFlacBytes = 512 * 1024 * 1024;
final _hashPattern = RegExp(r'^[a-f0-9]{64}$');
final _idPattern = RegExp(r'^[a-z0-9][a-z0-9._-]{0,79}$');
final _familyPattern = RegExp(r'^[a-z][a-z-]{0,39}$');

bool isContentHash(String value) => _hashPattern.hasMatch(value);

final _artPattern = RegExp(
  r'^(?:[a-z][a-z0-9.-]{0,39}|assets/art/[a-z0-9_]{1,60}\.(?:webp|png))$',
);

/// The optional `art` of a pack or track row: a picture slot id or a bundled
/// `assets/art/` path. Older catalogs have none, and an unreadable value is
/// ignored rather than failing the catalog: the picture is decoration.
String? optionalArt(Object? value) =>
    value is String && _artPattern.hasMatch(value) ? value : null;

Map<String, dynamic> _object(Object? value) {
  if (value is! Map<String, dynamic>) throw const FormatException();
  return value;
}

String _text(Object? value, [int limit = 160]) {
  if (value is! String || value.trim().isEmpty || value.length > limit) {
    throw const FormatException();
  }
  return value;
}

String _hash(Object? value) {
  final hash = _text(value, 64);
  if (!isContentHash(hash)) throw const FormatException();
  return hash;
}

bool _compatible(String minimum) {
  final pattern = RegExp(r'^\d{1,6}\.\d{1,6}\.\d{1,6}$');
  if (!pattern.hasMatch(minimum)) return false;
  final current = contentAppVersion.split('.').map(int.parse).toList();
  final target = minimum.split('.').map(int.parse).toList();
  for (var i = 0; i < current.length; i++) {
    if (current[i] != target[i]) return current[i] > target[i];
  }
  return true;
}

class ContentPack {
  const ContentPack(
    this.id,
    this.nativeId,
    this.title,
    this.bytes,
    this.dependencies,
    this.productId,
    this.basePlanId, {
    this.art,
    this.titles = const {},
    this.family,
  });

  final String id, nativeId, title;
  final int bytes;
  final List<String> dependencies;
  final String? productId, basePlanId;

  /// The pack's picture, shown for its tracks that name none.
  final String? art;

  /// Localized titles by language code (`en`, `vi`); [title] is the fallback.
  final Map<String, String> titles;

  /// The library family (`natural`, `cozy`, `music`…) used to group packs.
  final String? family;

  bool get premium => productId != null;

  String titleIn(String language) => titles[language] ?? title;
}

Map<String, String> _titles(Object? value) {
  if (value is! Map) return const {};
  return Map.unmodifiable({
    for (final entry in value.entries)
      if (entry.key is String &&
          entry.value is String &&
          (entry.value as String).trim().isNotEmpty &&
          (entry.value as String).length <= 160)
        entry.key as String: entry.value as String,
  });
}

class ContentCatalog {
  ContentCatalog._(this.version, this.packs, this.assets);

  final int version;
  final Map<String, ContentPack> packs;
  final List<DownloadAsset> assets;

  bool extendsCatalog(ContentCatalog installed) {
    if (version <= installed.version) return false;
    final newAssets = {for (final asset in assets) asset.id: asset};
    for (final asset in installed.assets) {
      final replacement = newAssets[asset.id];
      if (replacement == null ||
          replacement.hash != asset.hash ||
          replacement.version != asset.version ||
          replacement.pack != asset.pack) {
        return false;
      }
    }
    for (final entry in installed.packs.entries) {
      final old = entry.value;
      final next = packs[entry.key];
      if (next == null ||
          next.nativeId != old.nativeId ||
          next.bytes != old.bytes ||
          next.productId != old.productId ||
          next.basePlanId != old.basePlanId ||
          next.dependencies.join(',') != old.dependencies.join(',')) {
        return false;
      }
    }
    return true;
  }

  static ContentCatalog parse(Uint8List bytes, String platform, bool debug) {
    if (bytes.length > maxCatalogBytes) throw const FormatException();
    final data = _object(jsonDecode(utf8.decode(bytes)));
    final version = data['version'];
    final packRows = data['packs'];
    final assetRows = data['assets'];
    if (data['schema'] != 2 ||
        (data['mode'] != 'store' &&
            !(debug && data['mode'] == 'development')) ||
        version is! int ||
        version < 1 ||
        !_compatible(_text(data['minAppVersion'])) ||
        packRows is! List ||
        packRows.length > 200 ||
        assetRows is! List ||
        assetRows.length > 20000) {
      throw const FormatException('Incompatible content catalog');
    }
    final packs = <String, ContentPack>{};
    final nativeIds = <String>{};
    // Windows folders carry the pack's own id, as Play does.
    final nativePattern = platform == 'android' || platform == 'windows'
        ? RegExp(r'^[a-z][a-z0-9_]{0,49}$')
        // Apple asset pack IDs from tools/audio/content_release.py use
        // hyphens (sonvella-nature-rain); rejecting them hid every download
        // and the subscription on iPhone, iPad and Mac (build 12).
        : RegExp(r'^[a-z][a-z0-9.-]{0,79}$');
    for (final value in packRows) {
      final row = _object(value);
      final id = _text(row['id'], 80);
      final native = _text(row[platform], 80);
      final size = row['bytes'];
      final dependencies = row['dependencies'];
      if (!_idPattern.hasMatch(id) ||
          !nativePattern.hasMatch(native) ||
          packs.containsKey(id) ||
          !nativeIds.add(native) ||
          size is! int ||
          size < 1 ||
          dependencies is! List) {
        throw const FormatException('Invalid pack mapping');
      }
      packs[id] = ContentPack(
        id,
        native,
        _text(row['title']),
        size,
        List.unmodifiable(dependencies.map((id) => _text(id, 80))),
        row['productId'] == null ? null : _text(row['productId'], 100),
        row['basePlanId'] == null ? null : _text(row['basePlanId'], 63),
        art: optionalArt(row['art']),
        titles: _titles(row['titles']),
        family:
            row['family'] is String && _familyPattern.hasMatch(row['family'])
            ? row['family'] as String
            : null,
      );
    }
    final catalog = ContentCatalog._(
      version,
      Map.unmodifiable(packs),
      List.unmodifiable(
        assetRows.map((row) => DownloadAsset.parse(_object(row))),
      ),
    );
    final ids = <String>{};
    final sizes = <String, int>{};
    final hashes = <String>{};
    for (final asset in catalog.assets) {
      if (!ids.add(asset.id) ||
          !hashes.add(asset.hash) ||
          !packs.containsKey(asset.pack)) {
        throw const FormatException('Invalid asset reference');
      }
      sizes.update(
        asset.pack,
        (size) => size + asset.bytes,
        ifAbsent: () => asset.bytes,
      );
    }
    for (final pack in packs.values) {
      if (sizes[pack.id] != pack.bytes) {
        throw const FormatException('Invalid pack size');
      }
      final chain = catalog.requiredPacks(pack.id);
      if (chain.any(
        (dependency) =>
            dependency.productId != null &&
            dependency.productId != pack.productId,
      )) {
        throw const FormatException('Incompatible pack entitlements');
      }
    }
    return catalog;
  }

  List<ContentPack> requiredPacks(String id) {
    final result = <ContentPack>[];
    final visiting = <String>{};
    final visited = <String>{};
    void visit(String key) {
      if (visited.contains(key)) return;
      final pack = packs[key];
      if (pack == null || !visiting.add(key)) {
        throw const FormatException('Invalid pack dependencies');
      }
      for (final dependency in pack.dependencies) {
        visit(dependency);
      }
      visiting.remove(key);
      visited.add(key);
      result.add(pack);
    }

    visit(id);
    return result;
  }
}

class DownloadAsset {
  const DownloadAsset._({
    required this.id,
    required this.hash,
    required this.bytes,
    required this.sampleRate,
    required this.frames,
    required this.category,
    required this.title,
    required this.author,
    required this.credit,
    required this.license,
    required this.source,
    required this.pack,
    required this.version,
    this.codec = 'pcm_s16le',
    this.role,
    this.art,
  });

  final String id, hash, category, title, author, credit, license, source, pack;
  final int bytes, sampleRate, frames, version;

  /// `pcm_s16le` (WAV, read into memory), or `flac` and `mp3` (streamed from
  /// the file; MP3 on Windows only).
  final String codec;

  /// `loop`, `event` or `track` when the catalog names it.
  final String? role;

  /// The track's own picture; null means the pack's (see [artIn]).
  final String? art;

  bool get flac => codec == 'flac';
  bool get mp3 => codec == 'mp3';
  String get extension => flac
      ? 'flac'
      : mp3
      ? 'mp3'
      : 'wav';
  Duration get duration =>
      Duration(microseconds: frames * 1000000 ~/ sampleRate);

  /// The picture to show for this track: its own, else its pack's.
  String? artIn(ContentCatalog catalog) => art ?? catalog.packs[pack]?.art;
  String get path => 'sonvella/audio/$hash.$extension';

  static DownloadAsset parse(Map<String, dynamic> row) {
    final id = _text(row['id'], 80);
    final size = row['bytes'];
    final rate = row['sampleRate'];
    final frames = row['frames'];
    final version = row['version'];
    final source = Uri.tryParse(_text(row['source'], 1024));
    final codec = row['codec'];
    final flac = codec == 'flac' && row['mime'] == 'audio/flac';
    final mp3 = codec == 'mp3' && row['mime'] == 'audio/mpeg';
    final wav = codec == 'pcm_s16le' && row['mime'] == 'audio/wav';
    if (!_idPattern.hasMatch(id) ||
        size is! int ||
        size < 44 ||
        size > (flac || mp3 ? maxFlacBytes : maxAudioBytes) ||
        rate is! int ||
        !const [44100, 48000].contains(rate) ||
        frames is! int ||
        frames < 1 ||
        (wav && frames > size ~/ 4) ||
        !(flac || mp3 || wav) ||
        row['channels'] != 2 ||
        version is! int ||
        version < 1 ||
        source == null ||
        source.scheme != 'https' ||
        source.host.isEmpty) {
      throw const FormatException('Unsupported distribution profile');
    }
    return DownloadAsset._(
      id: id,
      hash: _hash(row['sha256']),
      bytes: size,
      sampleRate: rate,
      frames: frames,
      category: _text(row['category'], 80),
      title: _text(row['title']),
      author: _text(row['author']),
      credit: _text(row['credit'], 1024),
      license: _text(row['license'], 80),
      source: source.toString(),
      pack: _text(row['pack'], 80),
      version: version,
      codec: codec as String,
      role: const {'loop', 'event', 'track'}.contains(row['role'])
          ? row['role'] as String
          : null,
      art: optionalArt(row['art']),
    );
  }

  /// The FLAC STREAMINFO in the first 42 bytes must describe exactly the
  /// catalog's stereo 16-bit audio: rate, channels, depth and frame count.
  bool readableFlacHeader(Uint8List head) {
    if (head.length < 42 ||
        head[0] != 0x66 ||
        head[1] != 0x4c ||
        head[2] != 0x61 ||
        head[3] != 0x43 ||
        head[4] & 0x7f != 0 ||
        head[5] != 0 ||
        head[6] != 0 ||
        head[7] != 34) {
      return false;
    }
    final data = ByteData.sublistView(head, 18, 26);
    final high = data.getUint32(0);
    final low = data.getUint32(4);
    final rate = high >> 12;
    final channels = ((high >> 9) & 0x7) + 1;
    final bits = ((high >> 4) & 0x1f) + 1;
    final total = (high & 0xf) * 0x100000000 + low;
    return rate == sampleRate && channels == 2 && bits == 16 && total == frames;
  }

  /// Exact bytes read into memory: the WAV structure or FLAC header matches.
  bool readable(Uint8List bytes) =>
      bytes.length == this.bytes &&
      (flac
          ? readableFlacHeader(bytes)
          // The SHA-256 vouches for an MP3; its header carries no length.
          : mp3 || readableWav(bytes));

  bool readableWav(Uint8List bytes) {
    if (bytes.length != this.bytes) return false;
    final data = ByteData.sublistView(bytes);
    int u32(int offset) => data.getUint32(offset, Endian.little);
    int u16(int offset) => data.getUint16(offset, Endian.little);
    bool matches(int start, String text) => List.generate(
      4,
      (i) => bytes[start + i] == text.codeUnitAt(i),
    ).every((value) => value);
    if (!matches(0, 'RIFF') ||
        !matches(8, 'WAVE') ||
        u32(4) + 8 != bytes.length) {
      return false;
    }
    var format = false;
    var sound = false;
    for (var p = 12; p <= bytes.length - 8;) {
      final length = u32(p + 4);
      final next = p + 8 + length + (length & 1);
      if (next > bytes.length) return false;
      if (matches(p, 'fmt ')) {
        if (format ||
            length < 16 ||
            u16(p + 8) != 1 ||
            u16(p + 10) != 2 ||
            u32(p + 12) != sampleRate ||
            u16(p + 20) != 4 ||
            u16(p + 22) != 16) {
          return false;
        }
        format = true;
      } else if (matches(p, 'data')) {
        if (sound || !format || length != frames * 4) return false;
        sound = true;
      }
      p = next;
    }
    return format && sound;
  }
}
