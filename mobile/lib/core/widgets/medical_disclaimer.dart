import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// The mandatory medical safety disclaimer. This widget must appear on
/// every screen that shows an AI prediction, symptom result, or image
/// analysis result. Do not remove or shorten this text.
class MedicalDisclaimer extends StatelessWidget {
  const MedicalDisclaimer({super.key});

  static const String text =
      'This application provides AI-assisted health information and screening '
      'only. It does not provide a definitive medical diagnosis. AI results '
      'may be inaccurate. Consult a qualified healthcare professional for '
      'diagnosis and treatment.';

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySmall(isDark ? AppColors.darkTextMuted : AppColors.lightTextMuted),
            ),
          ),
        ],
      ),
    );
  }
}
