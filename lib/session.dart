import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_transport.dart';
import 'content/noise.dart';
import 'content/sound_scenes.dart';
import 'downloaded_layers.dart';
import 'rain_edition.dart';
import 'review_prompt.dart';
import 'strings.dart';
import 'sync/sync_merge.dart';

abstract interface class SettingsStore {
  Future<String?> read();
  Future<void> write(String value);
}

class LocalSettings implements SettingsStore {
  final _store = SharedPreferencesAsync();
  static const key = 'sonvella.listening.v1';

  @override
  Future<String?> read() => _store.getString(key);
  @override
  Future<void> write(String value) => _store.setString(key, value);
}

const defaultGains = [0.77, 0.28, 0.0];
const defaultMaster = 0.68;
const _auditionGains = [0.77, 0.65, 0.63];

class SavedMix {
  SavedMix(
    this.name,
    List<double> levels, {
    this.rain,
    this.sheltered,
    this.at,
    List<MixDownload> downloads = const [],
  }) : levels = List.unmodifiable(levels),
       downloads = List.unmodifiable(downloads);
  final String name;
  final List<double> levels;
  final RainEdition? rain;
  final bool? sheltered;

  /// When it was saved (ms since the epoch), so Drive sync can tell a mix
  /// saved again from one deleted earlier; null for mixes saved before 0.2.4.
  final int? at;

  /// Downloaded recordings in the mix: catalog ids and levels only.
  final List<MixDownload> downloads;

  Map<String, Object> toJson() => {
    'name': name,
    'levels': levels,
    'rain': ?rain?.asset,
    'sheltered': ?sheltered,
    'at': ?at,
    if (downloads.isNotEmpty)
      'downloads': downloads.map((d) => d.toJson()).toList(),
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
      at: value['at'] is int ? value['at'] as int : null,
      downloads: MixDownload.parseList(value['downloads']),
    );
  }
}

/// Version 3 added downloaded layers (`downloads` on the listening state and
/// on each mix) and `favoriteDownloads`; versions 1 and 2 still restore.
const listeningVersion = 3;
const _maxFavoriteDownloads = 500;

