import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/config/api_config.dart';
import 'history_api_service.dart' show ReportEntry;

class ReportApiService {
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

    if (e.response?.statusCode == 404) {
      return Exception('That item is no longer available to report on.');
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

  /// GET /api/reports
  Future<List<ReportEntry>> getReports({int? profileId}) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.get(
        '$baseUrl/api/reports',
        queryParameters: profileId != null ? {'profile_id': profileId} : null,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      return (response.data as List)
          .map((json) => ReportEntry.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to load reports.');
    }
  }

  /// POST /api/reports — type must be "Symptom", "Image", or "Combined".
  /// Pass whichever of symptomAssessmentId/imageAnalysisId apply; the
  /// backend renders whatever it's given into the PDF.
  Future<ReportEntry> createReport({
    required String type,
    String? title,
    int? symptomAssessmentId,
    int? imageAnalysisId,
    int? profileId,
  }) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.post(
        '$baseUrl/api/reports',
        data: {
          'type': type,
          'title': title,
          'symptom_assessment_id': symptomAssessmentId,
          'image_analysis_id': imageAnalysisId,
          'profile_id': profileId,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
        ),
      );

      return ReportEntry.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to generate report.');
    }
  }

  /// GET /api/reports/{id}/download — returns the raw PDF bytes so the
  /// caller can hand them straight to share_plus's XFile.fromData without
  /// needing a path_provider dependency to stage a temp file first.
  Future<Uint8List> downloadReportBytes(int reportId) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.get<List<int>>(
        '$baseUrl/api/reports/$reportId/download',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          responseType: ResponseType.bytes,
        ),
      );

      return Uint8List.fromList(response.data!);
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to download report.');
    }
  }

  /// DELETE /api/reports/{id}
  Future<void> deleteReport(int reportId) async {
    final token = await _authHeaderToken();

    try {
      await _dio.delete(
        '$baseUrl/api/reports/$reportId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
    } on DioException catch (e) {
      throw _mapDioError(e, 'Unable to delete report.');
    }
  }
}
