import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_transport.dart';
import 'rain_edition.dart';

abstract interface class SettingsStore {
  Future<String?> read();
  Future<void> write(String value);
}

class LocalSettings implements SettingsStore {
  LocalSettings({this._key = 'sonvella.listening.v1'});
  final _store = SharedPreferencesAsync();
  final String _key;

  @override
  Future<String?> read() => _store.getString(_key);
  @override
  Future<void> write(String value) => _store.setString(_key, value);
}

const defaultGains = [0.77, 0.28, 0.0];
const defaultMaster = 0.68;
const _auditionGains = [0.77, 0.65, 0.63];

class SavedMix {
  SavedMix(this.name, List<double> levels, {this.rain, this.sheltered})
    : levels = List.unmodifiable(levels);
  final String name;
  final List<double> levels;
  final RainEdition? rain;
  final bool? sheltered;

  Map<String, Object> toJson() => {
    'name': name,
    'levels': levels,
    'rain': ?rain?.asset,
    'sheltered': ?sheltered,
  };
  static SavedMix parse(Object? value) {
    if (value is! Map || value['name'] is! String) {
      throw const FormatException();
    }
    final name = (value['name'] as String).trim();
    if (name.isEmpty || name.length > 64) throw const FormatException();
    final sheltered = value['sheltered'];
    return SavedMix(
      name,
      _levels(value['levels']),
      rain: RainEdition.fromAsset(value['rain']),
      sheltered: sheltered is bool ? sheltered : null,
    );
  }
}

List<double> _levels(Object? raw) {
  if (raw is! List || raw.length != layerFiles.length) {
    throw const FormatException();
  }
  return raw.map((v) {
    if (v is! num || !v.isFinite || v < 0 || v > 1) {
      throw const FormatException();
    }
    return v.toDouble();
  }).toList();
}

