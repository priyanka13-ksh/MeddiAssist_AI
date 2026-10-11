import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';
import '../utils/camera_permission_helper.dart';
import 'app_cards.dart';

/// Selectable chip for the multi-step symptom picker.
class SymptomChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const SymptomChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration:
            const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark
                  ? AppColors.darkSurface
                  : AppColors.lightSurface),
          borderRadius:
              BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : (isDark
                    ? AppColors.darkBorder
                    : AppColors.lightBorder),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (selected) ...[
              const Icon(
                Icons.check_rounded,
                size: 16,
                color: Colors.white,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTypography.bodyMedium(
                selected
                    ? Colors.white
                    : (isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Doctor listing card used in the Appointments module.
class DoctorCard extends StatelessWidget {
  final String name;
  final String specialty;
  final double rating;
  final String nextSlot;
  final VoidCallback onTap;

  const DoctorCard({
    super.key,
    required this.name,
    required this.specialty,
    required this.rating,
    required this.nextSlot,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor =
        Theme.of(context)
                .textTheme
                .bodyLarge
                ?.color ??
            AppColors.lightTextPrimary;

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor:
                AppColors.primaryLight,
            child: Text(
              name.trim().isNotEmpty
                  ? name.trim()[0]
                  : '?',
              style: AppTypography.titleLarge(
                AppColors.primary,
              ),
            ),
          ),

          const SizedBox(
            width: AppSpacing.md,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTypography.titleMedium(
                    textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  specialty,
                  style: AppTypography.bodySmall(
                    AppColors.lightTextMuted,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      rating.toStringAsFixed(1),
                      style: AppTypography.labelSmall(
                        textColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppColors.lightTextMuted,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      nextSlot,
                      style: AppTypography.labelSmall(
                        AppColors.lightTextMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.lightTextMuted,
          ),
        ],
      ),
    );
  }
}

/// Row card for an upcoming or past appointment.
class AppointmentCard extends StatelessWidget {
  final String doctorName;
  final String specialty;
  final String dateTime;
  final String status;
  final VoidCallback onTap;
  final VoidCallback? onCancel;

  const AppointmentCard({
    super.key,
    required this.doctorName,
    required this.specialty,
    required this.dateTime,
    required this.status,
    required this.onTap,
    this.onCancel,
  });

  Color get _statusColor {
    switch (status.toLowerCase()) {
      case 'upcoming':
        return AppColors.primary;

      case 'completed':
        return AppColors.success;

      case 'cancelled':
        return AppColors.error;

      default:
        return AppColors.lightTextMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textColor =
        Theme.of(context)
                .textTheme
                .bodyLarge
                ?.color ??
            AppColors.lightTextPrimary;

    final isUpcoming = status.toLowerCase() == 'upcoming';

    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 4,
            height: 46,
            decoration: BoxDecoration(
              color: _statusColor,
              borderRadius:
                  BorderRadius.circular(4),
            ),
          ),

          const SizedBox(
            width: AppSpacing.md,
          ),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  doctorName,
                  style: AppTypography.titleMedium(
                    textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$specialty • $dateTime',
                  style: AppTypography.bodySmall(
                    AppColors.lightTextMuted,
                  ),
                ),
              ],
            ),
          ),

          Container(
            padding:
                const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: _statusColor.withOpacity(0.12),
              borderRadius:
                  BorderRadius.circular(
                AppRadius.pill,
              ),
            ),
            child: Text(
              status,
              style: AppTypography.labelSmall(
                _statusColor,
              ),
            ),
          ),

          if (isUpcoming && onCancel != null)
            IconButton(
              icon: const Icon(
                Icons.cancel_outlined,
                color: AppColors.error,
                size: 20,
              ),
              tooltip: 'Cancel Appointment',
              onPressed: onCancel,
            ),
        ],
      ),
    );
  }
}

/// Upload target for the medical image analysis flow:
/// shows placeholder, preview, and replace/remove controls.
///
/// Supports Flutter Web as well as desktop/mobile.
/// On Web, Image.file() is not supported, so the
/// selected file is displayed using its browser object URL.
class ImageUploadCard extends StatelessWidget {
  final File? imageFile;

  final VoidCallback onPickGallery;
  final VoidCallback onPickCamera;
  final VoidCallback onRemove;

  const ImageUploadCard({
    super.key,
    required this.imageFile,
    required this.onPickGallery,
    required this.onPickCamera,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    if (imageFile != null) {
      return Column(
        children: [
          ClipRRect(
            borderRadius:
                BorderRadius.circular(
              AppRadius.lg,
            ),
            child: kIsWeb
                ? Image.network(
                    imageFile!.path,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                : Image.file(
                    imageFile!,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
          ),

          const SizedBox(
            height: AppSpacing.md,
          ),

          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickGallery,
                  icon: const Icon(
                    Icons.refresh_rounded,
                    size: 18,
                  ),
                  label: const Text(
                    'Replace',
                  ),
                ),
              ),

              const SizedBox(
                width: AppSpacing.sm,
              ),

              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 18,
                    color: AppColors.error,
                  ),
                  label: Text(
                    'Remove',
                    style:
                        AppTypography.labelLarge(
                      AppColors.error,
                    ),
                  ),
                  style:
                      OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Container(
      height: 220,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.darkSurfaceAlt
            : AppColors.lightSurfaceAlt,
        borderRadius:
            BorderRadius.circular(
          AppRadius.lg,
        ),
        border: Border.all(
          color: isDark
              ? AppColors.darkBorder
              : AppColors.lightBorder,
          style: BorderStyle.solid,
          width: 1.4,
        ),
      ),
      child: Column(
        mainAxisAlignment:
            MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.cloud_upload_outlined,
            size: 40,
            color: AppColors.lightTextMuted,
          ),

          const SizedBox(
            height: AppSpacing.sm,
          ),

          Text(
            'Upload a medical image',
            style: AppTypography.bodyMedium(
              AppColors.lightTextMuted,
            ),
          ),

          const SizedBox(
            height: AppSpacing.lg,
          ),

          Row(
            mainAxisAlignment:
                MainAxisAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: onPickGallery,
                icon: const Icon(
                  Icons.photo_library_outlined,
                  size: 18,
                ),
                label: const Text(
                  'Gallery',
                ),
                style:
                    OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
              ),

              const SizedBox(
                width: AppSpacing.sm,
              ),

              OutlinedButton.icon(
                onPressed: () => CameraPermissionHelper.requestAndPick(
                  context: context,
                  source: ImageSource.camera,
                  onPermissionGranted: onPickCamera,
                ),
                icon: const Icon(
                  Icons.camera_alt_outlined,
                  size: 18,
                  color: AppColors.primary,
                ),
                label: const Text(
                  'Camera',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  side: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}