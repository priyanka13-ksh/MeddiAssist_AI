import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../core/config/api_config.dart';

class ImageApiService {
  String get baseUrl => ApiConfig.baseUrl;

  final Dio _dio = Dio();

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  // ----------------------------------------------------------
  // ANALYZE X-RAY IMAGE
  // ----------------------------------------------------------

  Future<Map<String, dynamic>> analyzeImage(
    XFile image, {
    int? profileId,
  }) async {
    final user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Please login before analyzing an image.',
      );
    }

    final token =
        await user.getIdToken();

    if (token == null ||
        token.isEmpty) {
      throw Exception(
        'Unable to get authentication token.',
      );
    }

    final imageBytes =
        await image.readAsBytes();

    final formData =
        FormData.fromMap({
      'file': MultipartFile.fromBytes(
        imageBytes,
        filename: image.name,
      ),
    });

    try {
      final response =
          await _dio.post(
        '$baseUrl/api/images/analyze',
        data: formData,
        queryParameters:
            profileId != null
                ? {'profile_id': profileId}
                : null,
        options: Options(
          headers: {
            'Authorization':
                'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return Map<String, dynamic>.from(
          response.data,
        );
      }

      throw Exception(
        'Image analysis failed. '
        'Server returned '
        '${response.statusCode}.',
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception(
          'Authentication failed. '
          'Please login again.',
        );
      }

      if (e.response?.statusCode == 400) {
        final detail =
            e.response?.data?['detail'];

        throw Exception(
          detail?.toString() ??
              'Invalid image.',
        );
      }

      if (e.response?.statusCode == 422) {
        throw Exception(
          'The uploaded image could not '
          'be processed.',
        );
      }

      if (e.response != null) {
        final detail =
            e.response?.data?['detail'];

        throw Exception(
          detail?.toString() ??
              'Image analysis failed.',
        );
      }

      throw Exception(
        'Unable to connect to the '
        'MedVision AI server. '
        'Make sure FastAPI is running.',
      );
    }
  }

  // ----------------------------------------------------------
  // LOAD PROTECTED IMAGE
  // ----------------------------------------------------------
  //
  // The backend protects /api/images/file/{id}
  // with Firebase authentication.
  //
  // Therefore Image.network() cannot be used directly,
  // because it does not send our Firebase Bearer token.
  //
  // We download the image with Dio and return the bytes.
  // ----------------------------------------------------------

  Future<Uint8List> loadProtectedImage(
    String imageUrl,
  ) async {
    final user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Please login again.',
      );
    }

    final token =
        await user.getIdToken();

    if (token == null ||
        token.isEmpty) {
      throw Exception(
        'Unable to get authentication token.',
      );
    }

    String finalUrl =
        imageUrl.trim();

    if (!finalUrl.startsWith(
          'http://',
        ) &&
        !finalUrl.startsWith(
          'https://',
        )) {
      finalUrl =
          '$baseUrl$finalUrl';
    }

    try {
      final response =
          await _dio.get(
        finalUrl,
        options: Options(
          responseType:
              ResponseType.bytes,
          headers: {
            'Authorization':
                'Bearer $token',
          },
        ),
      );

      if (response.statusCode == 200) {
        return Uint8List.fromList(
          response.data,
        );
      }

      throw Exception(
        'Unable to load image.',
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception(
          'Authentication failed.',
        );
      }

      throw Exception(
        'Unable to load image.',
      );
    }
  }
}