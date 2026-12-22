import 'dart:typed_data';

import 'rain_edition.dart';

const layerFiles = ['rain_glass', 'mountain_air', 'goldberg_aria'];

class SoundLoadFailure implements Exception {
  const SoundLoadFailure(this.cause);
  final Object cause;
  @override
  String toString() => 'Sound load failed: $cause';
}

class OutputDeviceFailure implements Exception {
  const OutputDeviceFailure(this.cause);
  final Object cause;
  @override
  String toString() => 'Audio output failed: $cause';
}

/// A call or another app holds the sound, so it cannot start yet. The backend
/// calls `interruptionEnded` as soon as it can, unless it is paused first.
class AudioHeld implements Exception {
  const AudioHeld();
}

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

  /// Loads [track] as an extra looping mixer layer keyed by its id, silent
  /// until [setDownloadLayer]. Loading the same recording again does nothing.
  /// Call after [resume]; [close] drops every extra layer.
  Future<void> attachDownloadLayer(DownloadedTrack track);
  void setDownloadLayer(String id, double gain);

  /// Stops the layer and releases its source, so its pack file is closed.
  Future<void> detachDownloadLayer(String id);
}

abstract interface class AudioBackend {
  /// [interrupted] runs when the sound must stop: `temporary` for a call or a
  /// recording, otherwise for good (another player, headphones unplugged).
  /// [interruptionEnded] runs when a temporary loss is over.
  /// Throws [AudioHeld] when the sound has to wait for a call to end.
  Future<void> resume(
    void Function({bool temporary}) interrupted, [
    void Function()? interruptionEnded,
  ]);

  /// [keepFocus] stops the sound but stays in line for the audio focus: once
  /// it is given up, the system never says that a call has ended. Pausing
  /// again without it lets the focus go.
  Future<void> pause({bool keepFocus = false});
  void setLayer(int index, double gain);
  void setMaster(double gain);
  void setSheltered(bool sheltered);
  Future<void> useRain(RainEdition edition);
  Duration position(int index);
  Duration duration(int index);
  void seek(int index, Duration position);
  Future<void> close();
}
