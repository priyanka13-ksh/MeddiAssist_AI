import 'package:flutter/material.dart';

import 'language_provider.dart';

/// Controls active app locale driven by LanguageProvider.
class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  void updateFromLanguage(LanguageProvider languageProvider) {
    if (_locale.languageCode != languageProvider.currentCode) {
      _locale = languageProvider.currentLocale;
      notifyListeners();
    }
  }

  void setLocale(Locale newLocale) {
    if (_locale != newLocale) {
      _locale = newLocale;
      notifyListeners();
    }
  }
}
