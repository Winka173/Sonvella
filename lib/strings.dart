import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

class Strings {
  const Strings(this.values);
  final Map<String, String> values;
  String operator [](String key) => values[key]!;
  static Strings of(BuildContext context) =>
      Localizations.of<Strings>(context, Strings)!;
  static const delegate = _StringsDelegate();
}

class _StringsDelegate extends LocalizationsDelegate<Strings> {
  const _StringsDelegate();
  @override
  bool isSupported(Locale locale) =>
      const ['en', 'vi'].contains(locale.languageCode);
  @override
  Future<Strings> load(Locale locale) async {
    final json = await rootBundle.loadString(
      'assets/l10n/${locale.languageCode}.json',
    );
    return Strings(Map<String, String>.from(jsonDecode(json) as Map));
  }

  @override
  bool shouldReload(_StringsDelegate old) => false;
}
