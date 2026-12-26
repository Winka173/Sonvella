import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'downloads_card_test.dart' show StatePacks, close, pumpPage;
import 'harness.dart';

const _android = 'android/app/src/main';
const _kotlin = '$_android/kotlin/studio/sonvella/sonvella';

void main() {
  setUpAll(loadFonts);
  setUp(resetForTest);

  // Final user test 0.2.12, S2: an engine started by the audio service or a
  // widget ran main() without the store and widget channels, so the app then
  // opened without Downloads & Storage and Widgets. The start itself needs a
  // device; this holds the parts that fix it in place.
  test('every engine gets all the app channels, with or without a window', () {
    final hook = File(
      'packages/sonvella_engine_hook/android/src/main/java/studio/sonvella/'
      'engine/EngineHookPlugin.java',
    ).readAsStringSync();
    expect(hook, contains('.onEngineAttached(binding)'));
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('path: packages/sonvella_engine_hook'),
    );
    final app = File('$_kotlin/SonvellaApp.kt').readAsStringSync();
    expect(app, contains('EngineHookPlugin.Host'));
    expect(app, contains('SonvellaChannels.attach('));

    // The activity registers none: it is not there when a widget starts us.
    final activity = File('$_kotlin/MainActivity.kt').readAsStringSync();
    expect(activity, isNot(contains('MethodChannel')));
    expect(activity, isNot(contains('binaryMessenger')));

    // Every channel the Dart side calls is answered by the engine's set.
    final native = [
      for (final name in [
        'SonvellaChannels',
        'StoreContentBridge',
        'PlayerWidgets',
      ])
        File('$_kotlin/$name.kt').readAsStringSync(),
    ].join();
    final channels = {
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final match in RegExp(
            r"MethodChannel\(\s*'(studio\.sonvella/[^']+)'",
          ).allMatches(file.readAsStringSync()))
            match[1]!,
    };
    expect(channels, hasLength(greaterThanOrEqualTo(3)));
    for (final channel in channels) {
      expect(native, contains('"$channel"'), reason: channel);
    }
  });

  testWidgets('the download question names a lone pack once', (tester) async {
    await pumpPage(tester, StatePacks({}));
    await tester.tap(find.byKey(const ValueKey('download-terrace')));
    await settle(tester);
    final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
    final title = (dialog.title! as Text).data!;
    expect((dialog.content! as Text).data, isNot(contains(title)));
    await close(tester);
  });
}