/// Mixes a device may read: the mixer saves up to 40, and Drive sync can join
/// two devices' mixes, so a merged library still restores.
const _maxStoredMixes = 120;
const _maxDeletedMixes = 200;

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
  bool get hasJourneyGains => _journeyGains != null;
  List<double> get gains => List.unmodifiable(_journeyGains ?? _gains);
  final muted = <int>{};
  int? _selectedLayer;
  int? get selectedLayer => _selectedLayer;
  DownloadedTrack? _downloaded;
  DownloadedTrack? get downloadedTrack => _downloaded;
  bool _sheltered = true;
  bool get sheltered => _sheltered;
  RainEdition _rain = RainEdition.rainfall;
  RainEdition get rain => _rain;

  /// The mix's own rain while another recording is only listened to from the
  /// Library; "Back to your mix" brings it back. Null otherwise, and as soon
  /// as the listener tunes or saves what sounds now.
  RainEdition? _mixRain;
  double master = defaultMaster;
  bool favorite = false;
  final _favoriteLayers = <int>{};
  final _favoriteDownloads = <String>{};

  /// Finds downloaded recordings; null where this device has no store packs.
  DownloadResolver? get downloads => _downloads;
  DownloadResolver? _downloads;
  set downloads(DownloadResolver? value) {
    _downloads = value;
    if (value != null && _returning != null) unawaited(_bringBack(value));
    if (value != null && _layers.isNotEmpty) unawaited(refreshDownloadLayers());
  }

  /// The recording that was heard alone when the app closed. It comes back
  /// once the store packs are known; until then nothing else takes its place.
  String? _lastDownload;
  Completer<void>? _returning;

  /// Done once what was heard last is back, or cannot be.
  Future<void> get settled => _returning?.future ?? Future.value();

  Future<void> _bringBack(DownloadResolver resolver) async {
    final id = _lastDownload;
    if (id == null) return settle();
    DownloadedTrack? track;
    try {
      track = (await resolver.lookup(id)).track;
    } catch (error) {
      debugPrint('Sonvella last recording: $error');
    }
    // Something else was chosen in the meantime.
    if (_lastDownload != id || _disposed) return;
    if (track != null && _downloaded == null && !playing) _downloaded = track;
    settle();
  }

  /// Stops waiting for the last recording: it is back, this device has no
  /// store packs, or the person chose something else.
  void settle() {
    final waiting = _returning;
    _lastDownload = null;
    if (waiting == null) return;
    _returning = null;
    _returnTimer?.cancel();
    waiting.complete();
    _notify();
  }

  Timer? _returnTimer;

  final _layers = <DownloadLayer>[];

  /// Downloaded recordings in the current mix, in the order they joined.
  List<DownloadLayer> get downloadLayers => List.unmodifiable(_layers);
  bool get canAddDownloadLayer => _layers.length < maxDownloadLayers;
  final _attached = <String>{};
  bool heard = false;
  bool playing = false;
  bool busy = false;
  bool _wantAudio = false;
  bool get wantsPlayback => _wantAudio;
  bool _disposed = false;
  String? locale;
  String? issue;
  bool get playbackFailed =>
      issue == 'playError' ||
      issue == 'soundLoadError' ||
      issue == 'audioOutputError';
  final mixes = <SavedMix>[];

  /// Mixes removed on purpose: name to time (ms). Drive sync sends these so
  /// the other devices remove them too; a missing mix alone never does.
  final _deletedMixes = <String, int>{};

  /// The value last read from or written to [preferences]: the base for
  /// merging data Drive brought while a change here waits to be written.
  String? _persisted;
  Timer? _writeTimer;
  Future<void> _writes = Future.value();
  Future<void> _transport = Future.value();
  Timer? _clock;
  DateTime? sleepEnd;
  bool sleepFinished = false;
  VoidCallback? onPlaybackRequested;

  /// The length the running sleep timer was set to; null when none runs.
  Duration? sleepLength;

  /// How long the sound fades before the timer ends (chosen on the timer
  /// sheet, kept with the other settings).
  static const sleepFades = [20, 60, 180, 600];
  int sleepFadeSeconds = 20;

  /// When the timer ends, also close the app (a phone left on the nightstand
  /// then shows no player). The screen that owns the app wires [onSleepDone].
  bool closeWhenDone = false;
  VoidCallback? onSleepDone;

  /// A call or another app took the sound; it comes back by itself when
  /// they let go, but only if it was playing, and never after headphones
  /// were pulled out, another player started or the person pressed Pause.
  bool _resumeAfterInterruption = false;
  bool get waitingToResume => _resumeAfterInterruption;

  /// Play was pressed while a call held the sound. The controls then offer
  /// Pause: the sound is already asked for and starts when the call ends.
  bool get playPending => _resumeAfterInterruption && _playHeld;
  bool _playHeld = false;

  /// The backend stopped the sound but still holds the audio focus.
  bool _focusKept = false;

  Duration get remaining {
    final time = sleepEnd?.difference(_now()) ?? Duration.zero;
    return time.isNegative ? Duration.zero : time;
  }

  /// This device already held Sonvella's data when the app opened.
  bool get returning => _persisted != null;

  /// Reads the saved state, or applies [value] (merged sync data) instead.
  Future<void> restore([String? value]) async {
    try {
      // Drive's newer settings say nothing about what plays here.
      final first = value == null;
      value ??= await preferences.read();
      if (value == null) return;
      _persisted = value;
      if (value.length > 64000) throw const FormatException();
      final data = jsonDecode(value);
      if (data is! Map || ![1, 2, 3].contains(data['version'])) {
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
      if (rawMixes is! List || rawMixes.length > _maxStoredMixes) {
        throw const FormatException();
      }
      final parsed = rawMixes.map(SavedMix.parse).toList();
      final layers = MixDownload.parseList(data['downloads']);
      final favoriteDownloads = data['favoriteDownloads'];
      // A second restore (Drive brought newer settings) replaces, never adds.
      mixes.clear();
      _readDeleted(data['deletedMixes']);
      muted.clear();
      _favoriteLayers.clear();
      _favoriteDownloads.clear();
      if (favoriteDownloads is List) {
        _favoriteDownloads.addAll(
          favoriteDownloads
              .whereType<String>()
              .where(downloadIdPattern.hasMatch)
              .take(_maxFavoriteDownloads),
        );
      }
      _useLayers(layers);
      const previousDefaults = [0.77, 0.42, 0.62];
      _gains = data['version'] == 1 && listEquals(levels, previousDefaults)
          ? [...defaultGains]
          : levels;
      master = masterValue.toDouble();
      favorite = data['favorite'] == true;
      _sheltered = data['sheltered'] != false;
      _rain = RainEdition.fromAsset(data['rain']) ?? RainEdition.rainfall;
      _mixRain = RainEdition.fromAsset(data['mixRain']);
      final favoriteLayers = data['favoriteLayers'];
      if (favoriteLayers is List) {
        _favoriteLayers.addAll(
          favoriteLayers.whereType<int>().where(
            (layer) => layer >= 0 && layer < layerFiles.length,
          ),
        );
      }
      heard = data['heard'] == true;
      final fade = data['sleepFade'];
      sleepFadeSeconds = fade is int && sleepFades.contains(fade) ? fade : 20;
      closeWhenDone = data['closeWhenDone'] == true;
      locale = sonvellaLanguages.contains(data['locale'])
          ? data['locale'] as String
          : null;
      mixes.addAll(parsed);
      if (_downloads != null && _layers.isNotEmpty) {
        unawaited(refreshDownloadLayers());
      }
      final mutedRaw = data['muted'];
      if (mutedRaw is List) {
        muted.addAll(
          mutedRaw.whereType<int>().where(
            (i) => i >= 0 && i < layerFiles.length,
          ),
        );
      }
      // A saved mix that sounded when the app closed keeps its name, also
      // when another one was saved with the same levels.
      final same = mixes.where(_sounds);
      _loadedMix =
          same.where((mix) => mix.name == data['lastMix']).firstOrNull ??
          same.lastOrNull;
      // The entry opened last keeps its name on the stage and the widgets,
      // unless a saved mix was sounding.
      final layer = data['lastLayer'];
      if (first && layer is int && layer >= 0 && layer < layerFiles.length) {
        _selectedLayer = layer;
        // Kept with its entry: a merge with another device may bring one of
        // the two without the other.
        if (data['lastAt'] case [final int of, final int at, final int length]
            when of == layer && at > 0 && at < length) {
          _resumeAt = Duration(milliseconds: at);
          _resumeLength = Duration(milliseconds: length);
        }
      }
      _scene = SoundScene.byId(data['lastScene']);
      final from = data['sceneFrom'];
      _beforeScene = _scene == null || from == null
          ? null
          : SavedMix.parse(from);
      final last = data['lastDownload'];
      if (first && last is String && downloadIdPattern.hasMatch(last)) {
        _lastDownload = last;
        _returning = Completer<void>();
        // A store that does not answer must not hold Play back.
        _returnTimer = Timer(const Duration(seconds: 8), settle);
      }
    } catch (_) {
      issue = 'restoreError';
    }
  }

  void _readDeleted(Object? raw) {
    _deletedMixes.clear();
    if (raw is! Map) return;
    for (final e in raw.entries) {
      if (_deletedMixes.length >= _maxDeletedMixes) break;
      if (e.key is String && e.value is int) {
        _deletedMixes[e.key as String] = e.value as int;
      }
    }
  }

  /// Drive brought mixes or settings from another device; they are already
  /// in [preferences]. Merges them with what is here, so a mix saved a moment
  /// ago (its write still pending) stays. While sound plays only the saved
  /// things change; levels must not jump mid-listen.
  Future<void> adoptSynced() async {
    final stored = await preferences.read();
    if (stored == null) return;
    final mine = _encode();
    String merged;
    try {
      merged =
          mergeSynced(LocalSettings.key, mine, _persisted ?? stored, stored) ??
          stored;
    } catch (_) {
      return;
    }
    if (playing) {
      try {
        final data = jsonDecode(merged) as Map<String, Object?>;
        final parsed = (data['mixes'] as List).map(SavedMix.parse).toList();
        mixes
          ..clear()
          ..addAll(parsed.take(_maxStoredMixes));
        _readDeleted(data['deletedMixes']);
        if (data['favorite'] is bool) favorite = data['favorite'] as bool;
        final layers = data['favoriteLayers'];
        if (layers is List) {
          _favoriteLayers
            ..clear()
            ..addAll(
              layers.whereType<int>().where(
                (i) => i >= 0 && i < layerFiles.length,
              ),
            );
        }
        final downloads = data['favoriteDownloads'];
        if (downloads is List) {
          _favoriteDownloads
            ..clear()
            ..addAll(
              downloads
                  .whereType<String>()
                  .where(downloadIdPattern.hasMatch)
                  .take(_maxFavoriteDownloads),
            );
        }
      } catch (_) {
        return;
      }
      _persisted = stored;
      _changed();
      return;
    }
    _writeTimer?.cancel();
    await restore(merged);
    _persisted = stored;
    _notify();
    if (merged != stored) await flush();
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
    final value = _encode();
    _persisted = value;
    _writes = _writes.then((_) => preferences.write(value)).catchError((
      Object _,
    ) {
      issue = 'saveError';
      _notify();
    });
    return _writes;
  }

  String _encode() => jsonEncode({
    'version': listeningVersion,
    'world': 'rain-observatory',
    'levels': _gains,
    'master': master,
    'favorite': favorite,
    'favoriteLayers': _favoriteLayers.toList(),
    'heard': heard,
    'lastLayer': _selectedLayer,
    if (_selectedLayer case final layer?
        when _downloaded == null && !playing && position > Duration.zero)
      'lastAt': [layer, position.inMilliseconds, duration.inMilliseconds],
    'lastMix': ?playingMix?.name,
    'lastDownload': ?(_downloaded?.id ?? _lastDownload),
    'lastScene': ?_scene?.id,
    if (_scene != null) 'sceneFrom': ?_beforeScene?.toJson(),
    'sheltered': _sheltered,
    'rain': _rain.asset,
    'mixRain': ?_mixRain?.asset,
    'locale': locale,
    'sleepFade': sleepFadeSeconds,
    if (closeWhenDone) 'closeWhenDone': true,
    'muted': muted.toList(),
    'mixes': mixes.map((m) => m.toJson()).toList(),
    if (_deletedMixes.isNotEmpty) 'deletedMixes': _deletedMixes,
    'downloads': _layers.map((l) => l.saved.toJson()).toList(),
    'favoriteDownloads': _favoriteDownloads.toList(),
  });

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

  bool isFavoriteDownload(String id) => _favoriteDownloads.contains(id);

  /// Favourite downloaded recordings, oldest first.
  List<String> get favoriteDownloads => List.unmodifiable(_favoriteDownloads);

  void toggleFavoriteDownload(String id) {
    if (!downloadIdPattern.hasMatch(id)) return;
    if (!_favoriteDownloads.remove(id)) {
      if (_favoriteDownloads.length >= _maxFavoriteDownloads) return;
      _favoriteDownloads.add(id);
    }
    _changed();
  }

  void clearHistory() {
    heard = false;
    _changed();
  }

  Future<void> togglePlayback() =>
      _wantAudio || playing || playPending ? pause() : start();
  Future<void> start() {
    if (_returning case final waiting?) {
      return waiting.future.then((_) => start());
    }
    if (!_wantAudio && !playing) onPlaybackRequested?.call();
    sleepFinished = false;
    _resumeAfterInterruption = false;
    _playHeld = false;
    if (playbackFailed) issue = null;
    return _request(true);
  }

  Future<void> pause() {
    _resumeAfterInterruption = false;
    return _request(false);
  }

  Future<void> toggleEntry(int? layer) =>
      (playing || playPending) &&
          _selectedLayer == layer &&
          !(layer == null && playingScene != null)
      ? pause()
      : listenTo(layer);

  Future<void> listenTo(int? layer) async {
    settle();
    if (!await _leaveScene()) return;
    final rain = layer == 0 ? _rain : _mixRain ?? _rain;
    if ((_downloaded != null || rain != _rain) && !await _changeRain(rain)) {
      return;
    }
    _selectEntry(layer);
    if (!playing) await start();
  }

  /// Plays a rain recording by itself from the Library: the mix keeps its own
  /// rain for when the listener goes back to it.
  Future<bool> listenToRain(RainEdition edition) async {
    if (!await _leaveScene()) return false;
    final own = _mixRain ?? _rain;
    if (!await _changeRain(edition)) return false;
    _mixRain = edition == own ? null : own;
    await listenTo(0);
    return true;
  }

  Future<bool> playDownload(DownloadedTrack track) async {
    final backend = audio;
    if (busy || _disposed || backend is! DownloadedAudioBackend) return false;
    settle();
    busy = true;
    _notify();
    final changed = _transport.then((_) async {
      try {
        if (_disposed) return false;
        await backend.useDownloadedTrack(track);
        _downloaded = track;
        if (playing) _applyLayers();
        _changed();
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
    return playing || playPending;
  }

  Future<void> closeDownloadPreview() async {
    await _transport;
    if (_downloaded == null || _disposed) return;
    await pause();
    if (!await _changeRain(_rain)) {
      _attached.clear();
      await audio.close();
      _downloaded = null;
      _notify();
    }
  }

  /// Back to the whole mix: leaves a single entry or a downloaded recording
  /// played alone.
  void selectMix() {
    settle();
    final rain = _mixRain ?? _rain;
    if ((_downloaded != null || rain != _rain) && !busy) {
      unawaited(_changeRain(rain));
    }
    _selectEntry(null);
  }

  /// A level was touched: what sounds now is the mix from here on.
  void _tuneMix() {
    _mixRain = null;
    selectMix();
  }

  void _selectEntry(int? layer) {
    if (_selectedLayer != layer) {
      if (layer != null) {
        _journeyGains = null;
        _resumeAt = null;
        audio.seek(layer, Duration.zero);
      }
      _selectedLayer = layer;
      _applyLayers();
      _changed();
    }
  }

  int? get _auditionLayer => _downloaded == null ? _selectedLayer : 0;

  /// The layer heard alone. Only a downloaded recording plays alone; opening
  /// another entry keeps the mix and only changes what the stage shows
  /// (owner, 30/11: the rain stayed silent after opening another entry).
  int? get _aloneLayer => _downloaded == null ? null : 0;
  Duration get position => _auditionLayer == null
      ? Duration.zero
      : _resumeAt ?? audio.position(_auditionLayer!);

  /// Where the entry stood when the app was closed, until Resume takes it up.
  Duration? _resumeAt;

  /// Its length then: the sound itself is loaded only by Resume.
  Duration _resumeLength = Duration.zero;
  Duration get duration {
    final layer = _auditionLayer;
    // Noise has no beginning to go back to: no position bar anywhere.
    if (layer == null || NoiseColor.byId(_downloaded?.id) != null) {
      return Duration.zero;
    }
    final loaded = audio.duration(layer);
    return loaded == Duration.zero && _resumeAt != null
        ? _resumeLength
        : loaded;
  }

  void seek(Duration value) {
    final layer = _auditionLayer;
    final end = duration;
    if (layer != null && !busy && value >= Duration.zero && value < end) {
      if (_resumeAt != null && audio.duration(layer) == Duration.zero) {
        // Not loaded yet: Resume starts there.
        _resumeAt = value;
        return _changed();
      }
      _resumeAt = null;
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
            await audio.resume(_interrupted, _interruptionEnded);
            playing = true;
            _focusKept = false;
            if (_resumeAt case final at?) {
              final layer = _selectedLayer;
              _resumeAt = null;
              if (layer != null && download == null) {
                final end = audio.duration(layer);
                if (at < end) audio.seek(layer, at);
              }
            }
            if (_wantAudio) {
              _applyLayers();
              _applyMaster();
              issue = null;
              await _syncLayers(report: true);
              if (download == null) {
                heard = true;
                _changed();
              }
            }
          } else {
            final keep = _resumeAfterInterruption;
            await audio.pause(keepFocus: keep);
            _focusKept = keep;
            playing = false;
            // Its place is kept for the next start of the app.
            _changed();
          }
        }
        // Paused for good while a call held the sound: let the focus go.
        if (!_disposed && _focusKept && !_resumeAfterInterruption) {
          _focusKept = false;
          await audio.pause();
        }
      } on AudioHeld {
        // Not a failure: the backend calls [_interruptionEnded] when the
        // sound is free. Pause pressed in the meantime leaves the queue.
        playing = false;
        _resumeAfterInterruption = _playHeld = _wantAudio;
        _focusKept = _wantAudio;
        _wantAudio = false;
        if (!_focusKept) await audio.pause();
      } catch (error) {
        debugPrint('Sonvella audio transport failed: $error');
        _wantAudio = false;
        playing = false;
        _resumeAfterInterruption = false;
        _focusKept = false;
        issue = switch (error) {
          SoundLoadFailure() => 'soundLoadError',
          OutputDeviceFailure() => 'audioOutputError',
          _ => 'playError',
        };
        _attached.clear();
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

  /// What layer [i] plays at before the master: mute, a journey's ramp
  /// and a single-entry preview applied. The scene overlay reads it.
  double heardLevel(int i) {
    final preview = _aloneLayer;
    final gain = (_journeyGains ?? _gains)[i];
    return preview == null
        ? (muted.contains(i) ? 0 : gain)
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
    _applyLayers();
    _changed();
  }

  Future<bool> chooseRain(RainEdition edition) async {
    if (!await _changeRain(edition)) return false;
    if (_mixRain != null) {
      _mixRain = null;
      _changed();
    }
    return true;
  }

  Future<bool> _changeRain(
    RainEdition edition, {
    SavedMix? mix,
    SoundScene? scene,
  }) async {
    if (busy) return false;
    settle();
    if (edition == _rain && mix == null && _downloaded == null) return true;
    busy = true;
    _notify();
    final change = _transport.then((_) async {
      if (_disposed) return false;
      try {
        await audio.useRain(edition);
        if (scene != null && _scene == null) {
          _beforeScene = SavedMix(
            'before',
            _gains,
            rain: _mixRain ?? _rain,
            sheltered: _sheltered,
            downloads: [for (final layer in _layers) layer.saved],
          );
        }
        _rain = edition;
        if (mix != null || edition == _mixRain) _mixRain = null;
        _downloaded = null;
        if (mix != null) {
          _sheltered = mix.sheltered ?? _sheltered;
          muted.clear();
          _selectedLayer = null;
          _journeyGains = null;
          _gains = List.of(mix.levels);
          _useLayers(mix.downloads);
          _scene = scene;
          _loadedMix = null;
          if (scene == null) _beforeScene = null;
        }
        _applyLayers();
        issue = null;
        // A layer that cannot sound here is skipped and named, never lost.
        if (mix != null) await _syncLayers(report: true);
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
    audio.setSheltered(_sheltered && _aloneLayer == null);
    for (var i = 0; i < layerFiles.length; i++) {
      _apply(i);
    }
    _layers.forEach(_applyDownload);
  }

  /// What a downloaded layer plays at before the master: silent while it
  /// cannot sound here or while one entry plays alone.
  double downloadLevel(DownloadLayer layer) =>
      !layer.ready || _aloneLayer != null ? 0 : layer.level;

  void _applyDownload(DownloadLayer layer) {
    final backend = audio;
    if (backend is DownloadedAudioBackend && _attached.contains(layer.id)) {
      backend.setDownloadLayer(layer.id, downloadLevel(layer));
    }
  }

  String downloadTitle(DownloadLayer layer) =>
      layer.title ?? _downloads?.title(layer.id) ?? layer.id;

  void _useLayers(List<MixDownload> list) {
    final previous = {for (final layer in _layers) layer.id: layer};
    _layers
      ..clear()
      ..addAll([
        for (final d in list.take(maxDownloadLayers))
          (previous[d.id]?..level = d.level) ??
              DownloadLayer(d.id, d.level, title: _downloads?.title(d.id)),
      ]);
  }

  /// Asks the store about every downloaded layer: the subscription, the pack
  /// and the file checks. While playing, ready ones join the engine and the
  /// rest leave it. Runs inside the transport chain.
  Future<void> _syncLayers({bool report = false}) async {
    final backend = audio;
    final resolver = _downloads;
    final engine = backend is DownloadedAudioBackend ? backend : null;
    var lost = false;
    for (final layer in [..._layers]) {
      final before = layer.availability;
      var found = const DownloadLookup(DownloadAvailability.unknown);
      if (resolver != null) {
        try {
          found = await resolver.lookup(layer.id);
        } catch (error) {
          debugPrint('Sonvella downloaded layer lookup failed: $error');
          found = const DownloadLookup(DownloadAvailability.missing);
        }
      }
      if (!_layers.contains(layer)) continue;
      layer.title = found.title ?? layer.title;
      var state = found.availability;
      final track = found.track;
      if (state == DownloadAvailability.ready && track == null) {
        state = DownloadAvailability.missing;
      }
      if (state == DownloadAvailability.ready && playing && engine != null) {
        try {
          await engine.attachDownloadLayer(track!);
          _attached.add(layer.id);
        } catch (error) {
          debugPrint('Sonvella downloaded layer failed: $error');
          state = DownloadAvailability.missing;
        }
      }
      layer
        ..availability = state
        ..track = state == DownloadAvailability.ready ? track : null;
      if (!layer.ready) {
        if (_attached.remove(layer.id)) {
          await engine?.detachDownloadLayer(layer.id);
        }
        if (before != state) lost = true;
      }
    }
    for (final id in [..._attached]) {
      if (_layers.any((layer) => layer.id == id)) continue;
      _attached.remove(id);
      await engine?.detachDownloadLayer(id);
    }
    if (report && lost) issue = 'downloadLayersSkipped';
    // Downloaded again (or subscribed): the notice has done its job.
    if (issue == 'downloadLayersSkipped' && _layers.every((l) => l.ready)) {
      issue = null;
    }
    if (playing) _applyLayers();
    _notify();
  }

  /// Re-checks the downloaded layers (after a download, a removal or a
  /// purchase) without reporting.
  Future<void> refreshDownloadLayers() {
    final done = _transport.then((_) async {
      if (!_disposed) await _syncLayers();
    });
    _transport = done;
    return done;
  }

  /// Adds a downloaded recording to the mix and returns to the whole mix so
  /// it is heard.
  Future<LayerResult> addDownloadLayer(String id) async {
    bool present() => _layers.any((layer) => layer.id == id);
    if (present()) return LayerResult.present;
    if (!canAddDownloadLayer) return LayerResult.full;
    final resolver = _downloads;
    if (resolver == null || !downloadIdPattern.hasMatch(id)) {
      return LayerResult.unknown;
    }
    final DownloadLookup found;
    try {
      found = await resolver.lookup(id);
    } catch (error) {
      debugPrint('Sonvella downloaded layer lookup failed: $error');
      return LayerResult.failed;
    }
    switch (found.availability) {
      case DownloadAvailability.missing:
        return LayerResult.missing;
      case DownloadAvailability.locked:
        return LayerResult.locked;
      case DownloadAvailability.unknown || DownloadAvailability.pending:
        return LayerResult.unknown;
      case DownloadAvailability.ready:
        break;
    }
    if (_disposed) return LayerResult.failed;
    if (present()) return LayerResult.present;
    if (!canAddDownloadLayer) return LayerResult.full;
    final layer = DownloadLayer(id, downloadLayerLevel, title: found.title);
    _layers.add(layer);
    final rain = _mixRain ?? _rain;
    if (_downloaded != null || rain != _rain) await _changeRain(rain);
    _selectEntry(null);
    await refreshDownloadLayers();
    _changed();
    return layer.ready ? LayerResult.added : LayerResult.failed;
  }

  void changeDownloadGain(String id, double value) {
    if (!value.isFinite) return;
    final i = _layers.indexWhere((layer) => layer.id == id);
    if (i < 0) return;
    _tuneMix();
    _layers[i].level = value.clamp(0.0, 1.0);
    _applyDownload(_layers[i]);
    _changed();
  }

  Future<void> removeDownloadLayer(String id) async {
    final before = _layers.length;
    _layers.removeWhere((layer) => layer.id == id);
    if (_layers.length == before) return;
    _changed();
    await _detach({id});
  }

  /// Before a pack is removed: stops a recording from it that plays alone
  /// and drops its layers from the mix, releasing their files. Saved mixes
  /// keep the ids and show them as needing a download.
  Future<void> releaseDownloads(Set<String> ids) async {
    final preview = _downloaded;
    if (preview != null && ids.contains(preview.id)) {
      await closeDownloadPreview();
    }
    final dropped = {
      for (final layer in _layers)
        if (ids.contains(layer.id)) layer.id,
    };
    if (dropped.isEmpty) return;
    _layers.removeWhere((layer) => dropped.contains(layer.id));
    _changed();
    await _detach(dropped);
  }

  Future<void> _detach(Set<String> ids) {
    final backend = audio;
    final done = _transport.then((_) async {
      for (final id in ids) {
        _attached.remove(id);
        if (backend is! DownloadedAudioBackend) continue;
        try {
          await backend.detachDownloadLayer(id);
        } catch (error) {
          debugPrint('Sonvella downloaded layer release failed: $error');
        }
      }
    });
    _transport = done;
    return done;
  }

  void _applyMaster() {
    // The fade never starts before the timer does.
    final span = [
      sleepFadeSeconds * 1000,
      sleepLength?.inMilliseconds ?? sleepFadeSeconds * 1000,
    ].reduce((a, b) => a < b ? a : b);
    final fade = sleepEnd == null
        ? 1.0
        : (remaining.inMilliseconds / span).clamp(0.0, 1.0);
    audio.setMaster(master * fade);
  }

  void changeGain(int index, double value) {
    if (!value.isFinite) return;
    _tuneMix();
    _gains[index] = value.clamp(0.0, 1.0);
    _apply(index);
    _changed();
  }

  void updateGains(List<double> levels) {
    _scene = _beforeScene = null;
    _mixRain = null;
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
    _tuneMix();
    if (!muted.remove(index)) muted.add(index);
    _apply(index);
    _changed();
  }

  void resetMix() {
    // A scene goes back to how it was made, with every sound it lost.
    if (_scene case final scene?) {
      changeMaster(defaultMaster);
      unawaited(_changeRain(scene.rain ?? _rain, mix: scene.mix, scene: scene));
      return;
    }
    muted.clear();
    changeMaster(defaultMaster);
    updateGains(defaultGains);
  }

  List<double> get audibleLevels => [
    for (var i = 0; i < _gains.length; i++)
      if (muted.contains(i)) 0 else _gains[i],
  ];

  void saveMix(String name) {
    final mix = SavedMix.parse({
      'name': name,
      'levels': audibleLevels,
      'rain': _rain.asset,
      'sheltered': _sheltered,
      'at': _now().millisecondsSinceEpoch,
      'downloads': [
        for (final layer in _layers)
          MixDownload(layer.id, layer.level).toJson(),
      ],
    });
    _deletedMixes.remove(mix.name);
    final existing = mixes.indexWhere((m) => m.name == mix.name);
    if (existing >= 0) {
      mixes[existing] = mix;
    } else {
      if (mixes.length >= 40) throw const FormatException();
      mixes.add(mix);
    }
    // What sounds is this mix from now on, as it is after a restart.
    _loadedMix = mix;
    _mixRain = null;
    _changed();
    unawaited(ReviewPrompt.instance.moment());
  }

  Future<bool> loadMix(SavedMix mix) async {
    final loaded = await _changeRain(mix.rain ?? _rain, mix: mix);
    if (loaded && mixes.contains(mix)) {
      _loadedMix = mix;
      // Their own mix, played again.
      unawaited(ReviewPrompt.instance.moment());
      _notify();
    }
    return loaded;
  }

  SoundScene? _scene;

  /// The listener's own mix from before the scene. Leaving the scene for
  /// anything in the Library brings it back.
  SavedMix? _beforeScene;

  /// The scene that sounds. Its levels may be moved and sounds taken out of
  /// it; it is over once another mix, entry or journey takes its place.
  SoundScene? get playingScene =>
      _downloaded != null || _selectedLayer != null || _journeyGains != null
      ? null
      : _scene;

  /// Plays nothing yet: like [loadMix], the caller starts the sound.
  Future<bool> openScene(SoundScene scene) =>
      _changeRain(scene.rain ?? _rain, mix: scene.mix, scene: scene);

  Future<bool> _leaveScene() async {
    if (_scene == null) return true;
    final mix =
        _beforeScene ??
        SavedMix(
          'before',
          defaultGains,
          rain: RainEdition.rainfall,
          sheltered: true,
        );
    return _changeRain(mix.rain ?? _rain, mix: mix);
  }

  /// Whether every sound of [scene] can play on this device right now.
  Future<bool> sceneReady(SoundScene scene) async {
    for (final sound in scene.downloads) {
      final found = await _downloads?.lookup(sound.id);
      if (found?.track == null) return false;
    }
    return true;
  }

  Future<void> _skips = Future.value();

  /// "Next" on the lock screen, the notification and a headset: the next of
  /// the same kind (noise, recording of the collection, saved mix, scene),
  /// otherwise the next rain recording. It never needs the app's window.
  Future<void> playNext() => _skips = _skips
      .then((_) async {
        await settled;
        await _transport;
        if (_disposed) return;
        await _next();
        if (!_disposed && !playing && !playPending) await start();
      })
      .catchError((Object error) {
        debugPrint('Sonvella next sound: $error');
      });

  Future<void> _next() async {
    if (_downloaded case final current?) {
      final finder = _downloads;
      if (finder is SiblingResolver) {
        for (final id in (finder! as SiblingResolver).after(current.id)) {
          final track = (await finder.lookup(id)).track;
          if (track == null) continue;
          await playDownload(track);
          return;
        }
      }
      return seek(Duration.zero);
    }
    if (_journeyGains == null) {
      if (playingMix case final mix? when mixes.length > 1) {
        await loadMix(mixes[(mixes.indexOf(mix) + 1) % mixes.length]);
        return;
      }
      if (playingScene != null || heardLevel(0) == 0) {
        final at = _scene == null ? -1 : soundScenes.indexOf(_scene!);
        for (var i = 1; i <= soundScenes.length; i++) {
          final scene = soundScenes[(at + i) % soundScenes.length];
          if (!await sceneReady(scene)) continue;
          await openScene(scene);
          return;
        }
      }
    }
    final own = _mixRain ?? _rain;
    final next =
        RainEdition.values[(_rain.index + 1) % RainEdition.values.length];
    if (_journeyGains == null) {
      await listenToRain(next);
    } else if (await _changeRain(next)) {
      // A journey keeps its own levels; only the recording changes.
      _mixRain = next == own ? null : own;
      _changed();
    }
  }

  SavedMix? _loadedMix;

  /// The saved mix that is playing, so the player can call it by its name.
  /// Null as soon as something sounds different from what was saved.
  SavedMix? get playingMix {
    final mix = _loadedMix;
    return mix != null && mixes.contains(mix) && _sounds(mix) ? mix : null;
  }

  /// What is set now sounds exactly as [mix] was saved.
  bool _sounds(SavedMix mix) {
    if (_downloaded != null ||
        _selectedLayer != null ||
        _journeyGains != null ||
        muted.isNotEmpty ||
        (mix.rain ?? _rain) != _rain ||
        (mix.sheltered ?? _sheltered) != _sheltered ||
        !listEquals(mix.levels, _gains) ||
        mix.downloads.length != _layers.length) {
      return false;
    }
    for (final (i, layer) in _layers.indexed) {
      final saved = mix.downloads[i];
      if (saved.id != layer.id || saved.level != layer.level) return false;
    }
    return true;
  }

  /// Gives a saved mix a new name, keeping its sounds. The old name is
  /// deleted with a time stamp, so other devices drop it too. False when
  /// another mix already has the name.
  bool renameMix(SavedMix mix, String name) {
    name = name.trim();
    if (name == mix.name) return true;
    if (name.isEmpty || mixes.any((m) => m.name == name)) return false;
    final i = mixes.indexOf(mix);
    if (i < 0) return false;
    final at = _now().millisecondsSinceEpoch;
    mixes[i] = SavedMix.parse({...mix.toJson(), 'name': name, 'at': at});
    if (_loadedMix == mix) _loadedMix = mixes[i];
    _deletedMixes.remove(name);
    _deletedMixes[mix.name] = at;
    while (_deletedMixes.length > _maxDeletedMixes) {
      _deletedMixes.remove(_deletedMixes.keys.first);
    }
    _changed();
    return true;
  }

  /// Puts the saved mixes in the order of [names]; a name not listed
  /// keeps its place after them.
  void arrangeMixes(List<String> names) {
    final byName = {for (final m in mixes) m.name: m};
    final next = [
      for (final n in names) ?byName.remove(n),
      ...mixes.where((m) => byName.containsKey(m.name)),
    ];
    if (next.length != mixes.length) return;
    mixes
      ..clear()
      ..addAll(next);
    _changed();
  }

  void removeMix(SavedMix mix) {
    if (!mixes.remove(mix)) return;
    // The other devices remove it too; only this time-stamped delete does.
    _deletedMixes[mix.name] = _now().millisecondsSinceEpoch;
    while (_deletedMixes.length > _maxDeletedMixes) {
      _deletedMixes.remove(_deletedMixes.keys.first);
    }
    _changed();
  }

  void setSleep(Duration? duration) {
    _clock?.cancel();
    if (duration != null) sleepFinished = false;
    sleepEnd = duration == null ? null : _now().add(duration);
    sleepLength = duration;
    if (duration != null) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => checkSleep());
    }
    _applyMaster();
    _notify();
  }

  void setSleepFade(int seconds) {
    if (!sleepFades.contains(seconds) || seconds == sleepFadeSeconds) return;
    sleepFadeSeconds = seconds;
    _applyMaster();
    _changed();
  }

  void setCloseWhenDone(bool value) {
    if (value == closeWhenDone) return;
    closeWhenDone = value;
    _changed();
  }

  bool _sleptWell = false;

  /// The app is looked at again. After a sleep timer that ran to its end that
  /// is a good moment, counted once for each night, never while listening.
  void wokeUp() {
    if (!sleepFinished || !_sleptWell) return;
    _sleptWell = false;
    unawaited(ReviewPrompt.instance.moment());
  }

  void checkSleep() {
    if (sleepEnd == null) return;
    _applyMaster();
    if (remaining == Duration.zero) {
      _clock?.cancel();
      sleepEnd = null;
      sleepLength = null;
      sleepFinished = true;
      _sleptWell = true;
      final close = closeWhenDone;
      unawaited(
        pause().then((_) {
          if (!_disposed && close && sleepFinished) onSleepDone?.call();
        }),
      );
      return; // pause() already notified listeners.
    }
    _notify();
  }

  void _interrupted({bool temporary = false}) {
    // A second loss (the call is answered) keeps the first one's answer.
    _resumeAfterInterruption =
        temporary && (_resumeAfterInterruption || _wantAudio);
    unawaited(_request(false));
  }

  void _interruptionEnded() {
    // The clock may have slept with the app: a timer that ran out in the
    // meantime ends the wait here.
    checkSleep();
    if (!_resumeAfterInterruption || _disposed) return;
    _resumeAfterInterruption = false;
    _playHeld = false;
    unawaited(_request(true));
  }

  @override
  void dispose() {
    _disposed = true;
    _writeTimer?.cancel();
    _clock?.cancel();
    _returnTimer?.cancel();
    unawaited(_transport.then((_) => audio.close()));
    super.dispose();
  }
}
