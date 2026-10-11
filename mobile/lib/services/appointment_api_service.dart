import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/config/api_config.dart';
import '../core/models/models.dart';

/// Talks to /api/doctors and /api/appointments on the FastAPI backend.
///
/// Phase 10: replaces DummyData.doctors / DummyData.appointments in the
/// Appointments feature. Phase 12: profileId is now threaded through —
/// pass ProfileProvider.activeProfileId; omit/null to fall back to the
/// backend's default "Self" profile. getDoctors() doesn't take one since
/// the doctor directory isn't profile-scoped.
class AppointmentApiService {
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

  /// GET /api/doctors
  Future<List<Doctor>> getDoctors() async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.get(
        '$baseUrl/api/doctors',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final list = (response.data as List)
          .map((json) => Doctor.fromJson(json as Map<String, dynamic>))
          .toList();

      return list;
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to load doctors.');
    }
  }

  /// GET /api/appointments
  Future<List<Appointment>> getAppointments({int? profileId}) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.get(
        '$baseUrl/api/appointments',
        queryParameters: profileId != null ? {'profile_id': profileId} : null,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final list = (response.data as List)
          .map((json) => Appointment.fromJson(json as Map<String, dynamic>))
          .toList();

      return list;
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to load appointments.');
    }
  }

  /// POST /api/appointments
  Future<Appointment> createAppointment({
    required String doctorId,
    required DateTime scheduledAt,
    int? profileId,
  }) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.post(
        '$baseUrl/api/appointments',
        data: {
          'doctor_id': int.parse(doctorId),
          'scheduled_at': scheduledAt.toIso8601String(),
          'profile_id': profileId,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      return Appointment.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw Exception('That doctor is no longer available.');
      }
      throw _mapDioError(e, 'Booking failed. Please try again.');
    }
  }

  /// DELETE /api/appointments/{id}  (used for cancelling)
  Future<void> cancelAppointment(String appointmentId) async {
    final token = await _authHeaderToken();

    try {
      await _dio.delete(
        '$baseUrl/api/appointments/$appointmentId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to cancel appointment.');
    }
  }
}
