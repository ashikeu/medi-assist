import 'package:flutter/widgets.dart';

import 'app_translations.dart';

/// Holds the language in effect and looks strings up in [AppTranslations].
///
/// `main()` sets [locale] before anything else needs a string, because the
/// notification channels it creates are named in the user's language.
class Translator {
  Translator._();

  static final Map<String, Map<String, String>> _translations =
      AppTranslations().keys;

  /// The language in effect. While it is null, `.tr` returns the key itself.
  static Locale? locale;

  /// Where a key is looked up when [locale]'s own map does not have it.
  static Locale? fallbackLocale;

  /// Switches language and rebuilds the whole app, so every `.tr` on every
  /// open screen is resolved again without a restart.
  static Future<void> updateLocale(Locale newLocale) async {
    locale = newLocale;
    await WidgetsBinding.instance.performReassemble();
  }

  static String translate(String key) {
    final current = locale;
    if (current == null) return key;

    return _translations[_tag(current)]?[key] ??
        _sameLanguage(current)?[key] ??
        (fallbackLocale == null
            ? null
            : _translations[_tag(fallbackLocale!)]?[key]) ??
        key;
  }

  static String _tag(Locale l) => '${l.languageCode}_${l.countryCode}';

  /// The map for the same language in another country, if there is one.
  static Map<String, String>? _sameLanguage(Locale l) {
    Map<String, String>? found;
    for (final entry in _translations.entries) {
      if (entry.key.split('_').first == l.languageCode) found = entry.value;
    }
    return found;
  }
}

extension TranslateString on String {
  /// This key's text in the current language.
  String get tr => Translator.translate(this);

  /// Like [tr], with each `@name` replaced by the value given for `name`.
  String trParams([Map<String, String> params = const {}]) {
    var text = tr;
    params.forEach((name, value) => text = text.replaceAll('@$name', value));
    return text;
  }
}
