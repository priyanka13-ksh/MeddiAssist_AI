import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';

/// Helper utility for requesting explicit camera permission before accessing
/// device live camera for AI medical scan or skin lesion capture.
class CameraPermissionHelper {
  CameraPermissionHelper._();

  static Future<void> requestAndPick({
    required BuildContext context,
    required ImageSource source,
    required VoidCallback onPermissionGranted,
  }) async {
    if (source == ImageSource.gallery) {
      onPermissionGranted();
      return;
    }

    final granted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.camera_alt_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('Camera Permission 📷'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'MedVision AI requires permission to access your camera to capture live medical scans and skin lesion photos for instant AI analysis.',
              style: TextStyle(fontSize: 14, height: 1.4, color: AppColors.lightTextPrimary),
            ),
            SizedBox(height: 12),
            Text(
              'Your live camera images will be processed securely for diagnostic screening.',
              style: TextStyle(fontSize: 12, color: AppColors.lightTextMuted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.videocam_rounded, size: 18),
            label: const Text('Allow & Open Camera'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );

    if (granted == true) {
      onPermissionGranted();
    }
  }
}
