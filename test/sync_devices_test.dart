import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/session.dart';
import 'package:sonvella/sync/drive_folder.dart';
import 'package:sonvella/sync/drive_sync.dart';
import 'package:sonvella/sync/sync_merge.dart';

import 'drive_sync_test.dart' show FakeAuth, MemoryFolder, MemoryPrefs;
import 'harness.dart' show FakeAudio;

const listeningKey = 'sonvella.listening.v1';
const ritualsKey = 'sonvella.rituals.v1';

/// The session's storage on a device: the same preferences sync reads.
class PrefsStore implements SettingsStore {
  PrefsStore(this.prefs);
  final MemoryPrefs prefs;
  @override
  Future<String?> read() async => prefs.values[listeningKey];
  @override
  Future<void> write(String value) async => prefs.values[listeningKey] = value;
}

/// One phone or tablet: its preferences, its listening session and its sync,
/// all sharing one Drive folder with the other devices.
class Device {
  Device(this.folder) {
    session = ListeningSession(
      FakeAudio(),
      PrefsStore(prefs),
      // One clock for all devices, a minute per reading.
      now: () => DateTime.utc(2026, 11, 28, 9).add(Duration(minutes: ++_tick)),
    );
    sync = DriveSyncController(
      auth: FakeAuth(),
      folder: folder,
      prefs: prefs,
      onApplied: (keys) {
        if (keys.contains(listeningKey)) adopted = session.adoptSynced();
      },
    );
  }
  final MemoryFolder folder;
  final prefs = MemoryPrefs();
  late final ListeningSession session;
  late final DriveSyncController sync;
  Future<void> adopted = Future.value();
  static int _tick = 0;

  Future<void> save(String name) {
    session.saveMix(name);
    return session.flush();
  }

  Future<void> connect() async {
    await sync.connect();
    await adopted;
  }

  Future<void> syncNow() async {
    await session.flush();
    await sync.syncNow();
    await adopted;
  }

  Set<String> get names => {for (final m in session.mixes) m.name};
}

