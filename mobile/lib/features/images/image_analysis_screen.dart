import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/l10n/app_translations.dart';
import '../../core/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_buttons.dart';
import '../../core/widgets/domain_widgets.dart';
import '../../core/widgets/medical_disclaimer.dart';
import '../../core/widgets/responsive_layout.dart';
import '../../providers/profile_provider.dart';
import '../../services/image_api_service.dart';

class ImageAnalysisScreen
    extends StatefulWidget {
  const ImageAnalysisScreen({
    super.key,
  });

  @override
  State<ImageAnalysisScreen>
      createState() =>
          _ImageAnalysisScreenState();
}

class _ImageAnalysisScreenState
    extends State<ImageAnalysisScreen> {
  File? _image;

  XFile? _pickedImage;

  bool _analyzing = false;

  final ImagePicker _picker =
      ImagePicker();

  final ImageApiService _apiService =
      ImageApiService();

  // ----------------------------------------------------------
  // PICK IMAGE
  // ----------------------------------------------------------

  Future<void> _pick(
    ImageSource source,
  ) async {
    try {
      final XFile? picked =
          await _picker.pickImage(
        source: source,
        preferredCameraDevice: source == ImageSource.camera ? CameraDevice.rear : CameraDevice.front,
        imageQuality: 90,
      );

      if (picked == null) {
        return;
      }

      setState(() {
        _pickedImage = picked;
        _image = File(picked.path);
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Unable to select image: $e',
          ),
        ),
      );
    }
  }

  // ----------------------------------------------------------
  // ANALYZE
  // ----------------------------------------------------------

  Future<void> _analyze() async {
    if (_pickedImage == null) {
      return;
    }

    setState(() {
      _analyzing = true;
    });

    try {
      final Map<String, dynamic>
          result =
          await _apiService.analyzeImage(
        _pickedImage!,
        profileId: int.tryParse(
          context.read<ProfileProvider>().activeProfileId ?? '',
        ),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _analyzing = false;
      });

      Navigator.of(context).pushNamed(
        AppRoutes.imageResult,
        arguments: result,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        _analyzing = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst(
                  'Exception: ',
                  '',
                ),
          ),
          backgroundColor:
              AppColors.error,
        ),
      );
    }
  }

  // ----------------------------------------------------------
  // REMOVE IMAGE
  // ----------------------------------------------------------

  void _removeImage() {
    setState(() {
      _image = null;
      _pickedImage = null;
    });
  }

  // ----------------------------------------------------------
  // BUILD
  // ----------------------------------------------------------

  @override
  Widget build(
    BuildContext context,
  ) {
    final textColor =
        Theme.of(context)
                .textTheme
                .headlineSmall
                ?.color ??
            AppColors.lightTextPrimary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr('chestXrayTitle'),
        ),
      ),

      body: SafeArea(
        child: ResponsiveWrapper(
          maxWidth: 650.0,
          showCard: false,
          child: ListView(
          padding: const EdgeInsets.all(
            AppSpacing.lg,
          ),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                'assets/images/xray_analysis_banner.png',
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              context.tr('chestXrayTitle'),
              style: AppTypography.headlineSmall(
                textColor,
              ),
            ),
            const SizedBox(
              height: AppSpacing.xs,
            ),
            Text(
              context.tr('chestXraySub'),
              style: AppTypography.bodyMedium(
                AppColors.lightTextMuted,
              ),
            ),
            const SizedBox(
              height: AppSpacing.xl,
            ),

            ImageUploadCard(
              imageFile: _image,

              onPickGallery: () =>
                  _pick(
                ImageSource.gallery,
              ),

              onPickCamera: () =>
                  _pick(
                ImageSource.camera,
              ),

              onRemove:
                  _removeImage,
            ),

            const SizedBox(
              height: AppSpacing.xl,
            ),

            PrimaryButton(
              label: context.tr('analyzeImage'),
              icon:
                  Icons.auto_awesome,
              isLoading: _analyzing,

              onPressed:
                  _pickedImage == null ||
                          _analyzing
                      ? null
                      : _analyze,
            ),

            const SizedBox(
              height: AppSpacing.xl,
            ),

            const MedicalDisclaimer(),
          ],
        ),
      ),
    ),
    );
  }
}