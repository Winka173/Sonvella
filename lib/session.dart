import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_transport.dart';
import 'downloaded_layers.dart';
import 'rain_edition.dart';
import 'review_prompt.dart';
import 'sleep_program.dart';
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

/// Version 4 added `legacyMixAllowance` (preserving the prior 40-mix allowance
/// for upgraded installs while capping new free installs at 10) and custom
/// `sleepPrograms`; versions 1, 2 and 3 still restore.
const listeningVersion = 4;

/// Alias for schema version checks.
const listeningSchemaVersion = listeningVersion;

/// Free saved mix cap for new installs (Master §30.2).
const freeMixCap = 10;

/// Previous flat cap preserved for installs upgraded from schema v1/v2/v3.
const legacyFreeMixCap = 40;

/// Upper bound on settings JSON size so unlimited mixes restore safely.
const maxSettingsBytes = 4 * 1024 * 1024;

/// Thrown when adding a new saved mix exceeds the active free limit.
class MixLimitReached implements Exception {
  const MixLimitReached(this.limit);
  final int limit;
}

const _maxFavoriteDownloads = 500;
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
  List<double>? _sleepGains;
  List<double> get gains =>
      List.unmodifiable(_sleepGains ?? _journeyGains ?? _gains);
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
  final _favoriteDownloads = <String>{};

  /// Finds downloaded recordings; null where this device has no store packs.
  DownloadResolver? get downloads => _downloads;
  DownloadResolver? _downloads;
  set downloads(DownloadResolver? value) {
    _downloads = value;
    if (value != null && _layers.isNotEmpty) unawaited(refreshDownloadLayers());
  }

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
  final mixes = <SavedMix>[];
  final customSleepPrograms = <SleepProgram>[];
  bool _legacyMixAllowance = false;

  /// True for installs upgraded from schema v1/v2/v3, preserving their prior cap.
  bool get legacyMixAllowance => _legacyMixAllowance;

  /// Effective free saved-mix limit for this install (10 new, 40 upgraded).
  int get freeMixLimit => _legacyMixAllowance ? legacyFreeMixCap : freeMixCap;

  /// Whether saving a brand-new mix name is allowed under the current plan.
  bool canAddNewMix({required bool unlimited}) =>
      unlimited || mixes.length < freeMixLimit;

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

  /// The length the running sleep timer or program was set to; null when off.
  Duration? sleepLength;
  SleepProgram? _sleepProgram;
  DateTime? _sleepProgramStart;
  List<double>? _sleepProgramInitialLevels;
  RainEdition? _sleepProgramInitialRain;
  bool? _sleepProgramInitialSheltered;
  SleepScheduleState? _sleepScheduleState;
  RainEdition? _pendingSleepRain;

  SleepProgram? get activeSleepProgram => _sleepProgram;
  SleepScheduleState? get sleepProgramState => _sleepScheduleState;
  Duration get activeSleepFadeLength =>
      _sleepProgram?.effectiveFadeLength ?? Duration(seconds: sleepFadeSeconds);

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
  /// were pulled out.
  bool _resumeAfterInterruption = false;

  Duration get remaining {
    final time = sleepEnd?.difference(_now()) ?? Duration.zero;
    return time.isNegative ? Duration.zero : time;
  }

  /// Reads the saved state, or applies [value] (merged sync data) instead.
  Future<void> restore([String? value]) async {
    try {
      value ??= await preferences.read();
      if (value == null) return;
      if (value.length > maxSettingsBytes) throw const FormatException();
      final data = jsonDecode(value);
      if (data is! Map) throw const FormatException();
      final version = data['version'];
      if (version is! int || ![1, 2, 3, listeningVersion].contains(version)) {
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
      if (rawMixes is! List) {
        throw const FormatException();
      }
      final parsed = rawMixes.map(SavedMix.parse).toList();
      final layers = MixDownload.parseList(data['downloads']);

      final parsedPrograms = <SleepProgram>[];
      if (version >= 4 && data['sleepPrograms'] != null) {
        final rawPrograms = data['sleepPrograms'];
        if (rawPrograms is! List ||
            rawPrograms.length > maxCustomSleepPrograms) {
          throw const FormatException();
        }
        final seenIds = <String>{};
        for (final entry in rawPrograms) {
          final program = SleepProgram.parse(entry);
          if (!seenIds.add(program.id)) throw const FormatException();
          parsedPrograms.add(program);
        }
      }

      final rawLegacy = data['legacyMixAllowance'];
      if (rawLegacy != null && rawLegacy is! bool) {
        throw const FormatException();
      }
      final upgradedFromLegacy = version == 1 || version == 2 || version == 3;
      final legacyAllowance = upgradedFromLegacy || rawLegacy == true;

      // All validation succeeded: commit state atomically.
      _persisted = value;
      final favoriteDownloads = data['favoriteDownloads'];
      // A second restore (Drive brought newer settings) replaces, never adds.
      mixes.clear();
      customSleepPrograms.clear();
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
      _gains = version == 1 && listEquals(levels, previousDefaults)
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
      final fade = data['sleepFade'];
      sleepFadeSeconds = fade is int && sleepFades.contains(fade) ? fade : 20;
      closeWhenDone = data['closeWhenDone'] == true;
      locale = ['en', 'vi'].contains(data['locale'])
          ? data['locale'] as String
          : null;
      _legacyMixAllowance = legacyAllowance;
      mixes.addAll(parsed);
      customSleepPrograms.addAll(parsedPrograms);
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
      issue = null;
      _notify();
    } catch (_) {
      issue = 'restoreError';
      _notify();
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
        final parsedPrograms = <SleepProgram>[];
        if (data['sleepPrograms'] is List) {
          final rawPrograms = data['sleepPrograms'] as List;
          if (rawPrograms.length <= maxCustomSleepPrograms) {
            final seenIds = <String>{};
            for (final entry in rawPrograms) {
              final program = SleepProgram.parse(entry);
              if (seenIds.add(program.id)) parsedPrograms.add(program);
            }
          }
        }
        mixes
          ..clear()
          ..addAll(parsed);
        if (data.containsKey('sleepPrograms')) {
          customSleepPrograms
            ..clear()
            ..addAll(parsedPrograms);
        }
        if (data['legacyMixAllowance'] == true) {
          _legacyMixAllowance = true;
        }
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
    'sheltered': _sheltered,
    'rain': _rain.asset,
    'locale': locale,
    'sleepFade': sleepFadeSeconds,
    if (closeWhenDone) 'closeWhenDone': true,
    'muted': muted.toList(),
    'mixes': mixes.map((m) => m.toJson()).toList(),
    if (_deletedMixes.isNotEmpty) 'deletedMixes': _deletedMixes,
    'downloads': _layers.map((l) => l.saved.toJson()).toList(),
    'favoriteDownloads': _favoriteDownloads.toList(),
    'legacyMixAllowance': _legacyMixAllowance,
    'sleepPrograms': customSleepPrograms.map((p) => p.toJson()).toList(),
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
      _attached.clear();
      await audio.close();
      _downloaded = null;
      _notify();
    }
  }

  /// Back to the whole mix: leaves a single entry or a downloaded recording
  /// played alone.
  void selectMix() {
    if (_downloaded != null && !busy) unawaited(_changeRain(_rain));
    _selectEntry(null);
  }

  void _selectEntry(int? layer) {
    if (_selectedLayer != layer) {
      if (layer != null) {
        _journeyGains = null;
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
  int? get _soloLayer => _downloaded == null ? null : 0;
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
            await audio.resume(_interrupted, _interruptionEnded);
            playing = true;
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
            await audio.pause();
            playing = false;
          }
        }
      } catch (error) {
        debugPrint('Sonvella audio transport failed: $error');
        _wantAudio = false;
        playing = false;
        issue = 'playError';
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

  /// What layer [i] plays at before the master: mute, solo, a journey's ramp
  /// and a single-entry preview applied. The scene overlay reads it.
  double heardLevel(int i) {
    final preview = _soloLayer;
    final gain = (_sleepGains ?? _journeyGains ?? _gains)[i];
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
          _sheltered = mix.sheltered ?? _sheltered;
          muted.clear();
          solo = null;
          _selectedLayer = null;
          _journeyGains = null;
          _gains = List.of(mix.levels);
          _useLayers(mix.downloads);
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
    audio.setSheltered(_sheltered && _soloLayer == null && solo == null);
    for (var i = 0; i < layerFiles.length; i++) {
      _apply(i);
    }
    _layers.forEach(_applyDownload);
  }

  /// What a downloaded layer plays at before the master: silent while it
  /// cannot sound here, while one entry plays alone, or while a strand solos.
  double downloadLevel(DownloadLayer layer) =>
      !layer.ready || _soloLayer != null || solo != null ? 0 : layer.level;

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
    if (_downloaded != null) await _changeRain(_rain);
    _selectEntry(null);
    await refreshDownloadLayers();
    _changed();
    return layer.ready ? LayerResult.added : LayerResult.failed;
  }

  void changeDownloadGain(String id, double value) {
    if (!value.isFinite) return;
    final i = _layers.indexWhere((layer) => layer.id == id);
    if (i < 0) return;
    selectMix();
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
    final double fade;
    if (_sleepScheduleState != null) {
      fade = _sleepScheduleState!.masterFade;
    } else if (sleepEnd == null) {
      fade = 1.0;
    } else {
      // The fade never starts before the timer does.
      final span = [
        sleepFadeSeconds * 1000,
        sleepLength?.inMilliseconds ?? sleepFadeSeconds * 1000,
      ].reduce((a, b) => a < b ? a : b);
      fade = (remaining.inMilliseconds / span).clamp(0.0, 1.0);
    }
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

  void saveMix(String name, {bool unlimited = false}) {
    final mix = SavedMix.parse({
      'name': name,
      'levels': audibleLevels,
      'rain': _rain.asset,
      'sheltered': _sheltered,
      'at': _now().millisecondsSinceEpoch,
      'downloads': [
        for (final layer in _layers)
          MixDownload(layer.id, solo == null ? layer.level : 0).toJson(),
      ],
    });
    _deletedMixes.remove(mix.name);
    final existing = mixes.indexWhere((m) => m.name == mix.name);
    if (existing >= 0) {
      mixes[existing] = mix;
    } else {
      if (!unlimited && mixes.length >= freeMixLimit) {
        throw MixLimitReached(freeMixLimit);
      }
      mixes.add(mix);
    }
    _changed();
    unawaited(ReviewPrompt.instance.moment());
  }

  Future<bool> loadMix(SavedMix mix) =>
      _changeRain(mix.rain ?? _rain, mix: mix);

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
    _deletedMixes.remove(name);
    _deletedMixes[mix.name] = at;
    while (_deletedMixes.length > _maxDeletedMixes) {
      _deletedMixes.remove(_deletedMixes.keys.first);
    }
    _changed();
    return true;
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

  void saveSleepProgram(SleepProgram program) {
    final validated = SleepProgram.parse(program.toJson());
    final existing = customSleepPrograms.indexWhere(
      (p) => p.id == validated.id,
    );
    if (existing >= 0) {
      customSleepPrograms[existing] = validated;
    } else {
      if (customSleepPrograms.length >= maxCustomSleepPrograms) {
        throw const FormatException('Too many custom sleep programs');
      }
      customSleepPrograms.add(validated);
    }
    _changed();
  }

  void removeSleepProgram(String id) {
    customSleepPrograms.removeWhere((p) => p.id == id);
    if (_sleepProgram?.id == id) {
      setSleep(null);
    }
    _changed();
  }

  void _clearSleepProgramState() {
    _sleepProgram = null;
    _sleepProgramStart = null;
    _sleepProgramInitialLevels = null;
    _sleepProgramInitialRain = null;
    _sleepProgramInitialSheltered = null;
    _sleepScheduleState = null;
    _pendingSleepRain = null;
    if (_sleepGains != null) {
      _sleepGains = null;
      _applyLayers();
    }
  }

  void setSleep(Duration? duration) {
    _clock?.cancel();
    _clearSleepProgramState();
    sleepEnd = duration == null ? null : _now().add(duration);
    sleepLength = duration;
    if (duration != null) {
      _clock = Timer.periodic(const Duration(seconds: 1), (_) => checkSleep());
    }
    _applyMaster();
    _notify();
  }

  void startSleepProgram(SleepProgram program) {
    _clock?.cancel();
    _clearSleepProgramState();
    final now = _now();
    _sleepProgram = program;
    _sleepProgramStart = now;
    _sleepProgramInitialLevels = List.of(_gains);
    _sleepProgramInitialRain = _rain;
    _sleepProgramInitialSheltered = _sheltered;
    sleepLength = program.totalDuration;
    sleepEnd = now.add(program.totalDuration);
    _selectedLayer = null;
    solo = null;
    _evaluateSleepProgram(now);
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => checkSleep());
    _notify();
  }

  void _evaluateSleepProgram(DateTime now) {
    final program = _sleepProgram;
    final started = _sleepProgramStart;
    if (program == null || started == null) return;
    final elapsed = now.difference(started);
    final state = program.evaluate(
      elapsed,
      initialLevels: _sleepProgramInitialLevels ?? _gains,
      initialRain: _sleepProgramInitialRain ?? _rain,
      initialSheltered: _sleepProgramInitialSheltered ?? _sheltered,
    );
    _sleepScheduleState = state;
    _sleepGains = state.levels;
    if (_sheltered != state.sheltered) {
      _sheltered = state.sheltered;
    }
    if (_rain != state.rain && _pendingSleepRain != state.rain) {
      _switchSleepRain(state.rain);
    }
    _applyLayers();
    _applyMaster();
  }

  void _switchSleepRain(RainEdition edition) {
    _pendingSleepRain = edition;
    _transport = _transport.then((_) async {
      if (_disposed || _sleepProgram == null || _pendingSleepRain != edition) {
        return;
      }
      try {
        await audio.useRain(edition);
        if (_disposed) return;
        _rain = edition;
        _downloaded = null;
        _applyLayers();
        _notify();
      } catch (error) {
        debugPrint('Sonvella sleep program rain change failed: $error');
      } finally {
        if (_pendingSleepRain == edition) _pendingSleepRain = null;
      }
    });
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

  void checkSleep() {
    if (sleepEnd == null) return;
    if (_sleepProgram != null) {
      _evaluateSleepProgram(_now());
      if (_sleepScheduleState?.finished == true) {
        _clock?.cancel();
        _clearSleepProgramState();
        sleepEnd = null;
        sleepLength = null;
        _resumeAfterInterruption = false;
        _applyMaster();
        unawaited(pause());
        if (closeWhenDone) onSleepDone?.call();
      }
      _notify();
      return;
    }
    _applyMaster();
    if (remaining == Duration.zero) {
      _clock?.cancel();
      sleepEnd = null;
      sleepLength = null;
      _resumeAfterInterruption = false;
      unawaited(pause());
      if (closeWhenDone) onSleepDone?.call();
    }
    _notify();
  }

  void _interrupted() {
    _resumeAfterInterruption = playing || _wantAudio;
    unawaited(pause());
  }

  void _interruptionEnded() {
    if (!_resumeAfterInterruption || _disposed) return;
    _resumeAfterInterruption = false;
    if (!playing && !_wantAudio) unawaited(start());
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
