import 'audio_transport.dart';

/// Downloaded recordings that play as mixer layers beside the three built-in
/// strands. A mix stores only each recording's catalog id and level, never
/// audio, a file path or account data, so a mix synced to a device without
/// the pack opens there and shows what is missing.
const maxDownloadLayers = 4;

/// The level a recording joins the mix at.
const downloadLayerLevel = .6;

/// The catalog's logical id rule (`content/catalog.dart`).
final downloadIdPattern = RegExp(r'^[a-z0-9][a-z0-9._-]{0,79}$');

/// Whether a downloaded recording can sound on this device right now.
enum DownloadAvailability {
  /// Not looked up yet (restored or loaded, the store not asked yet).
  pending,
  ready,

  /// Its collection is not downloaded here (or was removed).
  missing,

  /// A premium collection without an active subscription.
  locked,

  /// No longer in the catalog, or this device has no store packs.
  unknown,
}

class MixDownload {
  const MixDownload(this.id, this.level);
  final String id;
  final double level;

  Map<String, Object> toJson() => {'id': id, 'level': level};

  static MixDownload parse(Object? value) {
    if (value is! Map) throw const FormatException();
    final id = value['id'];
    final level = value['level'];
    if (id is! String ||
        !downloadIdPattern.hasMatch(id) ||
        level is! num ||
        !level.isFinite ||
        level < 0 ||
        level > 1) {
      throw const FormatException();
    }
    return MixDownload(id, level.toDouble());
  }

  /// Absent in data written before downloaded layers existed.
  static List<MixDownload> parseList(Object? raw) {
    if (raw == null) return const [];
    if (raw is! List || raw.length > maxDownloadLayers) {
      throw const FormatException();
    }
    final parsed = raw.map(parse).toList();
    if (parsed.map((d) => d.id).toSet().length != parsed.length) {
      throw const FormatException();
    }
    return List.unmodifiable(parsed);
  }

  @override
  bool operator ==(Object other) =>
      other is MixDownload && other.id == id && other.level == level;
  @override
  int get hashCode => Object.hash(id, level);
}

class DownloadLookup {
  const DownloadLookup(this.availability, {this.track, this.title});
  final DownloadAvailability availability;

  /// Set when [availability] is ready: the verified file or bytes.
  final DownloadedTrack? track;
  final String? title;
}

/// Finds a downloaded recording by catalog id; checks the subscription,
/// the pack state, then size, header and SHA-256 before handing it over.
abstract interface class DownloadResolver {
  Future<DownloadLookup> lookup(String id);

  /// The catalog title, known without asking the store.
  String? title(String id);
}

/// Knows which recordings follow one in its collection, for "next" on the
/// lock screen: the others that can play here, in order, wrapping round.
abstract interface class SiblingResolver {
  List<String> after(String id);
}

/// One downloaded recording in the current mix.
class DownloadLayer {
  DownloadLayer(
    this.id,
    this.level, {
    this.availability = DownloadAvailability.pending,
    this.title,
  });
  final String id;
  double level;
  DownloadAvailability availability;
  String? title;

  /// The verified recording while [availability] is ready.
  DownloadedTrack? track;

  bool get ready => availability == DownloadAvailability.ready;
  MixDownload get saved => MixDownload(id, level);
}

/// What adding a recording to the mix did.
enum LayerResult { added, present, full, missing, locked, unknown, failed }

/// The message key that tells the listener what adding a recording did.
String layerResultKey(LayerResult result) => switch (result) {
  LayerResult.added => 'layerAdded',
  LayerResult.present => 'layerPresent',
  LayerResult.full => 'layerFull',
  LayerResult.missing => 'layerNeedsDownload',
  LayerResult.locked => 'layerNeedsPremium',
  LayerResult.unknown || LayerResult.failed => 'contentPlaybackError',
};
