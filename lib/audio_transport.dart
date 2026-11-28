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
    this.canPlay,
    this.art,
  });
  final String id, hash, title, author;
  final Uint8List bytes;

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
