import 'package:flutter/foundation.dart' show SynchronousFuture;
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

class _LoadedStrings extends LocalizationsDelegate<Strings> {
  const _LoadedStrings(this.strings);

  final Strings strings;

  @override
  bool isSupported(Locale locale) => Strings.delegate.isSupported(locale);

  @override
  Future<Strings> load(Locale locale) => SynchronousFuture(strings);

  @override
  bool shouldReload(_LoadedStrings old) => old.strings != strings;
}

Future<void> open(
  WidgetTester t,
  DriveSyncController c, {
  Locale locale = const Locale('en'),
}) async {
  final strings = await t.runAsync(() => Strings.delegate.load(locale));
  await t.pumpWidget(
    MaterialApp(
      theme: makeTheme(),
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('vi')],
      localizationsDelegates: [
        _LoadedStrings(strings!),
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: SyncPage(controller: c),
    ),
  );
  await t.pump(const Duration(milliseconds: 500));
}

void main() {
  const privacyCopy = {
    'en': 'a private app folder in your own Google Drive that only Sonvella can open',
    'vi': 'thư mục riêng của Sonvella trong Google Drive của bạn, chỉ Sonvella mở được',
  };
  for (final entry in privacyCopy.entries) {
    testWidgets('explains the private Drive folder in ${entry.key}', (t) async {
      final c = DriveSyncController(
        auth: FakeAuth(),
        folder: MemoryFolder(),
        prefs: MemoryPrefs(),
      );
      addTearDown(c.dispose);
      await open(t, c, locale: Locale(entry.key));

      final privacy = t.widget<Text>(find.byKey(const Key('sync-privacy')));
      expect(privacy.data, contains(entry.value));
    });
  }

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
