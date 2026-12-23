import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Every language Sonvella speaks, as file names under assets/l10n (the
/// same 23 as the Handy apps). English fills any key a file lacks.
const sonvellaLanguages = [
  'en',
  'vi',
  'ar',
  'bn',
  'de',
  'es',
  'fil',
  'fr',
  'hi',
  'id',
  'it',
  'ja',
  'ko',
  'ms',
  'nl',
  'pl',
  'pt-BR',
  'ru',
  'th',
  'tr',
  'uk',
  'ur',
  'zh-Hant',
];

/// The file name for [locale]: Portuguese is Brazil's, Chinese is
/// Traditional; other languages by their code.
String languageFile(Locale locale) => switch (locale.languageCode) {
  'pt' => 'pt-BR',
  'zh' => 'zh-Hant',
  'tl' => 'fil',
  final code => code,
};

/// The [Locale] for a stored language name ("pt-BR", "zh-Hant", "de").
Locale localeOf(String code) => switch (code) {
  'pt-BR' => const Locale('pt', 'BR'),
  'zh-Hant' => const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  _ => Locale(code),
};

/// The language the app shows: the listener's choice, else the phone's as
/// [MaterialApp] resolves it.
Locale shownLocale(String? chosen) => chosen != null
    ? localeOf(chosen)
    : basicLocaleListResolution(
        WidgetsBinding.instance.platformDispatcher.locales,
        [for (final code in sonvellaLanguages) localeOf(code)],
      );

/// Each language in its own name, for the language list.
const languageNames = {
  'en': 'English',
  'vi': 'Tiếng Việt',
  'ar': 'العربية',
  'bn': 'বাংলা',
  'de': 'Deutsch',
  'es': 'Español',
  'fil': 'Filipino',
  'fr': 'Français',
  'hi': 'हिन्दी',
  'id': 'Bahasa Indonesia',
  'it': 'Italiano',
  'ja': '日本語',
  'ko': '한국어',
  'ms': 'Bahasa Melayu',
  'nl': 'Nederlands',
  'pl': 'Polski',
  'pt-BR': 'Português (Brasil)',
  'ru': 'Русский',
  'th': 'ไทย',
  'tr': 'Türkçe',
  'uk': 'Українська',
  'ur': 'اردو',
  'zh-Hant': '繁體中文',
};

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
      sonvellaLanguages.contains(languageFile(locale));
  @override
  Future<Strings> load(Locale locale) async {
    Future<Map<String, String>> read(String code) async =>
        Map<String, String>.from(
          jsonDecode(await rootBundle.loadString('assets/l10n/$code.json'))
              as Map,
        );
    final english = await read('en');
    final code = languageFile(locale);
    if (code == 'en') return Strings(english);
    try {
      return Strings({...english, ...await read(code)});
    } catch (_) {
      return Strings(english);
    }
  }

  @override
  bool shouldReload(_StringsDelegate old) => false;
}
