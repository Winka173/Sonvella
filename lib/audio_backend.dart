import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'audio_transport.dart';
import 'rain_edition.dart';

/// Turns the platform's reports into "wait" or "stop".
///
/// Android says at the start whether the loss is for a while (a call, a
/// recording) or for good (another player), and gives the focus back only to
/// an app that kept its request. iOS says so at the end, with shouldResume.
/// A platform that never reports the end leaves the sound paused.
class Interruptions {
  Interruptions({required this.ios, required this.lost, required this.back});
  final bool ios;
  final void Function({bool temporary}) lost;
  final void Function() back;

  /// A temporary loss began and has not ended.
  bool get waiting => _waiting;
  bool _waiting = false;

  /// Play was pressed during the loss: iOS then needs no shouldResume.
  bool _asked = false;

  void handle(AudioInterruptionEvent event) {
    if (event.begin) {
      if (!_waiting) _asked = false;
      _waiting = ios || event.type != AudioInterruptionType.unknown;
      lost(temporary: _waiting);
    } else if (_waiting) {
      _waiting = false;
      if (event.type == AudioInterruptionType.unknown && !_asked) {
        lost();
      } else {
        back();
      }
    }
  }

  /// Headphones came off: never start again out loud.
  void unplugged() {
    _waiting = false;
    lost();
  }
}

/// Asks the system for the sound, and waits when a call has it.
///
/// Android turns a request down for the whole call and does not queue it. A
/// request made before the call hears its end, so that one is kept; without
/// one, ask again every [retry]. iOS refuses with an error and may never
/// report the end, so it is asked again too.
class AudioFocus {
  AudioFocus({
    required this.ios,
    required this.interruptions,
    required this.setActive,
    required this.inCall,
    this.retry = const Duration(seconds: 2),
  });
  final bool ios;
  final Interruptions interruptions;
  final Future<bool> Function(bool active) setActive;

  /// The phone rings or a call is on (Android only).
  final Future<bool> Function() inCall;
  final Duration retry;
  Timer? _timer;
  Future<void> _asking = Future.value();

  Future<void> take() async {
    await _settle();
    if (interruptions.waiting && !ios) {
      if (await inCall() && interruptions.waiting) {
        interruptions._asked = true;
        throw const AudioHeld();
      }
      if (interruptions.waiting) {
        // The kept request would answer "granted" without asking the
        // system, so ask again from the start.
        interruptions._waiting = false;
        await setActive(false);
      }
    }
    if (await _ask()) {
      interruptions._waiting = false;
      return;
    }
    interruptions._asked = true;
    _again();
    throw const AudioHeld();
  }

  Future<void> release() async {
    await _settle();
    interruptions._waiting = false;
    await setActive(false);
  }

  Future<void> _settle() {
    _timer?.cancel();
    _timer = null;
    return _asking;
  }

  Future<bool> _ask() async {
    var granted = false;
    try {
      granted = await setActive(true);
    } on PlatformException catch (error) {
      // cannotInterruptOthers and insufficientPriority: a call is on.
      if (!interruptions.waiting &&
          !const {'560557684', '561017449'}.contains(error.code)) {
        rethrow;
      }
    }
    // Android remembers a refused request and would call it granted.
    if (!granted && !ios) await setActive(false);
    return granted;
  }

  void _again() {
    late final Timer timer;
    timer = _timer = Timer(retry, () {
      _asking = () async {
        var granted = false;
        try {
          granted = await _ask();
        } catch (error) {
          debugPrint('Sonvella audio focus: $error');
        }
        if (_timer != timer) return;
        if (!granted) return _again();
        _timer = null;
        interruptions._waiting = false;
        interruptions.back();
      }();
    });
  }
}

class WorldAudio implements DownloadedAudioBackend {
  final _engine = SoLoud.instance;
  final _sources = <AudioSource>[];
  final _voices = <SoundHandle>[];
  final _farBuses = <Bus>[];
  final _events = <StreamSubscription<dynamic>>[];
  AudioSession? _session;
  AudioFocus? _focus;
  bool _audible = false;
  bool _sheltered = false;
  RainEdition _rain = RainEdition.rainfall;
  DownloadedTrack? _downloaded;
  double _rainGain = 0;
  // Downloaded recordings added to the mix, keyed by catalog id.
  final _layerSources = <String, AudioSource>{};
  final _layerVoices = <String, SoundHandle>{};
  final _layerHashes = <String, String>{};
  static const _ramp = Duration(milliseconds: 110);
  static const _perspectiveRamp = Duration(milliseconds: 180);
  static const _rainBlend = Duration(milliseconds: 420);
  static const _detailIndex = 3;
  static const _detail = RainEdition.roofGutter;
  static const _farCutoffs = [2200.0, 1050.0];

