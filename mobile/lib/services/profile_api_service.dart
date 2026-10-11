import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/config/api_config.dart';
import '../core/models/models.dart';

class ProfileApiService {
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

  Exception _mapDioError(DioException e, String fallback) {
    if (e.response?.statusCode == 401) {
      return Exception('Authentication failed. Please login again.');
    }

    if (e.response != null) {
      final detail = e.response?.data?['detail'];
      return Exception(detail?.toString() ?? fallback);
    }

    return Exception(
      'Unable to connect to the MedVision AI server. '
      'Make sure FastAPI is running.',
    );
  }

  /// GET /api/profiles — always includes the auto-created "Self" profile.
  Future<List<FamilyProfile>> getProfiles() async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.get(
        '$baseUrl/api/profiles',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      return (response.data as List)
          .map((json) => FamilyProfile.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to load profiles.');
    }
  }

  /// POST /api/profiles — relation must be Parent, Child, or Other; the
  /// backend rejects "Self" (reserved for the one auto-created profile).
  Future<FamilyProfile> createProfile({
    required String name,
    required String relation,
  }) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.post(
        '$baseUrl/api/profiles',
        data: {'name': name, 'relation': relation},
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      return FamilyProfile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to add profile.');
    }
  }

  /// PUT /api/profiles/{id} — updates the profile's name (and relation if not Self).
  Future<FamilyProfile> updateProfile({
    required String profileId,
    required String name,
    String? relation,
  }) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.put(
        '$baseUrl/api/profiles/$profileId',
        data: {
          'name': name,
          if (relation != null) 'relation': relation,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      return FamilyProfile.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to update profile.');
    }
  }

  /// DELETE /api/profiles/{id} — the backend blocks deleting the Self
  /// profile (400) and cascades to delete everything else the profile
  /// owns (assessments, appointments, medications, reports).
  Future<void> deleteProfile(String profileId) async {
    final token = await _authHeaderToken();

    try {
      await _dio.delete(
        '$baseUrl/api/profiles/$profileId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to remove profile.');
    }
  }
}