Set<String> driveMixes(MemoryFolder folder) {
  final raw = folder.values[listeningKey] as String;
  return {
    for (final m in (jsonDecode(raw) as Map)['mixes'] as List)
      (m as Map)['name'] as String,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryFolder folder;
  setUp(() => folder = MemoryFolder());

  test('mixes made on each device appear on the other, even when both '
      'changed since the last sync', () async {
    final phone = Device(folder);
    final tablet = Device(folder);
    await phone.save('Phone A');
    await phone.connect();
    await tablet.connect();
    expect(tablet.names, {'Phone A'});

    // Both devices change things before either syncs again.
    tablet.session.changeGain(1, .5);
    await tablet.save('Tablet B');
    phone.session.changeGain(0, .2);
    await phone.save('Phone C');

    await phone.syncNow();
    await tablet.syncNow();
    await phone.syncNow();
    const all = {'Phone A', 'Tablet B', 'Phone C'};
    expect(phone.names, all);
    expect(tablet.names, all);
    expect(driveMixes(folder), all);
  });

  test('a fresh install joins: its own mixes and the Drive copy both stay, '
      'and the other device keeps everything', () async {
    final phone = Device(folder);
    await phone.save('Phone A');
    await phone.connect();

    final tablet = Device(folder);
    await tablet.save('Made before connecting');
    await tablet.connect();
    expect(tablet.names, {'Phone A', 'Made before connecting'});
    expect(driveMixes(folder), {'Phone A', 'Made before connecting'});

    await phone.syncNow();
    expect(phone.names, {'Phone A', 'Made before connecting'});
  });

  test('a soundscape favourite made before connecting survives joining, '
      'and a later unfavourite travels', () async {
    final phone = Device(folder);
    await phone.save('Phone A');
    await phone.connect();

    // Device test 29/11: the tablet's favourite was lost on connect because
    // joining took Drive's `favorite: false` like a setting.
    final tablet = Device(folder);
    tablet.session.toggleFavorite();
    await tablet.session.flush();
    await tablet.connect();
    expect(tablet.session.isFavorite(null), isTrue);
    await phone.syncNow();
    expect(phone.session.isFavorite(null), isTrue);

    phone.session.toggleFavorite();
    await phone.syncNow();
    await tablet.syncNow();
    expect(tablet.session.isFavorite(null), isFalse);
  });

  test('reinstalling with an empty library brings the mixes back and the '
      'other device keeps them', () async {
    final phone = Device(folder);
    await phone.save('One');
    await phone.save('Two');
    await phone.connect();

    final reinstalled = Device(folder);
    await reinstalled.connect();
    expect(reinstalled.names, {'One', 'Two'});
    await phone.syncNow();
    expect(phone.names, {'One', 'Two'});
    expect(driveMixes(folder), {'One', 'Two'});
  });

  test('disconnect and connect again merges what changed meanwhile', () async {
    final phone = Device(folder);
    final tablet = Device(folder);
    await phone.save('Shared');
    await phone.connect();
    await tablet.connect();

    await phone.sync.disconnect();
    await phone.save('While off');
    await tablet.save('On the tablet');
    await tablet.syncNow();

    await phone.connect();
    await tablet.syncNow();
    const all = {'Shared', 'While off', 'On the tablet'};
    expect(phone.names, all);
    expect(tablet.names, all);
    expect(driveMixes(folder), all);
  });

  test('turning sync on drops a base left over from an earlier time', () async {
    final phone = Device(folder);
    await phone.save('Kept');
    await phone.connect();

    final tablet = Device(folder);
    // A base claiming 'Kept' was seen and is gone here would delete it.
    tablet.prefs.values['sonvella.sync.base'] = jsonEncode({
      listeningKey: folder.values[listeningKey],
    });
    await tablet.connect();
    expect(tablet.names, {'Kept'});
    expect(driveMixes(folder), {'Kept'});
  });

  test('a deliberate delete reaches the other device', () async {
    final phone = Device(folder);
    final tablet = Device(folder);
    await phone.save('Keep');
    await phone.save('Drop');
    await phone.connect();
    await tablet.connect();

    tablet.session.removeMix(
      tablet.session.mixes.firstWhere((m) => m.name == 'Drop'),
    );
    await tablet.syncNow();
    await phone.syncNow();
    expect(phone.names, {'Keep'});
    expect(driveMixes(folder), {'Keep'});

    // Saving the same name again later brings it back everywhere.
    await phone.save('Drop');
    await phone.syncNow();
    await tablet.syncNow();
    expect(tablet.names, {'Keep', 'Drop'});
  });

  test(
    'a renamed mix keeps its sounds and is renamed on the other device',
    () async {
      final phone = Device(folder);
      final tablet = Device(folder);
      await phone.save('Desk');
      await phone.save('Night');
      await phone.connect();
      await tablet.connect();

      final desk = phone.session.mixes.firstWhere((m) => m.name == 'Desk');
      // A name another mix has is refused; an empty one too.
      expect(phone.session.renameMix(desk, 'Night'), isFalse);
      expect(phone.session.renameMix(desk, '  '), isFalse);
      expect(phone.session.renameMix(desk, ' Reading '), isTrue);
      final reading = phone.session.mixes.firstWhere(
        (m) => m.name == 'Reading',
      );
      expect(reading.levels, desk.levels);
      expect(phone.names, {'Reading', 'Night'});

      await phone.syncNow();
      await tablet.syncNow();
      expect(tablet.names, {'Reading', 'Night'});
      expect(driveMixes(folder), {'Reading', 'Night'});
    },
  );

  test('a mix saved while a sync is under way is not undone', () async {
    final phone = Device(folder);
    final tablet = Device(folder);
    await phone.save('Shared');
    await phone.connect();
    await tablet.connect();
    await tablet.save('From the tablet');
    await tablet.syncNow();

    // The phone pulls the tablet's mix; while its write is in flight the
    // listener saves a new mix.
    folder.beforeWrite = () => phone.session.saveMix('Mid-sync');
    phone.session.changeGain(0, .1);
    await phone.syncNow();
    await phone.syncNow();
    const all = {'Shared', 'From the tablet', 'Mid-sync'};
    expect(phone.names, all);
    expect(driveMixes(folder), all);
    await tablet.syncNow();
    expect(tablet.names, all);
  });

  test('adopting Drive data keeps a mix saved a moment ago', () async {
    final prefs = MemoryPrefs();
    final session = ListeningSession(FakeAudio(), PrefsStore(prefs));
    session.saveMix('Before');
    await session.flush();
    final remote = jsonDecode(prefs.values[listeningKey]!) as Map;
    (remote['mixes'] as List).add({
      'name': 'From Drive',
      'levels': [.5, .5, .5],
    });
    session.saveMix('Not yet written'); // its write is still pending
    prefs.values[listeningKey] = jsonEncode(remote);
    await session.adoptSynced();
    expect(
      {for (final m in session.mixes) m.name},
      {'Before', 'From Drive', 'Not yet written'},
    );
    await session.flush();
    expect(prefs.values[listeningKey], contains('Not yet written'));
  });

  test('while sound plays, Drive mixes arrive and levels stay put', () async {
    final prefs = MemoryPrefs();
    final session = ListeningSession(FakeAudio(), PrefsStore(prefs));
    await session.start();
    expect(session.playing, isTrue);
    await session.flush();
    final remote = jsonDecode(prefs.values[listeningKey]!) as Map;
    remote['levels'] = [.1, .1, .1];
    (remote['mixes'] as List).add({
      'name': 'From Drive',
      'levels': [.5, .5, .5],
    });
    prefs.values[listeningKey] = jsonEncode(remote);
    await session.adoptSynced();
    expect(session.gains, defaultGains);
    expect(session.mixes.single.name, 'From Drive');
    await session.flush();
    expect(prefs.values[listeningKey], contains('From Drive'));
  });

  test('a listening state from a newer version is refused, not applied', () {
    final mine = jsonEncode({'version': 3, 'mixes': <Object>[]});
    final newer = jsonEncode({'version': 99, 'mixes': <Object>[]});
    expect(
      () => mergeSynced(listeningKey, mine, mine, newer),
      throwsA(isA<DriveException>()),
    );
  });

  test('rituals history from both devices is kept; clearing it travels', () {
    Map<String, Object?> row(String at, int seconds) => {
      'at': at,
      'seconds': seconds,
      'count': 0,
      'tag': 'reading',
    };
    String state(List<Map<String, Object?>> rows, {String? cleared}) =>
        jsonEncode({
          'v': 1,
          'work': 25,
          'rest': 5,
          'longRest': 15,
          'tag': 'reading',
          'distractions': 0,
          'start': null,
          'history': rows,
          'cleared': ?cleared,
        });
    final base = state([row('2026-11-27T08:00:00.000Z', 60)]);
    final phone = state([
      row('2026-11-28T08:00:00.000Z', 120),
      row('2026-11-27T08:00:00.000Z', 60),
    ]);
    final tablet = state([
      row('2026-11-28T09:00:00.000Z', 300),
      row('2026-11-27T08:00:00.000Z', 60),
    ]);
    final merged =
        jsonDecode(mergeSynced(ritualsKey, phone, base, tablet)!) as Map;
    expect(
      [for (final r in merged['history'] as List) r['at']],
      [
        '2026-11-28T09:00:00.000Z',
        '2026-11-28T08:00:00.000Z',
        '2026-11-27T08:00:00.000Z',
      ],
    );

    final cleared = state([], cleared: '2026-11-28T10:00:00.000Z');
    final after =
        jsonDecode(mergeSynced(ritualsKey, cleared, tablet, tablet)!) as Map;
    expect(after['history'], isEmpty);
    final other =
        jsonDecode(mergeSynced(ritualsKey, tablet, tablet, cleared)!) as Map;
    expect(other['history'], isEmpty);
  });
}
