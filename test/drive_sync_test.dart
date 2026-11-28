import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonvella/sync/drive_folder.dart';
import 'package:sonvella/sync/drive_sync.dart';

class MemoryPrefs implements SyncPrefs {
  final values = <String, String>{};
  @override
  Future<String?> get(String key) async => values[key];
  @override
  Future<void> set(String key, String? value) async =>
      value == null ? values.remove(key) : values[key] = value;
}

class MemoryFolder implements AppFolder {
  Uint8List? bytes;
  int version = 0;
  int writes = 0;

  /// Runs once before the next write, as another device would.
  void Function()? beforeWrite;

  @override
  Future<RemoteFile?> read(String name) async =>
      bytes == null ? null : RemoteFile(bytes!, '$version');

  @override
  Future<String> write(String name, Uint8List data, {String? ifMatch}) async {
    final hook = beforeWrite;
    beforeWrite = null;
    hook?.call();
    if ((bytes == null ? null : '$version') != ifMatch) {
      throw const DriveConflict();
    }
    bytes = data;
    writes++;
    return '${++version}';
  }

  Map<String, Object?> get values =>
      (jsonDecode(utf8.decode(bytes!)) as Map)['values']
          as Map<String, Object?>;

  void put(Map<String, String> values) {
    bytes = Uint8List.fromList(
      utf8.encode(
        jsonEncode({'schema': 1, 'app': 'sonvella', 'values': values}),
      ),
    );
    version++;
  }
}

class FakeAuth implements DriveAuth {
  FakeAuth({this.supported = true});
  @override
  final bool supported;
  bool revoked = false;
  Object? refusal;
  @override
  Future<String?> authorize() async {
    if (refusal case final error?) throw error;
    return null;
  }

  @override
  Future<void> forget(String token) async {}
  @override
  Future<void> revoke() async => revoked = true;
  @override
  Future<String> token({bool fresh = false}) async => 't';
}

const mixes = 'sonvella.listening.v1';
const rituals = 'sonvella.rituals.v1';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryPrefs prefs;
  late MemoryFolder folder;
  late FakeAuth auth;
  Set<String>? applied;
  DriveSyncController make() => DriveSyncController(
    auth: auth,
    folder: folder,
    prefs: prefs,
    clock: () => DateTime.utc(2026, 11, 28, 9),
    onApplied: (k) => applied = k,
  );

  setUp(() {
    prefs = MemoryPrefs();
    folder = MemoryFolder();
    auth = FakeAuth();
    applied = null;
  });

  test('merge keeps the side that changed, and this device on a clash', () {
    expect(mergeValue('a', 'a', 'a'), 'a');
    expect(mergeValue('a', 'a', 'b'), 'b');
    expect(mergeValue('b', 'a', 'a'), 'b');
    expect(mergeValue('b', 'a', 'c'), 'b');
    expect(mergeValue(null, null, 'r'), 'r');
  });

  test('stays off and touches nothing until the listener connects', () async {
    prefs.values[mixes] = 'm1';
    final c = make();
    await c.start();
    expect(c.phase, DriveSyncPhase.off);
    expect(folder.writes, 0);
  });

  test('unsupported platforms never sync', () async {
    auth = FakeAuth(supported: false);
    final c = make();
    expect(c.phase, DriveSyncPhase.unsupported);
    await c.connect();
    await c.syncNow();
    expect(folder.writes, 0);
  });

  test(
    'a refused connection is said; closing the Google sheet is not',
    () async {
      auth.refusal = Exception('UNREGISTERED_ON_API_CONSOLE');
      final c = make();
      await c.connect();
      expect(c.phase, DriveSyncPhase.off);
      expect(c.error, contains('UNREGISTERED_ON_API_CONSOLE'));
      expect(folder.writes, 0);

      auth.refusal = const DriveException(DriveFailure.canceled);
      await c.connect();
      expect(c.phase, DriveSyncPhase.off);
      expect(c.error, isNull);
    },
  );

  test('connecting uploads this device and remembers the sync', () async {
    prefs.values[mixes] = 'm1';
    prefs.values[rituals] = 'r1';
    prefs.values['sonvella.other'] = 'stays here';
    final c = make();
    await c.connect();
    expect(c.phase, DriveSyncPhase.ready);
    expect(c.lastSync, DateTime.utc(2026, 11, 28, 9));
    expect(folder.values, {mixes: 'm1', rituals: 'r1'});
    expect(applied, isNull);
  });

  test('a new device takes the Drive copy over its own defaults', () async {
    folder.put({mixes: 'old phone mixes', rituals: 'old rituals'});
    prefs.values[mixes] = 'fresh defaults';
    final c = make();
    await c.connect();
    expect(prefs.values[mixes], 'old phone mixes');
    expect(prefs.values[rituals], 'old rituals');
    expect(applied, {mixes, rituals});
    expect(folder.writes, 0);
  });

  test('later syncs push local edits and pull remote ones', () async {
    prefs.values[mixes] = 'm1';
    prefs.values[rituals] = 'r1';
    final c = make();
    await c.connect();

    prefs.values[mixes] = 'm2'; // edited here
    folder.put({mixes: 'm1', rituals: 'r2'}); // edited on another device
    await c.syncNow();
    expect(prefs.values[mixes], 'm2');
    expect(prefs.values[rituals], 'r2');
    expect(folder.values, {mixes: 'm2', rituals: 'r2'});
    expect(applied, {rituals});
  });

  test(
    'a write that loses a race reads again instead of overwriting',
    () async {
      prefs.values[mixes] = 'm1';
      final c = make();
      await c.connect();
      prefs.values[mixes] = 'm2';
      folder.beforeWrite = () => folder.put({mixes: 'm1', rituals: 'r9'});
      await c.syncNow();
      expect(c.phase, DriveSyncPhase.ready);
      expect(folder.values, {mixes: 'm2', rituals: 'r9'});
      expect(prefs.values[rituals], 'r9');
    },
  );

  test('a file from another app or a newer schema is refused', () async {
    folder.bytes = Uint8List.fromList(
      utf8.encode(jsonEncode({'schema': 9, 'app': 'sonvella', 'values': {}})),
    );
    prefs.values[mixes] = 'm1';
    final c = make();
    await c.connect();
    expect(c.phase, DriveSyncPhase.failed);
    expect(prefs.values[mixes], 'm1');
    expect(folder.writes, 0);
  });

  test('disconnect forgets the sync state but keeps local data', () async {
    prefs.values[mixes] = 'm1';
    final c = make();
    await c.connect();
    await c.disconnect();
    expect(auth.revoked, isTrue);
    expect(c.phase, DriveSyncPhase.off);
    expect(
      prefs.values.keys.where((k) => k.startsWith('sonvella.sync')),
      isEmpty,
    );
    expect(prefs.values[mixes], 'm1');
    await c.syncNow();
    expect(folder.writes, 1);
  });
}
