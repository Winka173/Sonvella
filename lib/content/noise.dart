import 'package:flutter/services.dart';

import '../audio_transport.dart';
import '../downloaded_layers.dart';

/// White, pink and brown noise in the app itself: they start at once, offline
/// and free, on every platform. Cut from the store library's own recordings
/// (`tools/audio/noise_shelf.py`).
///
/// Each behaves like a downloaded recording (it plays alone, joins the mixer
/// and is kept in mixes and favourites by its id), without a pack.
enum NoiseColor {
  white('noise-white', 'noiseWhite', 'pack.noise-white'),
  pink('noise-pink', 'noisePink', 'pack.noise-pink'),
  brown('noise-brown', 'noiseBrown', 'pack.noise-brown');

  const NoiseColor(this.id, this.titleKey, this.art);

  final String id;
  final String titleKey;

  /// The painting's slot, shared with the pack of the same colour.
  final String art;

  String get detailKey => '${titleKey}Detail';
  String get file => 'assets/audio/noise_$name.flac';

  static NoiseColor? byId(String? id) =>
      values.where((noise) => noise.id == id).firstOrNull;

  Future<DownloadedTrack> load([AssetBundle? bundle]) async {
    final data = await (bundle ?? rootBundle).load(file);
    return DownloadedTrack(
      id,
      id,
      id,
      'SFX Jar',
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      extension: 'flac',
      art: art,
    );
  }
}

/// Finds the noise in the app, and asks the store (where there is one) about
/// everything else.
class BuiltInSounds implements DownloadResolver, SiblingResolver {
  BuiltInSounds([this.store]);
  final DownloadResolver? store;

  @override
  Future<DownloadLookup> lookup(String id) async {
    final noise = NoiseColor.byId(id);
    if (noise != null) {
      return DownloadLookup(
        DownloadAvailability.ready,
        track: await noise.load(),
      );
    }
    return await store?.lookup(id) ??
        const DownloadLookup(DownloadAvailability.unknown);
  }

  @override
  String? title(String id) => store?.title(id);

  @override
  List<String> after(String id) {
    final noise = NoiseColor.byId(id);
    if (noise != null) {
      return [
        for (var i = 1; i < NoiseColor.values.length; i++)
          NoiseColor.values[(noise.index + i) % NoiseColor.values.length].id,
      ];
    }
    return switch (store) {
      final SiblingResolver store => store.after(id),
      _ => const [],
    };
  }
}
