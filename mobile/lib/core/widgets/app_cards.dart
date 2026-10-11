import 'package:flutter/material.dart';
import '../l10n/app_translations.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Section header used across list/dashboard screens,
/// with optional trailing "See all" action.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor =
        Theme.of(context).textTheme.headlineSmall?.color;

    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.sm,
      ),
      child: Row(
        mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: AppTypography.titleLarge(
              textColor ??
                  AppColors.lightTextPrimary,
            ),
          ),
          if (actionLabel != null)
            GestureDetector(
              onTap: onActionTap,
              child: Text(
                actionLabel!,
                style: AppTypography.labelMedium(
                  AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Main hero "MedVision AI" card on the home dashboard,
/// with quick entry points into symptom checking
/// and image analysis.
class AIAnalysisCard extends StatelessWidget {
  final VoidCallback onCheckSymptoms;
  final VoidCallback onAnalyzeImage;

  const AIAnalysisCard({
    super.key,
    required this.onCheckSymptoms,
    required this.onAnalyzeImage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(
        AppSpacing.xl,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.aiGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(
          AppRadius.xl,
        ),
        boxShadow: AppShadows.floating(
          Theme.of(context).brightness ==
              Brightness.dark,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Image.asset(
              'assets/images/dxgpt_hero_banner.jpg',
              height: 155,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Image.asset(
                'assets/images/ai_doctor_banner.png',
                height: 155,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(
                    alpha: 0.18,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    AppRadius.md,
                  ),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 22,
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
                      'MedVision AI',
                      style:
                          AppTypography.headlineSmall(
                        Colors.white,
                      ),
                    ),
                    Text(
                      'AI-Assisted Health Analysis',
                      style:
                          AppTypography.bodySmall(
                        Colors.white.withValues(
                          alpha: 0.9,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(
            height: AppSpacing.xl,
          ),

          Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: 'Check Symptoms — Multi-step AI Health Assessment',
                  child: ElevatedButton.icon(
                    onPressed: onCheckSymptoms,
                    icon: const Icon(
                      Icons.checklist_rtl_rounded,
                      color: AppColors.primaryDark,
                      size: 18,
                    ),
                    label: Text(
                      context.tr('banner_check_symptoms'),
                      style: AppTypography.labelMedium(
                        AppColors.primaryDark,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                width: AppSpacing.sm,
              ),

              Expanded(
                child: Tooltip(
                  message: 'Analyze Image — X-Ray & Medical Scan Analysis with Grad-CAM',
                  child: OutlinedButton.icon(
                    onPressed: onAnalyzeImage,
                    icon: const Icon(
                      Icons.image_search_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: Text(
                      context.tr('banner_analyze_xray'),
                      style: AppTypography.labelMedium(
                        Colors.white,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: Colors.white,
                        width: 1.3,
                      ),
                    ),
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

/// Generic bordered card wrapper matching the app's card theme with hover/tap scaling animations.
class AppCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scale = _isPressed ? 0.98 : (_isHovered ? 1.015 : 1.0);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOutCubic,
        child: Material(
          color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            onTapDown: (_) => setState(() => _isPressed = true),
            onTapUp: (_) => setState(() => _isPressed = false),
            onTapCancel: () => setState(() => _isPressed = false),
            onTap: widget.onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: widget.padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                border: Border.all(
                  color: _isHovered
                      ? AppColors.primary.withOpacity(0.5)
                      : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  width: _isHovered ? 1.2 : 1.0,
                ),
                boxShadow: _isHovered
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        )
                      ]
                    : [],
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Compact metric tile for the health dashboard.
class HealthMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final bool manuallyEntered;
  final VoidCallback? onTap;

  const HealthMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    this.manuallyEntered = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textColor =
        Theme.of(context)
                .textTheme
                .bodyLarge
                ?.color ??
            AppColors.lightTextPrimary;

    final isEntered = value.trim().isNotEmpty && value.trim() != '--';

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment:
                MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                icon,
                color: AppColors.primary,
                size: 20,
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: (isEntered ? AppColors.secondary : AppColors.primary)
                      .withValues(
                    alpha: 0.12,
                  ),
                  borderRadius:
                      BorderRadius.circular(
                    AppRadius.sm,
                  ),
                ),
                child: Text(
                  isEntered ? 'Entered' : '+ Add',
                  style:
                      AppTypography.labelSmall(
                    isEntered ? AppColors.secondaryDark : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(
            height: AppSpacing.md,
          ),

          Row(
            crossAxisAlignment:
                CrossAxisAlignment.baseline,
            textBaseline:
                TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style:
                    AppTypography.headlineMedium(
                  isEntered ? textColor : AppColors.lightTextMuted,
                ),
              ),
              const SizedBox(
                width: 4,
              ),
              if (isEntered)
                Text(
                  unit,
                  style:
                      AppTypography.bodySmall(
                    AppColors.lightTextMuted,
                  ),
                ),
            ],
          ),

          const SizedBox(
            height: 2,
          ),

          Text(
            label,
            style:
                AppTypography.bodySmall(
              AppColors.lightTextMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Row card representing a stored PDF health report.
class ReportCard extends StatelessWidget {
  final String title;
  final String date;
  final String type;
  final VoidCallback onView;
  final VoidCallback onShare;
  final VoidCallback? onDelete;

  const ReportCard({
    super.key,
    required this.title,
    required this.date,
    required this.type,
    required this.onView,
    required this.onShare,
    this.onDelete,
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
      onTap: onView,
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius:
                  BorderRadius.circular(
                AppRadius.md,
              ),
            ),
            child: const Icon(
              Icons.description_outlined,
              color: AppColors.primary,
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
                  title,
                  style:
                      AppTypography.titleMedium(
                    textColor,
                  ),
                ),
                const SizedBox(
                  height: 2,
                ),
                Text(
                  '$type • $date',
                  style:
                      AppTypography.bodySmall(
                    AppColors.lightTextMuted,
                  ),
                ),
              ],
            ),
          ),

          IconButton(
            icon: const Icon(
              Icons.download_rounded,
              color: AppColors.primary,
              size: 20,
            ),
            tooltip: 'Download',
            onPressed: onView,
          ),
          IconButton(
            icon: const Icon(
              Icons.share_rounded,
              color: AppColors.secondaryDark,
              size: 20,
            ),
            tooltip: 'Share',
            onPressed: onShare,
          ),
          if (onDelete != null)
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.error,
                size: 20,
              ),
              tooltip: 'Delete',
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}