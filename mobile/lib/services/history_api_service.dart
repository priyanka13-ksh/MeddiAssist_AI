import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/config/api_config.dart';

/// One row from GET /api/symptoms/history (SymptomHistoryItem schema).
class SymptomHistoryEntry {
  final int id;
  final List<String> symptoms;
  final String? predictedCondition;
  final double? confidence;
  final String riskLevel;
  final DateTime createdAt;

  SymptomHistoryEntry({
    required this.id,
    required this.symptoms,
    required this.predictedCondition,
    required this.confidence,
    required this.riskLevel,
    required this.createdAt,
  });

  factory SymptomHistoryEntry.fromJson(Map<String, dynamic> json) {
    return SymptomHistoryEntry(
      id: json['id'] as int,
      symptoms: (json['symptoms'] as String)
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      predictedCondition: json['predicted_condition'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble(),
      riskLevel: json['risk_level'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

/// One row from GET /api/images/history (ImageHistoryItem schema).
class ImageHistoryEntry {
  final int id;
  final String? prediction;
  final double? confidence;
  final String riskLevel;
  final DateTime createdAt;

  ImageHistoryEntry({
    required this.id,
    required this.prediction,
    required this.confidence,
    required this.riskLevel,
    required this.createdAt,
  });

  factory ImageHistoryEntry.fromJson(Map<String, dynamic> json) {
    return ImageHistoryEntry(
      id: json['id'] as int,
      prediction: json['prediction'] as String?,
      confidence: (json['confidence'] as num?)?.toDouble(),
      riskLevel: json['risk_level'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

/// One row from GET /api/reports (ReportOut schema).
class ReportEntry {
  final int id;
  final String title;
  final String type;
  final String? filePath;
  final DateTime createdAt;

  ReportEntry({
    required this.id,
    required this.title,
    required this.type,
    required this.filePath,
    required this.createdAt,
  });

  factory ReportEntry.fromJson(Map<String, dynamic> json) {
    return ReportEntry(
      id: json['id'] as int,
      title: json['title'] as String,
      type: json['type'] as String,
      filePath: json['file_path'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class HistoryApiService {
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

  Future<List<T>> _getList<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
    String errorFallback, {
    int? profileId,
  }) async {
    final token = await _authHeaderToken();

    try {
      final response = await _dio.get(
        '$baseUrl$path',
        queryParameters: profileId != null ? {'profile_id': profileId} : null,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      return (response.data as List)
          .map((json) => fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _mapDioError(e, errorFallback);
    }
  }

  Future<List<SymptomHistoryEntry>> getSymptomHistory({int? profileId}) => _getList(
        '/api/symptoms/history',
        SymptomHistoryEntry.fromJson,
        'Unable to load symptom history.',
        profileId: profileId,
      );

  Future<List<ImageHistoryEntry>> getImageHistory({int? profileId}) => _getList(
        '/api/images/history',
        ImageHistoryEntry.fromJson,
        'Unable to load image analysis history.',
        profileId: profileId,
      );

  Future<List<ReportEntry>> getReports({int? profileId}) => _getList(
        '/api/reports',
        ReportEntry.fromJson,
        'Unable to load reports.',
        profileId: profileId,
      );
}
