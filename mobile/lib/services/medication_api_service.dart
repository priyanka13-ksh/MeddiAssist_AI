import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/config/api_config.dart';
import '../core/models/models.dart';

/// Talks to /api/medications on the FastAPI backend.
///
/// Phase 10: replaces DummyData.medications on the Home screen and backs
/// the "Manage Medications" screen. Phase 12: profileId is now threaded
/// through — pass ProfileProvider.activeProfileId; omit/null to fall
/// back to the backend's default "Self" profile.
class MedicationApiService {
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

  /// GET /api/medications
  Future<List<Medication>> getMedications({int? profileId}) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.get(
        '$baseUrl/api/medications',
        queryParameters: profileId != null ? {'profile_id': profileId} : null,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      return (response.data as List)
          .map((json) => Medication.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to load medications.');
    }
  }

  /// POST /api/medications
  Future<Medication> createMedication({
    required String name,
    String? dose,
    String? time,
    String? frequency,
    DateTime? startDate,
    DateTime? endDate,
    int? profileId,
  }) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.post(
        '$baseUrl/api/medications',
        data: {
          'name': name,
          'dose': dose,
          'time': time,
          'frequency': frequency,
          'start_date': startDate?.toIso8601String(),
          'end_date': endDate?.toIso8601String(),
          'profile_id': profileId,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      return Medication.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to add medication.');
    }
  }

  /// PUT /api/medications/{id}
  Future<Medication> updateMedication({
    required String medicationId,
    required String name,
    String? dose,
    String? time,
    String? frequency,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.put(
        '$baseUrl/api/medications/$medicationId',
        data: {
          'name': name,
          'dose': dose,
          'time': time,
          'frequency': frequency,
          'start_date': startDate?.toIso8601String(),
          'end_date': endDate?.toIso8601String(),
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      return Medication.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to update medication.');
    }
  }

  /// DELETE /api/medications/{id}
  Future<void> deleteMedication(String medicationId) async {
    final token = await _authHeaderToken();

    try {
      await _dio.delete(
        '$baseUrl/api/medications/$medicationId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to remove medication.');
    }
  }
}
