import 'dart:typed_data';

import 'rain_edition.dart';

const layerFiles = ['rain_glass', 'mountain_air', 'goldberg_aria'];

class DownloadedTrack {
  const DownloadedTrack(
    this.id,
    this.hash,
    this.title,
    this.author,
    this.bytes, {
    this.path,
    this.extension = 'wav',
    this.canPlay,
    this.art,
  }) : assert(bytes != null || path != null);
  final String id, hash, title, author;

  /// Verified bytes in memory, or null when [path] streams the pack file.
  final Uint8List? bytes;

  /// The verified pack file, decoded while it plays (long FLAC beds and music).
  final String? path;

  /// `wav` or `flac`, so the decoder sees the right name for in-memory bytes.
  final String extension;

  /// The catalog picture (slot id or bundled path) shown while it plays.
  final String? art;
  final Future<bool> Function()? canPlay;
}

abstract interface class DownloadedAudioBackend implements AudioBackend {
  Future<void> useDownloadedTrack(DownloadedTrack track);
}

abstract interface class AudioBackend {
  Future<void> resume(void Function() interrupted);
  Future<void> pause();
  void setLayer(int index, double gain);
  void setMaster(double gain);
  void setSheltered(bool sheltered);
  Future<void> useRain(RainEdition edition);
  Duration position(int index);
  Duration duration(int index);
  void seek(int index, Duration position);
  Future<void> close();
}