  bool get _mobile =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  @override
  Future<void> resume(
    void Function({bool temporary}) interrupted, [
    void Function()? interruptionEnded,
  ]) async {
    if (_mobile && _session == null) {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      final interruptions = Interruptions(
        ios: defaultTargetPlatform == TargetPlatform.iOS,
        lost: interrupted,
        back: () => interruptionEnded?.call(),
      );
      _events.add(session.interruptionEventStream.listen(interruptions.handle));
      _events.add(
        session.becomingNoisyEventStream.listen(
          (_) => interruptions.unplugged(),
        ),
      );
      _focus = AudioFocus(
        ios: interruptions.ios,
        interruptions: interruptions,
        setActive: session.setActive,
        inCall: () async => const [
          AndroidAudioHardwareMode.ringtone,
          AndroidAudioHardwareMode.inCall,
        ].contains(await AndroidAudioManager().getMode()),
      );
      _session = session;
    }
    await _focus?.take();
    try {
      if (!_engine.isInitialized) {
        await _engine.init(
          sampleRate: 48000,
          bufferSize: 1024,
          lowLatency: kIsWeb || defaultTargetPlatform != TargetPlatform.android,
        );
        _engine.setGlobalVolume(0);
      }
      if (_sources.isEmpty) {
        // Sequential decode bounds transient memory; keep each loop independent.
        try {
          final download = _downloaded;
          _sources.add(
            download == null
                ? await _engine.loadAsset('assets/audio/${_rain.asset}.wav')
                : await _loadDownload(download),
          );
          for (final name in layerFiles.skip(1)) {
            _sources.add(await _engine.loadAsset('assets/audio/$name.wav'));
          }
          _sources.add(
            download == null && _rain == _detail
                ? _sources.first
                : await _engine.loadAsset('assets/audio/${_detail.asset}.wav'),
          );
        } catch (error) {
          throw SoundLoadFailure(error);
        }
      }
      if (_voices.isEmpty) {
        // The Web build supports bus filters for individual routes.
        for (final cutoff in _farCutoffs) {
          final bus = _engine.createMixingBus();
          _farBuses.add(bus);
          final filter = bus.filters.biquadFilter;
          filter.activate();
          bus.playOnEngine();
          filter.type().value = 0;
          filter.frequency().value = cutoff;
          filter.resonance().value = .707;
          filter.wet().value =
              _sheltered && (_farBuses.length > 1 || !_rain.close) ? 1 : 0;
        }
        for (var i = 0; i < _sources.length; i++) {
          _voices.add(
            _engine.play(
              _sources[i],
              busId: i < _farBuses.length ? _farBuses[i].busId : 0,
              paused: true,
              looping: true,
              volume: 0,
            ),
          );
        }
        _engine.setPan(_voices[_detailIndex], .14);
      }
      _engine.setGlobalVolume(0);
      if (_mobile) await _engine.startAudioDevice();
      for (final handle in [..._voices, ..._layerVoices.values]) {
        _engine.setPause(handle, false);
      }
      _audible = true;
    } catch (error) {
      await close();
      if (error is SoLoudNoPlaybackDevicesFoundCppException ||
          error is SoLoudAudioDeviceFailedToStartCppException) {
        throw OutputDeviceFailure(error);
      }
      rethrow;
    }
  }

  @override
  void setLayer(int index, double gain) {
    if (index == 0) {
      _rainGain = gain;
      _applyRainGains(_ramp);
      return;
    }
    if (!_audible) return;
    final balance = _sheltered && index == 1 ? .89 : 1.0;
    _engine.fadeVolume(_voices[index], gain * balance, _ramp);
  }

  void _applyRainGains(Duration ramp) {
    if (!_audible) return;
    final sheltered = _sheltered && !_rain.close;
    _engine.fadeVolume(_voices.first, _rainGain * (sheltered ? .74 : 1), ramp);
    _engine.fadeVolume(
      _voices[_detailIndex],
      sheltered ? _rainGain * .74 : 0,
      ramp < _perspectiveRamp ? _perspectiveRamp : ramp,
    );
  }

  @override
  Future<void> useRain(RainEdition edition) async {
    if (edition == _rain && _downloaded == null) return;
    if (_voices.isEmpty) {
      _rain = edition;
      _downloaded = null;
      return;
    }
    final detail = _sources[_detailIndex];
    final source = edition == _detail
        ? detail
        : await _engine.loadAsset('assets/audio/${edition.asset}.wav');
    await _replaceRain(source, edition: edition);
  }

  @override
  Future<void> useDownloadedTrack(DownloadedTrack track) async {
    if (_downloaded?.hash == track.hash) return;
    if (_voices.isEmpty) {
      _downloaded = track;
      return;
    }
    final source = await _loadDownload(track);
    await _replaceRain(source, download: track);
  }

