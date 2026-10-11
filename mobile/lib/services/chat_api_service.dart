import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/config/api_config.dart';

class ChatApiService {
  String get baseUrl => ApiConfig.baseUrl;

  final Dio _dio = Dio();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<Map<String, dynamic>> sendMessage({
    required String message,
    int? sessionId,
    int? profileId,
    String? language,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Please login before using the AI Assistant.',
      );
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Unable to get authentication token.',
      );
    }

    final data = <String, dynamic>{
      'message': message,
      'language': language ?? 'en',
    };

    if (sessionId != null) {
      data['session_id'] = sessionId;
    }

    if (profileId != null) {
      data['profile_id'] = profileId;
    }

    try {
      final response = await _dio.post(
        '$baseUrl/api/chat',
        data: data,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(
          response.data,
        );
      }

      throw Exception(
        'Chat request failed. '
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
              'Invalid chat message.',
        );
      }

      if (e.response?.statusCode == 422) {
        throw Exception(
          'Please enter a valid message.',
        );
      }

      if (e.response != null) {
        final detail = e.response?.data?['detail'];

        throw Exception(
          detail?.toString() ??
              'The AI Assistant could not respond.',
        );
      }

      throw Exception(
        'Unable to connect to the MedVision AI server. '
        'Make sure FastAPI is running.',
      );
    }
  }

  Future<Map<String, dynamic>> getHistory(
    int sessionId,
  ) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Please login again.',
      );
    }

    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Unable to get authentication token.',
      );
    }

    try {
      final response = await _dio.get(
        '$baseUrl/api/chat/history',
        queryParameters: {
          'session_id': sessionId,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(
          response.data,
        );
      }

      throw Exception(
        'Unable to load chat history.',
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception(
          'Authentication failed. Please login again.',
        );
      }

      throw Exception(
        'Unable to load chat history.',
      );
    }
  }
}