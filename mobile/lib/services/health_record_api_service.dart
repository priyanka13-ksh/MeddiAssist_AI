import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_config.dart';

class HealthMetricItem {
  final String label;
  final String value;
  final String unit;
  final bool hasUserValue;

  HealthMetricItem({
    required this.label,
    required this.value,
    required this.unit,
    required this.hasUserValue,
  });
}

class HealthRecordApiService {
  String get baseUrl => ApiConfig.baseUrl;

  final Dio _dio = Dio();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> _authHeaderToken() async {
    final user = _auth.currentUser;
    if (user == null) {
      return 'dev-guest-token';
    }
    final token = await user.getIdToken();
    return token ?? 'dev-guest-token';
  }

  /// Load user-entered health vitals for a profile.
  /// Returns only user-entered values (or empty '--' if not entered yet).
  Future<Map<String, String>> getHealthVitals(String? profileId) async {
    final key = 'health_vitals_${profileId ?? "default"}';
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(key);

    Map<String, String> localVitals = {};
    if (jsonStr != null && jsonStr.isNotEmpty) {
      try {
        final decoded = json.decode(jsonStr) as Map<String, dynamic>;
        localVitals = decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {}
    }

    // Attempt to load from API if token/connection available
    try {
      final token = await _authHeaderToken();
      final pid = int.tryParse(profileId ?? '');
      final response = await _dio.get(
        '$baseUrl/api/health-records',
        queryParameters: pid != null ? {'profile_id': pid} : null,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.data is List) {
        for (var item in response.data) {
          final type = item['metric_type']?.toString();
          final val = item['value']?.toString();
          if (type != null && val != null && val.isNotEmpty) {
            localVitals[type] = val;
          }
        }
      }
    } catch (_) {}

    return localVitals;
  }

  /// Save user-entered health vitals for a profile.
  Future<void> saveHealthVitals({
    required String? profileId,
    required String weight,
    required String bp,
    required String heartRate,
    required String temp,
  }) async {
    final key = 'health_vitals_${profileId ?? "default"}';
    final prefs = await SharedPreferences.getInstance();

    final map = <String, String>{};
    if (weight.trim().isNotEmpty) map['weight'] = weight.trim();
    if (bp.trim().isNotEmpty) map['bp'] = bp.trim();
    if (heartRate.trim().isNotEmpty) map['heart_rate'] = heartRate.trim();
    if (temp.trim().isNotEmpty) map['temp'] = temp.trim();

    await prefs.setString(key, json.encode(map));

    // Also post to backend if available
    final token = await _authHeaderToken();
    final pid = int.tryParse(profileId ?? '');

    final metrics = [
      if (weight.trim().isNotEmpty) {'metric_type': 'weight', 'value': weight.trim(), 'unit': 'kg'},
      if (bp.trim().isNotEmpty) {'metric_type': 'bp', 'value': bp.trim(), 'unit': 'mmHg'},
      if (heartRate.trim().isNotEmpty) {'metric_type': 'heart_rate', 'value': heartRate.trim(), 'unit': 'bpm'},
      if (temp.trim().isNotEmpty) {'metric_type': 'temp', 'value': temp.trim(), 'unit': '°F'},
    ];

    for (var m in metrics) {
      try {
        await _dio.post(
          '$baseUrl/api/health-records',
          data: {
            'profile_id': pid,
            'metric_type': m['metric_type'],
            'value': m['value'],
            'unit': m['unit'],
          },
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
      } catch (_) {}
    }
  }
}
