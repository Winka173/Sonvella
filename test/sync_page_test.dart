import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/design.dart';
import 'package:sonvella/strings.dart';
import 'package:sonvella/sync/drive_folder.dart';
import 'package:sonvella/sync/drive_sync.dart';
import 'package:sonvella/sync/sync_page.dart';

import 'drive_sync_test.dart' show FakeAuth, MemoryFolder, MemoryPrefs;

class _Folder extends MemoryFolder {
  bool offline = false;
  @override
  Future<RemoteFile?> read(String name) async {
    if (offline) throw const DriveException(DriveFailure.offline);
    return super.read(name);
  }
}

Future<void> open(WidgetTester t, DriveSyncController c) async {
  await t.pumpWidget(
    MaterialApp(
      theme: makeTheme(),
      locale: const Locale('en'),
      supportedLocales: const [Locale('en'), Locale('vi')],
      localizationsDelegates: const [
        Strings.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: SyncPage(controller: c),
    ),
  );
  for (var i = 0; i < 50 && find.byType(Scaffold).evaluate().isEmpty; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump();
  }
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets('off, in sync, a failure said in words, then off again', (
    t,
  ) async {
    final folder = _Folder();
    final c = DriveSyncController(
      auth: FakeAuth(),
      folder: folder,
      prefs: MemoryPrefs(),
      clock: () => DateTime.utc(2026, 12, 6, 11),
    );
    Future<void> settle() async {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump(const Duration(milliseconds: 600));
    }

    await t.runAsync(c.start);
    await open(t, c);
    expect(find.text('Sync is off'), findsOneWidget);
    expect(find.text('Connect Google Drive'), findsOneWidget);
    await t.tap(find.byKey(const Key('sync-primary')));
    await settle();
    expect(find.text('In sync'), findsOneWidget);
    expect(find.text('Sync now'), findsOneWidget);
    folder.offline = true;
    await t.tap(find.byKey(const Key('sync-primary')));
    await settle();
    expect(find.text('Could not sync'), findsOneWidget);
    expect(find.byKey(const Key('sync-error')), findsOneWidget);
    expect(find.textContaining('DriveException'), findsNothing);
    await t.tap(find.byKey(const Key('sync-disconnect')));
    await settle();
    expect(find.text('Sync is off'), findsOneWidget);
    c.dispose();
  });
}
