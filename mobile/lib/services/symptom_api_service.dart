import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/config/api_config.dart';

class SymptomApiService {
  String get baseUrl => ApiConfig.baseUrl;

  final Dio _dio = Dio();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<Map<String, dynamic>> analyzeSymptoms({
    required int age,
    required String gender,
    required List<String> symptoms,
    required String duration,
    required int severity,
    required String historyNotes,
    int? profileId,
    String? language,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Please login before using the symptom checker.',
      );
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Unable to get authentication token.',
      );
    }

    try {
      final response = await _dio.post(
        '$baseUrl/api/symptoms/analyze',
        data: {
          'age': age,
          'gender': gender,
          'symptoms': symptoms,
          'duration': duration,
          'severity': severity,
          'history_notes': historyNotes,
          'profile_id': profileId,
          'language': language ?? 'en',
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        final data = Map<String, dynamic>.from(
          response.data,
        );

        // Keep the symptoms selected in Flutter available
        // for the result screen.
        data['symptoms'] ??= symptoms;

        return data;
      }

      throw Exception(
        'Symptom analysis failed. '
        'Server returned ${response.statusCode}.',
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception(
          'Authentication failed. Please login again.',
        );
      }

      if (e.response?.statusCode == 400) {
        final detail = e.response?.data?['detail'];

        throw Exception(
          detail?.toString() ??
              'Invalid symptom information.',
        );
      }

      if (e.response?.statusCode == 422) {
        throw Exception(
          'Some symptom information is invalid. '
          'Please check your answers.',
        );
      }

      if (e.response != null) {
        final detail = e.response?.data?['detail'];

        throw Exception(
          detail?.toString() ??
              'The symptom analysis request failed.',
        );
      }

      throw Exception(
        'Unable to connect to the MedVision AI server. '
        'Make sure FastAPI is running.',
      );
    }
  }
}