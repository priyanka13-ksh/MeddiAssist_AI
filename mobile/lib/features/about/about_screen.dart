import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/medical_disclaimer.dart';
import '../../core/widgets/responsive_layout.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.headlineMedium?.color ?? AppColors.lightTextPrimary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('About MedVision AI'),
      ),
      body: SafeArea(
        child: ResponsiveWrapper(
          maxWidth: 750.0,
          showCard: false,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.xl),
            children: [
              const Center(
                child: AppLogo(size: 88.0, animate: true, showText: true, subtitle: 'Version 1.0.0 Pro • AI Healthcare Platform'),
              ),
              const SizedBox(height: AppSpacing.xxl),
              
              Text('Overview', style: AppTypography.titleLarge(textColor)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'MedVision AI is an intelligent healthcare platform combining multi-modal Artificial Intelligence to deliver symptom assessments, chest X-ray diagnostic assistance with Grad-CAM heatmaps, skin lesion screening, and a 24/7 AI Health Assistant.',
                style: AppTypography.bodyMedium(AppColors.lightTextSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),

              Text('Core AI Features', style: AppTypography.titleLarge(textColor)),
              const SizedBox(height: AppSpacing.md),
              const _FeatureTile(
                icon: Icons.checklist_rtl_rounded,
                title: 'AI Symptom Assessment',
                description: 'Machine learning model trained on diagnostic dataset to evaluate symptoms, estimate condition probability, and compute risk levels.',
              ),
              const SizedBox(height: AppSpacing.sm),
              const _FeatureTile(
                icon: Icons.image_search_rounded,
                title: 'Medical Image Analysis & Grad-CAM',
                description: 'Deep learning vision model for analyzing chest X-rays, providing visual heatmaps that highlight key regions of diagnostic interest.',
              ),
              const SizedBox(height: AppSpacing.sm),
              const _FeatureTile(
                icon: Icons.healing_rounded,
                title: 'Skin Lesion Screening',
                description: 'Dermatological image classification providing early screening insights for skin anomalies.',
              ),
              const SizedBox(height: AppSpacing.sm),
              const _FeatureTile(
                icon: Icons.support_agent_rounded,
                title: 'Gemini AI Health Assistant',
                description: 'Interactive natural language chatbot offering 24/7 medical guidance, first aid information, and wellness tips.',
              ),

              const SizedBox(height: AppSpacing.xxl),
              Text('Technology & Architecture', style: AppTypography.titleLarge(textColor)),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '• Frontend: Flutter Cross-Platform Framework\n'
                '• Backend: FastAPI (Python 3.12) REST API\n'
                '• AI Services: Scikit-Learn, TensorFlow, PyTorch & Google Gemini\n'
                '• Database: SQLite + SQLAlchemy ORM\n'
                '• Authentication: Firebase Authentication',
                style: AppTypography.bodyMedium(AppColors.lightTextSecondary),
              ),

              const SizedBox(height: AppSpacing.xxl),
              const MedicalDisclaimer(),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _FeatureTile({required this.icon, required this.title, required this.description});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '$title — Learn details about this AI feature',
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? AppColors.darkSurface : AppColors.lightSurfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.lightBorder),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.titleMedium(AppColors.lightTextPrimary)),
                  const SizedBox(height: 4),
                  Text(description, style: AppTypography.bodySmall(AppColors.lightTextSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
