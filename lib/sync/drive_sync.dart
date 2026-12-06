import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'drive_folder.dart';
import 'sync_merge.dart';

export 'sync_merge.dart' show mergeValue;

enum DriveSyncPhase { unsupported, off, working, ready, failed }

/// The preferences that travel between devices: saved mixes and listening
/// settings, and rituals. Audio packs never do; the store downloads them.
const syncedKeys = ['sonvella.listening.v1', 'sonvella.rituals.v1'];

const syncFileName = 'sonvella-sync.json';
const _schema = 1;
const _enabledKey = 'sonvella.sync.drive';
const _baseKey = 'sonvella.sync.base';
const _lastKey = 'sonvella.sync.last';

/// Small key-value view of the device's preferences, so tests can swap it.
abstract interface class SyncPrefs {
  Future<String?> get(String key);
  Future<void> set(String key, String? value);
}

class DevicePrefs implements SyncPrefs {
  DevicePrefs() : _p = SharedPreferencesAsync();
  final SharedPreferencesAsync _p;
  @override
  Future<String?> get(String key) => _p.getString(key);
  @override
  Future<void> set(String key, String? value) =>
      value == null ? _p.remove(key) : _p.setString(key, value);
}

/// Keeps [syncedKeys] in one JSON file in the listener's Drive app folder.
/// Listening never needs it; it is off until the listener connects.
class DriveSyncController extends ChangeNotifier with WidgetsBindingObserver {
  DriveSyncController({
    DriveAuth auth = const GoogleDriveAuth(),
    AppFolder? folder,
    SyncPrefs? prefs,
    DateTime Function()? clock,
    this.onApplied,
  }) : _auth = auth,
       _folder = folder ?? DriveAppFolder(auth: auth),
       _prefs = prefs ?? DevicePrefs(),
       _clock = clock ?? DateTime.now,
       phase = auth.supported ? DriveSyncPhase.off : DriveSyncPhase.unsupported;

  final DriveAuth _auth;
  final AppFolder _folder;
  final SyncPrefs _prefs;
  final DateTime Function() _clock;

  /// Called with the keys Drive changed on this device, so the screens that
  /// own them can reload.
  final void Function(Set<String> keys)? onApplied;

  DriveSyncPhase phase;
  DateTime? lastSync;
  String? account;
  String? error;
  DriveFailure? failure;

  Future<void>? _running;
  bool _observing = false;

  /// The longest a sync pass may take before it is shown as offline.
  static const watchdog = Duration(minutes: 3);

  /// Reads whether sync is on; when it is, syncs once and again whenever the
  /// app returns to or leaves the foreground.
  Future<void> start() async {
    if (phase == DriveSyncPhase.unsupported) return;
    final last = await _prefs.get(_lastKey);
    lastSync = last == null ? null : DateTime.tryParse(last);
    if (await _prefs.get(_enabledKey) != 'on') {
      phase = DriveSyncPhase.off;
      notifyListeners();
      return;
    }
    _observe();
    await syncNow();
  }