class ListeningSession extends ChangeNotifier {
  ListeningSession(this.audio, this.preferences, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final AudioBackend audio;
  final SettingsStore preferences;
  final DateTime Function() _now;
  List<double> _gains = [...defaultGains];
  List<double>? _journeyGains;
  List<double> get gains => List.unmodifiable(_journeyGains ?? _gains);
  final muted = <int>{};
  int? solo;
  int? _selectedLayer;
  int? get selectedLayer => _selectedLayer;
  DownloadedTrack? _downloaded;
  DownloadedTrack? get downloadedTrack => _downloaded;
  bool _sheltered = true;
  bool get sheltered => _sheltered;
  RainEdition _rain = RainEdition.rainfall;
  RainEdition get rain => _rain;
  double master = defaultMaster;
  bool favorite = false;
  final _favoriteLayers = <int>{};
  bool heard = false;
  bool playing = false;
  bool busy = false;
  bool _wantAudio = false;
  bool get wantsPlayback => _wantAudio;
  bool _disposed = false;
  String? locale;
  String? issue;
  String? _loadedMixName;
  String? get loadedMixName => _loadedMixName;
  final mixes = <SavedMix>[];
  Timer? _writeTimer;
  Future<void> _writes = Future.value();
  Future<void> _transport = Future.value();
  Timer? _clock;
  DateTime? sleepEnd;

  /// The length the running sleep timer was set to; null when none runs.
  Duration? sleepLength;
  Duration get remaining {
    final time = sleepEnd?.difference(_now()) ?? Duration.zero;
    return time.isNegative ? Duration.zero : time;
  }

  Future<void> restore() async {
    try {
      final value = await preferences.read();
      if (value == null) return;
      if (value.length > 30000) throw const FormatException();
      final data = jsonDecode(value);
      if (data is! Map || (data['version'] != 1 && data['version'] != 2)) {
        throw const FormatException();
      }
      final levels = _levels(data['levels']);
      final masterValue = data['master'];
      if (masterValue is! num ||
          !masterValue.isFinite ||
          masterValue < 0 ||
          masterValue > 1) {
        throw const FormatException();
      }
      final rawMixes = data['mixes'];
      if (rawMixes is! List || rawMixes.length > 40) {
        throw const FormatException();
      }
      final parsed = rawMixes.map(SavedMix.parse).toList();
      const previousDefaults = [0.77, 0.42, 0.62];
      _gains = data['version'] == 1 && listEquals(levels, previousDefaults)
          ? [...defaultGains]
          : levels;
      master = masterValue.toDouble();
      favorite = data['favorite'] == true;
      _sheltered = data['sheltered'] != false;
      _rain = RainEdition.fromAsset(data['rain']) ?? RainEdition.rainfall;
      final favoriteLayers = data['favoriteLayers'];
      if (favoriteLayers is List) {
        _favoriteLayers.addAll(
          favoriteLayers.whereType<int>().where(
            (layer) => layer >= 0 && layer < layerFiles.length,
          ),
        );
      }
      heard = data['heard'] == true;
      final lastLayer = data['lastLayer'];
      if (heard &&
          lastLayer is int &&
          lastLayer >= 0 &&
          lastLayer < layerFiles.length) {
        _selectedLayer = lastLayer;
      }
      locale = ['en', 'vi'].contains(data['locale'])
          ? data['locale'] as String
          : null;
      mixes.addAll(parsed);
      final mutedRaw = data['muted'];
      if (mutedRaw is List) {
        muted.addAll(
          mutedRaw.whereType<int>().where(
            (i) => i >= 0 && i < layerFiles.length,
          ),
        );
      }
    } catch (_) {
      issue = 'restoreError';
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _changed() {
    _notify();
    _writeTimer?.cancel();
    _writeTimer = Timer(const Duration(milliseconds: 220), flush);
  }

  Future<void> flush() {
    _writeTimer?.cancel();
    final value = jsonEncode({
      'version': 2,
      'world': 'rain-observatory',
      'levels': _gains,
      'master': master,
      'favorite': favorite,
      'favoriteLayers': _favoriteLayers.toList(),
      'heard': heard,
      'lastLayer': _selectedLayer,
      'sheltered': _sheltered,
      'rain': _rain.asset,
      'locale': locale,
      'muted': muted.toList(),
      'mixes': mixes.map((m) => m.toJson()).toList(),
    });
    _writes = _writes.then((_) => preferences.write(value)).catchError((
      Object _,
    ) {
      issue = 'saveError';
      _notify();
    });
    return _writes;
  }

  void changeLocale(String? value) {
    locale = value;
    _changed();
  }

  bool isFavorite(int? layer) =>
      layer == null ? favorite : _favoriteLayers.contains(layer);

  void toggleFavorite([int? layer]) {
    if (layer == null) {
      favorite = !favorite;
    } else if (!_favoriteLayers.remove(layer)) {
      _favoriteLayers.add(layer);
    }
    _changed();
  }

  void clearHistory() {
    heard = false;
    _changed();
  }

  Future<void> togglePlayback() => _wantAudio || playing ? pause() : start();
  Future<void> start() => _request(true);
  Future<void> pause() => _request(false);

  Future<void> toggleEntry(int? layer) =>
      playing && _selectedLayer == layer ? pause() : listenTo(layer);

  Future<void> listenTo(int? layer) async {
    if (_downloaded != null && !await _changeRain(_rain)) return;
    _selectEntry(layer);
    if (!playing) await start();
  }

  Future<bool> playDownload(DownloadedTrack track) async {
    final backend = audio;
    if (busy || _disposed || backend is! DownloadedAudioBackend) return false;
    busy = true;
    _notify();
    final changed = _transport.then((_) async {
      try {
        if (_disposed) return false;
        await backend.useDownloadedTrack(track);
        _downloaded = track;
        if (playing) _applyLayers();
        return true;
      } catch (error) {
        debugPrint('Sonvella downloaded audio failed: $error');
        return false;
      } finally {
        busy = false;
        _notify();
      }
    });
    _transport = changed.then((_) {});
    if (!await changed) return false;
    if (!playing) await start();
    return playing;
  }

  Future<void> closeDownloadPreview() async {
    await _transport;
    if (_downloaded == null || _disposed) return;
    await pause();
    if (!await _changeRain(_rain)) {
      await audio.close();
      _downloaded = null;
      _notify();
    }
  }

  void selectMix() => _selectEntry(null);

  void _selectEntry(int? layer) {
    if (_selectedLayer != layer) {
      if (layer != null) {
        _loadedMixName = null;
        _journeyGains = null;
        audio.seek(layer, Duration.zero);
      }
      _selectedLayer = layer;
      _applyLayers();
      _changed();
    }
  }

  int? get _auditionLayer => _downloaded == null ? _selectedLayer : 0;
  Duration get position =>
      _auditionLayer == null ? Duration.zero : audio.position(_auditionLayer!);
  Duration get duration =>
      _auditionLayer == null ? Duration.zero : audio.duration(_auditionLayer!);

  void seek(Duration value) {
    final layer = _auditionLayer;
    final end = duration;
    if (layer != null && !busy && value >= Duration.zero && value < end) {
      audio.seek(layer, value);
      _notify();
    }
  }

  Future<void> _request(bool desired) {
    _wantAudio = desired;
    busy = true;
    _notify();
    _transport = _transport.then((_) async {
      try {
        while (!_disposed && _wantAudio != playing) {
          if (_wantAudio) {
            final download = _downloaded;
            final backend = audio;
            if (download != null && backend is DownloadedAudioBackend) {
              if (download.canPlay != null && !await download.canPlay!()) {
                _wantAudio = false;
                return;
              }
              await backend.useDownloadedTrack(download);
            } else {
              await audio.useRain(_rain);
            }
            await audio.resume(() => unawaited(pause()));
            playing = true;
            if (_wantAudio) {
              _applyLayers();
              _applyMaster();
              issue = null;
              if (download == null) {
                heard = true;
                _changed();
              }
            }
          } else {
            await audio.pause();
            playing = false;
          }
        }
      } catch (error) {
        debugPrint('Sonvella audio transport failed: $error');
        _wantAudio = false;
        playing = false;
        issue = 'playError';
        try {
          await audio.close();
        } catch (_) {}
      } finally {
        busy = false;
        _notify();
      }
    });
    return _transport;
  }

  /// What layer [i] plays at before the master: mute, solo, a journey's ramp
  /// and a single-entry preview applied. The scene overlay reads it.
  double heardLevel(int i) {
    final preview = _auditionLayer;
    final gain = (_journeyGains ?? _gains)[i];
    return preview == null
        ? (muted.contains(i) || (solo != null && solo != i) ? 0 : gain)
        : (preview == i ? (gain > 0 ? gain : _auditionGains[i]) : 0);
  }

  void _apply(int i) => audio.setLayer(i, heardLevel(i));

  void applyJourneyGains(List<double>? levels) {
    _journeyGains = levels == null ? null : _levels(levels);
    _applyLayers();
    _notify();
  }

  void choosePerspective(bool sheltered) {
    if (_sheltered == sheltered) return;
    _sheltered = sheltered;
    _selectedLayer = null;
    solo = null;
    _applyLayers();
    _changed();
  }

  Future<bool> chooseRain(RainEdition edition) => _changeRain(edition);

  Future<bool> _changeRain(RainEdition edition, {SavedMix? mix}) async {
    if (busy) return false;
    if (edition == _rain && mix == null && _downloaded == null) return true;
    busy = true;
    _notify();
    final change = _transport.then((_) async {
      if (_disposed) return false;
      try {
        await audio.useRain(edition);
        _rain = edition;
        _downloaded = null;
        if (mix != null) {
          _loadedMixName = mix.name.isEmpty ? null : mix.name;
          _sheltered = mix.sheltered ?? _sheltered;
          muted.clear();
          solo = null;
          _selectedLayer = null;
          _journeyGains = null;
          _gains = List.of(mix.levels);
        }
        _applyLayers();
        issue = null;
        _changed();
        return true;
      } catch (error) {
        debugPrint('Sonvella rain recording change failed: $error');
        issue = 'rainChangeError';
        return false;
      } finally {
        busy = false;
        _notify();
      }
    });
    _transport = change.then((_) {});
    return change;
  }

  void _applyLayers() {
    audio.setSheltered(_sheltered && _auditionLayer == null && solo == null);
    for (var i = 0; i < layerFiles.length; i++) {
      _apply(i);
    }
  }

  void _applyMaster() {
    final fade = sleepEnd == null
        ? 1.0
        : (remaining.inMilliseconds / 20000).clamp(0.0, 1.0);
    audio.setMaster(master * fade);
  }

  void changeGain(int index, double value) {
    if (!value.isFinite) return;
    selectMix();
    _gains[index] = value.clamp(0.0, 1.0);
    _apply(index);
    _changed();
  }

  void updateGains(List<double> levels) {
    _loadedMixName = null;
    _selectedLayer = null;
    _journeyGains = null;
    _gains = _levels(levels);
    _applyLayers();
    _changed();
  }

  void changeMaster(double value) {
    if (!value.isFinite) return;
    master = value.clamp(0.0, 1.0);
    _applyMaster();
    _changed();
  }

  void toggleMute(int index) {
    selectMix();
    if (!muted.remove(index)) muted.add(index);
    _apply(index);
    _changed();
  }

  void toggleSolo(int index) {
    selectMix();
    solo = solo == index ? null : index;
    _applyLayers();
    _notify();
  }

  void resetMix() {
    muted.clear();
    solo = null;
    changeMaster(defaultMaster);
    updateGains(defaultGains);
  }

  List<double> get audibleLevels => [
    for (var i = 0; i < _gains.length; i++)
      if (muted.contains(i) || (solo != null && solo != i)) 0 else _gains[i],
  ];

  void saveMix(String name) {
    final mix = SavedMix.parse({
      'name': name,
      'levels': audibleLevels,
      'rain': _rain.asset,
      'sheltered': _sheltered,
    });
    final existing = mixes.indexWhere((m) => m.name == mix.name);
    if (existing >= 0) {
      mixes[existing] = mix;
    } else {
      if (mixes.length >= 40) throw const FormatException();
      mixes.add(mix);
    }
    if (_selectedLayer == null && _downloaded == null) {
      _loadedMixName = mix.name;
    }
    _changed();
  }

  Future<bool> loadMix(SavedMix mix) =>
      _changeRain(mix.rain ?? _rain, mix: mix);

  void removeMix(SavedMix mix) {
    mixes.remove(mix);
    _changed();
  }

  void setSleep(Duration? duration) {
    _clock?.cancel();
    sleepEnd = duration == null ? null : _now().add(duration);
    sleepLength = duration;
    if (duration != null) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => checkSleep());
    }
    _applyMaster();
    _notify();
  }

  void checkSleep() {
    if (sleepEnd == null) return;
    _applyMaster();
    if (remaining == Duration.zero) {
      _clock?.cancel();
      sleepEnd = null;
      sleepLength = null;
      unawaited(pause());
    }
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    _writeTimer?.cancel();
    _clock?.cancel();
    unawaited(_transport.then((_) => audio.close()));
    super.dispose();
  }
}
