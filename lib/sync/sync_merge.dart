import 'dart:convert';

import 'drive_folder.dart';

/// Newest listening-state version this build reads (see `session.dart`).
const syncedListeningVersion = 4;

/// Newest rituals-state version this build reads (see `rituals_view.dart`).
const syncedRitualsVersion = 1;

const _listeningKey = 'sonvella.listening.v1';
const _ritualsKey = 'sonvella.rituals.v1';
const _maxTombstones = 200;
const _maxHistory = 40;

/// Three-way merge of one opaque value: what this device has, what both
/// sides had after the last sync, and what Drive has now. A change on one
/// side wins; when both changed it keeps this device's value.
String? mergeValue(String? local, String? base, String? remote) {
  if (local == remote) return local;
  if (local == base) return remote;
  return local;
}

/// Merges one synced value record by record, so sync never empties another
/// device: a saved mix or a finished focus session missing on one side is
/// taken from the other, never deleted. Only a deliberate delete travels
/// (a mix's tombstone in `deletedMixes`, the rituals' `cleared` time).
/// Settings (levels, lengths) merge field by field and this device wins a
/// clash.
///
/// [base] is null when this device joins: its first sync, or the first after
/// sync was off. Then records from both sides are kept and Drive's settings
/// win, so a new phone's defaults never overwrite the listener's.
///
/// Throws [DriveException] when Drive holds a state from a newer version of
/// Sonvella: applying or overwriting it could lose what that version keeps.
String? mergeSynced(String key, String? local, String? base, String? remote) {
  final version = switch (key) {
    _listeningKey => ('version', syncedListeningVersion),
    _ritualsKey => ('v', syncedRitualsVersion),
    _ => null,
  };
  if (version == null) return _opaque(local, base, remote);
  final (field, newest) = version;
  final r = _map(remote);
  final rv = r?[field];
  if (rv is int && rv > newest) {
    throw const DriveException(DriveFailure.other, 'newer Sonvella data');
  }
  final l = _map(local);
  if (l == null || r == null || l[field] is! int || rv is! int) {
    return _opaque(local, base, remote);
  }
  if (_same(l, r)) return local;
  var b = _map(base);
  if (b != null && b[field] is! int) b = null;
  final merged = key == _listeningKey ? _listening(l, b, r) : _rituals(l, b, r);
  if (_same(merged, r)) return remote;
  if (_same(merged, l)) return local;
  return jsonEncode(merged);
}

String? _opaque(String? local, String? base, String? remote) =>
    base == null ? remote ?? local : mergeValue(local, base, remote);

Map<String, Object?>? _map(String? raw) {
  if (raw == null) return null;
  try {
    final value = jsonDecode(raw);
    return value is Map<String, Object?> ? value : null;
  } catch (_) {
    return null;
  }
}

