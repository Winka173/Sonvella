// SHOTS_DIR=<dir> [LOCALE=xx] flutter test --no-pub tool/pc_welcome_test.dart
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sonvella/scene/art.dart';
import 'package:sonvella/design.dart';
import 'package:sonvella/strings.dart';
import 'package:sonvella/ui/welcome.dart';

import '../test/harness.dart' show loadFonts;
import 'pc_welcome.dart';

Future<void> bootPcWelcome(
  WidgetTester t,
  String locale, [
  VoidCallback? done,
]) => t.pumpWidget(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: makeTheme(),
    locale: localeOf(locale),
    supportedLocales: [for (final code in sonvellaLanguages) localeOf(code)],
    localizationsDelegates: const [
      Strings.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    // Windows has no downloadable packs.
    home: WelcomePage(packs: false, onDone: done ?? () {}),
  ),
);

void main() {
  setUpAll(loadFonts);
  setUpAll(() => ArtShelf.instance.load(rootBundle));
  pcWelcome(bootPcWelcome, pages: 4);
}
