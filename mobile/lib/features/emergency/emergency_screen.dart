import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

/// Dedicated emergency screen.
///
/// This screen is shown when the symptom risk engine returns EMERGENCY.
/// It provides an option to call India's emergency number 108.
///
/// IMPORTANT:
/// MedVision AI provides AI-assisted screening/triage support only.
/// It does not diagnose medical emergencies or rule them out.
class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  Future<void> _call108(BuildContext context) async {
    final loc = AppLocalizations.of(context);
    final uri = Uri(
      scheme: 'tel',
      path: '108',
    );

    try {
      final canCall = await canLaunchUrl(uri);

      if (!canCall) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              loc.dialerErrorMessage,
            ),
          ),
        );

        return;
      }

      await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            loc.callErrorMessage,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFB71C1C),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(
            AppSpacing.xl,
          ),
          child: Column(
            children: [
              // ------------------------------------------------
              // Close button
              // ------------------------------------------------

              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  tooltip: loc.closeTooltip,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
              ),

              const Spacer(),

              // ------------------------------------------------
              // Warning icon
              // ------------------------------------------------

              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.warning_rounded,
                  color: Colors.white,
                  size: 64,
                ),
              ),

              const SizedBox(
                height: AppSpacing.xl,
              ),

              // ------------------------------------------------
              // Emergency title
              // ------------------------------------------------

              Text(
                loc.emergencyTitle,
                style: AppTypography.displayLarge(
                  Colors.white,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(
                height: AppSpacing.md,
              ),

              // ------------------------------------------------
              // Emergency message
              // ------------------------------------------------

              Text(
                loc.emergencyMessage1,
                style: AppTypography.bodyLarge(
                  Colors.white.withValues(alpha: 0.92),
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(
                height: AppSpacing.md,
              ),

              Text(
                loc.emergencyMessage2,
                style: AppTypography.bodyMedium(
                  Colors.white.withValues(alpha: 0.85),
                ),
                textAlign: TextAlign.center,
              ),

              const Spacer(),

              // ------------------------------------------------
              // CALL 108
              // ------------------------------------------------

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    _call108(context);
                  },
                  icon: const Icon(
                    Icons.call,
                    color: Color(0xFFB71C1C),
                    size: 22,
                  ),
                  label: Text(
                    loc.call108,
                    style: AppTypography.labelLarge(
                      const Color(0xFFB71C1C),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFFB71C1C),
                    padding: const EdgeInsets.symmetric(
                      vertical: 18,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                height: AppSpacing.md,
              ),

              // ------------------------------------------------
              // Emergency care button
              // ------------------------------------------------

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    // Emergency-care location functionality
                    // can be implemented in a later phase.
                  },
                  icon: const Icon(
                    Icons.local_hospital_outlined,
                    color: Colors.white,
                  ),
                  label: Text(
                    loc.findEmergencyCare,
                    style: AppTypography.labelLarge(
                      Colors.white,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(
                      color: Colors.white,
                      width: 1.4,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                    ),
                  ),
                ),
              ),

              const SizedBox(
                height: AppSpacing.lg,
              ),

              // ------------------------------------------------
              // Disclaimer
              // ------------------------------------------------

              Text(
                loc.emergencyDisclaimer,
                style: AppTypography.bodySmall(
                  Colors.white.withValues(alpha: 0.75),
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(
                height: AppSpacing.sm,
              ),
            ],
          ),
        ),
      ),
    );
  }
}