bool _same(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _same(a[k], b[k]));
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_same(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

/// Field-by-field merge of settings. Joining takes Drive's value.
Map<String, Object?> _fields(
  Map<String, Object?> l,
  Map<String, Object?>? b,
  Map<String, Object?> r,
  Set<String> skip,
) => {
  for (final k in {...l.keys, ...r.keys})
    if (!skip.contains(k))
      k: switch ((l.containsKey(k), r.containsKey(k))) {
        (true, false) => l[k],
        (false, _) => r[k],
        _ when _same(l[k], r[k]) => l[k],
        _ when b == null => r[k],
        _ when _same(l[k], b[k]) => r[k],
        _ => l[k],
      },
};

const _listeningRecords = {
  'version',
  'mixes',
  'deletedMixes',
  'favorite',
  'favoriteLayers',
  'favoriteDownloads',
  'legacyMixAllowance',
  'sleepPrograms',
};

Map<String, Object?> _listening(
  Map<String, Object?> l,
  Map<String, Object?>? b,
  Map<String, Object?> r,
) {
  final out = _fields(l, b, r, _listeningRecords);
  out['version'] = [
    l['version'] as int,
    r['version'] as int,
  ].reduce((x, y) => x > y ? x : y);

  // Tombstones: a mix removed on purpose, by name, with the time.
  final tombs = <String, int>{};
  for (final side in [l, r]) {
    final raw = side['deletedMixes'];
    if (raw is! Map) continue;
    for (final e in raw.entries) {
      final at = e.value;
      if (e.key is String && at is int && at > (tombs[e.key] ?? -1)) {
        tombs[e.key as String] = at;
      }
    }
  }

  Map<String, Map<String, Object?>> byName(Map<String, Object?>? side) => {
    for (final m in (side?['mixes'] as List?) ?? const [])
      if (m is Map<String, Object?> && m['name'] is String)
        m['name'] as String: m,
  };
  final lm = byName(l), rm = byName(r), bm = b == null ? null : byName(b);
  int at(Map<String, Object?> m) => m['at'] is int ? m['at'] as int : 0;
  final mixes = <Map<String, Object?>>[];
  for (final name in {...lm.keys, ...rm.keys}) {
    final mine = lm[name], theirs = rm[name];
    final Map<String, Object?> pick;
    if (mine == null || theirs == null) {
      pick = (mine ?? theirs)!;
    } else if (_same(mine, theirs)) {
      pick = mine;
    } else if (at(mine) != at(theirs) && at(mine) > 0 && at(theirs) > 0) {
      pick = at(mine) > at(theirs) ? mine : theirs;
    } else if (bm == null) {
      pick = theirs;
    } else {
      pick = _same(mine, bm[name]) ? theirs : mine;
    }
    final gone = tombs[name];
    if (gone != null && gone >= at(pick)) continue;
    mixes.add(pick);
  }
  out['mixes'] = mixes;
  if (tombs.isNotEmpty) {
    final kept = tombs.entries.toList()
      ..sort((x, y) => y.value.compareTo(x.value));
    out['deletedMixes'] = {
      for (final e in kept.take(_maxTombstones)) e.key: e.value,
    };
  }
  for (final k in ['favoriteLayers', 'favoriteDownloads']) {
    if (l.containsKey(k) || r.containsKey(k)) {
      out[k] = _set(l[k], b?[k], r[k], joining: b == null);
    }
  }
  // The soundscape's own favourite is a record too: joining keeps it when
  // either side has it, like the favourite sets.
  if (l.containsKey('favorite') || r.containsKey('favorite')) {
    final mine = l['favorite'] == true, theirs = r['favorite'] == true;
    out['favorite'] = b == null
        ? mine || theirs
        : mine == theirs || mine == (b['favorite'] == true)
        ? theirs
        : mine;
  }
  if (l.containsKey('legacyMixAllowance') ||
      r.containsKey('legacyMixAllowance')) {
    out['legacyMixAllowance'] =
        l['legacyMixAllowance'] == true || r['legacyMixAllowance'] == true;
  }
  if (l.containsKey('sleepPrograms') || r.containsKey('sleepPrograms')) {
    Map<String, Map<String, Object?>> byId(Map<String, Object?>? side) => {
      for (final p in (side?['sleepPrograms'] as List?) ?? const [])
        if (p is Map<String, Object?> && p['id'] is String)
          p['id'] as String: p,
    };
    final lp = byId(l), rp = byId(r), bp = b == null ? null : byId(b);
    final programs = <Map<String, Object?>>[];
    for (final id in {...lp.keys, ...rp.keys}) {
      final mine = lp[id], theirs = rp[id];
      if (mine != null && theirs != null) {
        if (_same(mine, theirs)) {
          programs.add(mine);
        } else if (bp == null) {
          programs.add(theirs);
        } else {
          programs.add(_same(mine, bp[id]) ? theirs : mine);
        }
      } else if (mine != null) {
        if (bp == null || !bp.containsKey(id)) programs.add(mine);
      } else if (theirs != null) {
        if (bp == null || !bp.containsKey(id)) programs.add(theirs);
      }
    }
    out['sleepPrograms'] = programs.take(40).toList();
  }
  return out;
}

/// A favourite added on either side stays; one that was there at the last
/// sync and is gone on one side was removed there on purpose.
List<Object?> _set(Object? l, Object? b, Object? r, {required bool joining}) {
  final mine = l is List ? l : const [];
  final theirs = r is List ? r : const [];
  final before = b is List ? b : const [];
  if (joining) return [...mine, ...theirs.where((x) => !mine.contains(x))];
  return [
    for (final x in mine)
      if (theirs.contains(x) || !before.contains(x)) x,
    for (final x in theirs)
      if (!mine.contains(x) && !before.contains(x)) x,
  ];
}

const _ritualRecords = {'v', 'history', 'cleared'};

Map<String, Object?> _rituals(
  Map<String, Object?> l,
  Map<String, Object?>? b,
  Map<String, Object?> r,
) {
  final out = _fields(l, b, r, _ritualRecords);
  out['v'] = l['v'];
  DateTime? time(Object? raw) =>
      raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
  final clearedTimes = [
    for (final side in [l, r]) ?time(side['cleared']),
  ]..sort();
  final cleared = clearedTimes.isEmpty ? null : clearedTimes.last;
  final rows = <String, Map<String, Object?>>{};
  for (final side in [l, r]) {
    for (final row in (side['history'] as List?) ?? const []) {
      if (row is! Map<String, Object?>) continue;
      final at = time(row['at']);
      if (at == null) continue;
      // A row finished after the clear stays even if it started before.
      final done = time(row['done']) ?? at;
      if (cleared != null && !done.isAfter(cleared)) continue;
      rows.putIfAbsent('${row['at']}|${row['tag']}', () => row);
    }
  }
  final history = rows.values.toList()
    ..sort((x, y) => time(y['at'])!.compareTo(time(x['at'])!));
  out['history'] = history.take(_maxHistory).toList();
  if (cleared != null) {
    out['cleared'] = clearedTimes.last == time(l['cleared'])
        ? l['cleared']
        : r['cleared'];
  }
  return out;
}
