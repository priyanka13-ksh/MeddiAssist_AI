import 'package:flutter/foundation.dart'
    show kIsWeb, kReleaseMode, defaultTargetPlatform, TargetPlatform;
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String defaultProductionUrl = 'https://mediassist-ai-backend-rurk.onrender.com';
  static const String pcWifiIp = '192.168.1.9';

  static String? _overrideUrl;
  static String? get overrideUrl => _overrideUrl;
  static const String _prefKey = 'custom_api_base_url';

  /// Initializes cached URL from device storage
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved != null && saved.trim().isNotEmpty) {
        _overrideUrl = saved.trim();
      }
    } catch (_) {}
  }

  /// Sets and persists a custom server URL
  static Future<void> setOverrideUrl(String url) async {
    _overrideUrl = url.trim();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_overrideUrl!.isEmpty) {
        await prefs.remove(_prefKey);
      } else {
        await prefs.setString(_prefKey, _overrideUrl!);
      }
    } catch (_) {}
  }

  static String get baseUrl {
    // 1. Manually overridden / saved in app settings
    if (_overrideUrl != null && _overrideUrl!.isNotEmpty) {
      return _overrideUrl!.replaceAll(RegExp(r'/+$'), '');
    }

    // 2. Passed via --dart-define=API_BASE_URL=https://...
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }

    // 3. Web browser environment
    if (kIsWeb) {
      final host = Uri.base.host.isNotEmpty ? Uri.base.host : 'localhost';
      return 'http://$host:8000';
    }

    // 4. Default production URL if configured
    if (kReleaseMode && defaultProductionUrl.isNotEmpty) {
      return defaultProductionUrl.replaceAll(RegExp(r'/+$'), '');
    }

    // 5. Local mobile testing with laptop running
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      return 'http://$pcWifiIp:8000';
    }

    return 'http://localhost:8000';
  }
}
