import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../core/config/api_config.dart';

class SkinApiService {
  String get baseUrl => ApiConfig.baseUrl;

  final Dio _dio = Dio();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<Map<String, dynamic>> analyzeSkin(XFile image, {int? profileId}) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login before analyzing an image.');
    }

    // Get Firebase ID token
    final token = await user.getIdToken();

    if (token == null || token.isEmpty) {
      throw Exception('Unable to get authentication token.');
    }

    final imageBytes = await image.readAsBytes();

    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        imageBytes,
        filename: image.name,
      ),
    });

    try {
      final response = await _dio.post(
        '$baseUrl/api/skin/analyze',
        data: formData,
        queryParameters: profileId != null ? {'profile_id': profileId} : null,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(response.data);
      }

      throw Exception(
        'Skin analysis failed. Server returned '
        '${response.statusCode}.',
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
          detail?.toString() ?? 'Invalid image.',
        );
      }

      throw Exception(
        'Unable to connect to the MedVision AI server.',
      );
    }
  }
}