  @override
  Future<void> attachDownloadLayer(DownloadedTrack track) async {
    if (_layerHashes[track.id] == track.hash) return;
    if (_voices.isEmpty) throw StateError('Audio is not running');
    await detachDownloadLayer(track.id);
    final source = await _loadDownload(track);
    try {
      _layerVoices[track.id] = _engine.play(
        source,
        paused: !_audible,
        looping: true,
        volume: 0,
      );
    } catch (_) {
      await _engine.disposeSource(source);
      rethrow;
    }
    _layerSources[track.id] = source;
    _layerHashes[track.id] = track.hash;
  }

  @override
  void setDownloadLayer(String id, double gain) {
    final handle = _layerVoices[id];
    if (handle != null && _audible) _engine.fadeVolume(handle, gain, _ramp);
  }

  @override
  Future<void> detachDownloadLayer(String id) async {
    _layerHashes.remove(id);
    final handle = _layerVoices.remove(id);
    final source = _layerSources.remove(id);
    if (handle != null) await _engine.stop(handle);
    if (source != null) await _engine.disposeSource(source);
  }

  /// A pack file streams from disk; in-memory FLAC also streams (compressed),
  /// so a long bed never expands into hundreds of megabytes of PCM.
  Future<AudioSource> _loadDownload(DownloadedTrack track) {
    final path = track.path;
    if (path != null) return _engine.loadFile(path, mode: LoadMode.disk);
    return _engine.loadMem(
      '${track.hash}.${track.extension}',
      track.bytes!,
      mode: track.extension == 'flac' ? LoadMode.disk : LoadMode.memory,
    );
  }

  Future<void> _replaceRain(
    AudioSource source, {
    RainEdition? edition,
    DownloadedTrack? download,
  }) async {
    final detail = _sources[_detailIndex];
    final SoundHandle handle;
    try {
      handle = _engine.play(
        source,
        busId: _farBuses.first.busId,
        paused: !_audible,
        looping: true,
        volume: 0,
      );
    } catch (_) {
      if (source != detail) await _engine.disposeSource(source);
      rethrow;
    }
    final previous = _sources.first;
    final previousHandle = _voices.first;
    _sources[0] = source;
    _voices[0] = handle;
    _rain = edition ?? _rain;
    _downloaded = download;
    _applyFilters();
    if (_audible) {
      _applyRainGains(_rainBlend);
      _engine.fadeVolume(previousHandle, 0, _rainBlend);
      await Future<void>.delayed(_rainBlend);
    }
    if (previous == detail) {
      await _engine.stop(previousHandle);
    } else {
      await _engine.disposeSource(previous);
    }
  }

  @override
  void setMaster(double gain) {
    if (_audible) _engine.fadeGlobalVolume(gain, _ramp);
  }

  @override
  void setSheltered(bool sheltered) {
    if (_sheltered == sheltered) return;
    _sheltered = sheltered;
    _applyFilters();
  }

  void _applyFilters() {
    for (var i = 0; i < _farBuses.length; i++) {
      _farBuses[i].filters.biquadFilter.wet().fadeFilterParameter(
        to: _sheltered && (i != 0 || !_rain.close) ? 1 : 0,
        time: _perspectiveRamp,
      );
    }
  }

  @override
  Duration position(int index) => index >= _voices.length
      ? Duration.zero
      : _engine.getPosition(_voices[index]);

  @override
  Duration duration(int index) => index >= _sources.length
      ? Duration.zero
      : _engine.getLength(_sources[index]);

  @override
  void seek(int index, Duration position) {
    if (index < _voices.length) _engine.seek(_voices[index], position);
  }

  @override
  Future<void> pause({bool keepFocus = false}) async {
    if (_audible) {
      _audible = false;
      _engine.fadeGlobalVolume(0, _ramp);
      await Future<void>.delayed(_ramp);
      for (final handle in [..._voices, ..._layerVoices.values]) {
        _engine.setPause(handle, true);
      }
      if (_mobile) await _engine.stopAudioDevice(force: true);
    }
    if (keepFocus) return;
    await _focus?.release();
  }

  @override
  Future<void> close() async {
    _audible = false;
    for (final subscription in _events) {
      await subscription.cancel();
    }
    _events.clear();
    await _focus?.release();
    _session = null;
    _focus = null;
    for (final bus in _farBuses) {
      bus.dispose();
    }
    _farBuses.clear();
    if (_engine.isInitialized) _engine.deinit();
    _voices.clear();
    _sources.clear();
    _layerVoices.clear();
    _layerSources.clear();
    _layerHashes.clear();
  }
}
