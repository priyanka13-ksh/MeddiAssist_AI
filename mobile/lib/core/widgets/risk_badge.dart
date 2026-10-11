import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_typography.dart';

/// Displays a risk level (LOW / MODERATE / HIGH / EMERGENCY) as a pill badge.
class RiskBadge extends StatelessWidget {
  final String level;
  final bool large;

  const RiskBadge({super.key, required this.level, this.large = false});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.riskColor(level);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 16 : 12, vertical: large ? 8 : 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            level.toUpperCase(),
            style: (large ? AppTypography.labelMedium(color) : AppTypography.labelSmall(color)),
          ),
        ],
      ),
    );
  }
}

/// Prominent, unmissable emergency call-to-action card. Used on result
/// screens and the dedicated emergency screen. Never nest this behind
/// scrolling — it must always be immediately visible when risk is EMERGENCY.
class EmergencyCard extends StatelessWidget {
  final VoidCallback onCallPressed;
  final VoidCallback? onFindCarePressed;
  final String message;

  const EmergencyCard({
    super.key,
    required this.onCallPressed,
    this.onFindCarePressed,
    this.message = 'Your reported symptoms may require immediate medical attention.',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.emergencyGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.warning_rounded, color: Colors.white, size: 26),
              const SizedBox(width: 10),
              Text('EMERGENCY', style: AppTypography.headlineSmall(Colors.white)),
            ],
          ),
          const SizedBox(height: 10),
          Text(message, style: AppTypography.bodyMedium(Colors.white.withOpacity(0.92))),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onCallPressed,
                  icon: const Icon(Icons.call, color: Color(0xFFD32F2F)),
                  label: Text('CALL 108', style: AppTypography.labelLarge(const Color(0xFFD32F2F))),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              if (onFindCarePressed != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onFindCarePressed,
                    icon: const Icon(Icons.local_hospital_outlined, color: Colors.white),
                    label: Text('Find Care', style: AppTypography.labelLarge(Colors.white)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white, width: 1.4),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