  void _observe() {
    if (_observing) return;
    WidgetsBinding.instance.addObserver(this);
    _observing = true;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed ||
        state == AppLifecycleState.paused) {
      unawaited(syncNow());
    }
  }

  Future<void> connect() async {
    if (phase == DriveSyncPhase.unsupported) return;
    phase = DriveSyncPhase.working;
    error = null;
    notifyListeners();
    try {
      account = await _auth.authorize().timeout(
        const Duration(minutes: 5),
        onTimeout: () => throw const DriveException(DriveFailure.canceled),
      );
    } catch (e) {
      // Closing Google's sheet is a choice, not a failure; anything else
      // (for example an OAuth client that does not match the app's
      // signature) is said in Settings instead of silently staying off.
      debugPrint('Drive connect failed: $e');
      phase = DriveSyncPhase.off;
      error = e is DriveException && e.failure == DriveFailure.canceled
          ? null
          : '$e';
      notifyListeners();
      return;
    }
    // Turning sync on always joins: a base left from an earlier time would
    // read the records it lists and this device lacks as deleted here.
    await _prefs.set(_baseKey, null);
    await _prefs.set(_enabledKey, 'on');
    _observe();
    await syncNow();
  }

  Future<void> disconnect() async {
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    _observing = false;
    await _auth.revoke();
    await _prefs.set(_enabledKey, null);
    await _prefs.set(_baseKey, null);
    await _prefs.set(_lastKey, null);
    phase = DriveSyncPhase.off;
    account = null;
    lastSync = null;
    error = null;
    failure = null;
    notifyListeners();
  }

  Future<void> syncNow() {
    if (phase == DriveSyncPhase.unsupported) return Future.value();
    return _running ??= _sync().whenComplete(() => _running = null);
  }

  Future<void> _sync() async {
    if (await _prefs.get(_enabledKey) != 'on') return;
    phase = DriveSyncPhase.working;
    notifyListeners();
    try {
      // A change made here while a round runs is kept and sent next round.
      // The whole pass gives up after [watchdog] instead of staying on
      // "Syncing…" (Handy apps had that bug, owner 06/12).
      await () async {
        for (var round = 0; round < 3; round++) {
          for (var attempt = 0; ; attempt++) {
            try {
              await _once();
              break;
            } on DriveConflict {
              if (attempt >= 2) rethrow;
            }
          }
          if (!_again) break;
        }
      }().timeout(
        watchdog,
        onTimeout: () =>
            throw const DriveException(DriveFailure.offline, 'timed out'),
      );
      lastSync = _clock();
      await _prefs.set(_lastKey, lastSync!.toIso8601String());
      phase = DriveSyncPhase.ready;
      error = null;
      failure = null;
    } on DriveException catch (e) {
      phase = DriveSyncPhase.failed;
      failure = e.failure;
      error = '$e';
    } catch (e) {
      phase = DriveSyncPhase.failed;
      failure = DriveFailure.other;
      error = '$e';
    }
    notifyListeners();
  }

  bool _again = false;

  /// One round. Records merge one by one (see [mergeSynced]): what one side
  /// lacks is taken from the other, never deleted, so a new or reconnected
  /// device joins instead of emptying Drive.
  Future<void> _once() async {
    _again = false;
    final remoteFile = await _folder.read(syncFileName);
    final remote = remoteFile == null
        ? const <String, String?>{}
        : _decode(remoteFile.bytes);
    // No base (first sync, or the first after sync was off): join.
    final base = _decodeMap(await _prefs.get(_baseKey));
    final local = {for (final k in syncedKeys) k: await _prefs.get(k)};
    final merged = {
      for (final k in syncedKeys)
        k: mergeSynced(k, local[k], base[k], remote[k]),
    };
    final push =
        remoteFile == null || syncedKeys.any((k) => merged[k] != remote[k]);
    if (push) {
      final body = jsonEncode({
        'schema': _schema,
        'app': 'sonvella',
        'updatedAt': _clock().toUtc().toIso8601String(),
        'values': {
          for (final k in syncedKeys)
            if (merged[k] != null) k: merged[k],
        },
      });
      await _folder.write(
        syncFileName,
        Uint8List.fromList(utf8.encode(body)),
        ifMatch: remoteFile?.version,
      );
    }
    // The listener may have changed something while Drive was busy. Such a
    // key is not overwritten; it keeps its old base so the next round merges
    // the new change with what Drive now has.
    final nextBase = <String, String?>{};
    final pull = <String>{};
    for (final k in syncedKeys) {
      if (await _prefs.get(k) != local[k]) {
        nextBase[k] = base[k];
        _again = true;
        continue;
      }
      nextBase[k] = merged[k];
      if (merged[k] != local[k]) {
        await _prefs.set(k, merged[k]);
        pull.add(k);
      }
    }
    await _prefs.set(_baseKey, jsonEncode(nextBase));
    if (pull.isNotEmpty) onApplied?.call(pull);
  }

  /// The values in a sync file; a file from a newer schema or another app is
  /// refused rather than half-read.
  static Map<String, String?> _decode(Uint8List bytes) {
    final json = jsonDecode(utf8.decode(bytes));
    if (json is! Map || json['app'] != 'sonvella') {
      throw const DriveException(DriveFailure.other, 'not a Sonvella file');
    }
    if (json['schema'] is! int || (json['schema'] as int) > _schema) {
      throw const DriveException(DriveFailure.other, 'newer sync format');
    }
    final values = json['values'];
    if (values is! Map) return const {};
    return {
      for (final k in syncedKeys)
        if (values[k] is String) k: values[k] as String,
    };
  }

  static Map<String, String?> _decodeMap(String? raw) {
    if (raw == null) return const {};
    try {
      final m = jsonDecode(raw);
      if (m is Map) {
        return {
          for (final e in m.entries)
            if (e.value is String || e.value == null)
              '${e.key}': e.value as String?,
        };
      }
    } catch (_) {}
    return const {};
  }

  @override
  void dispose() {
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
