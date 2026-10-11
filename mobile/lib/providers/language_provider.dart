import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLanguage {
  final String code;
  final String englishName;
  final String nativeName;
  final String flag;

  const AppLanguage({
    required this.code,
    required this.englishName,
    required this.nativeName,
    required this.flag,
  });
}

class LanguageProvider extends ChangeNotifier {
  static const String _prefKey = 'selected_language_code';

  static const List<AppLanguage> supportedLanguages = [
    AppLanguage(code: 'en', englishName: 'English', nativeName: 'English', flag: '🇬🇧'),
    AppLanguage(code: 'hi', englishName: 'Hindi', nativeName: 'हिंदी', flag: '🇮🇳'),
    AppLanguage(code: 'gu', englishName: 'Gujarati', nativeName: 'ગુજરાતી', flag: '🇮🇳'),
    AppLanguage(code: 'bn', englishName: 'Bengali', nativeName: 'বাংলা', flag: '🇮🇳'),
    AppLanguage(code: 'mr', englishName: 'Marathi', nativeName: 'मराठी', flag: '🇮🇳'),
    AppLanguage(code: 'ta', englishName: 'Tamil', nativeName: 'தமிழ்', flag: '🇮🇳'),
    AppLanguage(code: 'te', englishName: 'Telugu', nativeName: 'తెలుగు', flag: '🇮🇳'),
    AppLanguage(code: 'kn', englishName: 'Kannada', nativeName: 'ಕನ್ನಡ', flag: '🇮🇳'),
    AppLanguage(code: 'ml', englishName: 'Malayalam', nativeName: 'മലയാളം', flag: '🇮🇳'),
    AppLanguage(code: 'pa', englishName: 'Punjabi', nativeName: 'ਪੰਜਾਬੀ', flag: '🇮🇳'),
    AppLanguage(code: 'or', englishName: 'Odia', nativeName: 'ଓଡ଼ିଆ', flag: '🇮🇳'),
  ];

  AppLanguage _currentLanguage = supportedLanguages[0];

  AppLanguage get currentLanguage => _currentLanguage;
  String get currentCode => _currentLanguage.code;

  Locale get currentLocale {
    const arbSupported = {'en', 'hi', 'gu'};
    if (arbSupported.contains(_currentLanguage.code)) {
      return Locale(_currentLanguage.code);
    }
    return const Locale('en');
  }

  LanguageProvider() {
    _loadLanguagePreference();
  }

  Future<void> _loadLanguagePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedCode = prefs.getString(_prefKey);
      if (savedCode != null) {
        final lang = supportedLanguages.firstWhere(
          (l) => l.code == savedCode,
          orElse: () => supportedLanguages[0],
        );
        _currentLanguage = lang;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (_currentLanguage.code == language.code) return;
    _currentLanguage = language;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, language.code);
    } catch (_) {}
  }
}
