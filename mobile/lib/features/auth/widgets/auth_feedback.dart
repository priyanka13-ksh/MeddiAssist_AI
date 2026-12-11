import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/validators.dart';

/// Inline error banner displayed on authentication forms when submission fails.
class AuthErrorBanner extends StatelessWidget {
  final String? message;

  const AuthErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    if (message == null || message!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.error_outline_rounded,
              color: AppColors.error,
              size: 18,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message!,
              style: AppTypography.bodySmall(AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact live checklist of registration password requirements.
class PasswordRequirementsView extends StatelessWidget {
  final String password;

  const PasswordRequirementsView({super.key, required this.password});

  @override
  Widget build(BuildContext context) {
    final checks = Validators.evaluatePassword(password);
    final hasInput = password.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: checks.allMet && hasInput
              ? AppColors.success.withValues(alpha: 0.45)
              : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RequirementRow(
            label: 'At least 8 characters',
            met: checks.hasMinLength,
            hasInput: hasInput,
          ),
          _RequirementRow(
            label: 'Uppercase (A-Z) & lowercase (a-z) letters',
            met: checks.hasUpperAndLower,
            hasInput: hasInput,
          ),
          _RequirementRow(
            label: 'At least one number (0-9)',
            met: checks.hasDigit,
            hasInput: hasInput,
          ),
          _RequirementRow(
            label: 'At least one special character (!@#\$%^&*)',
            met: checks.hasSpecialChar,
            hasInput: hasInput,
          ),
          if (!checks.hasNoSpaces)
            _RequirementRow(
              label: 'No spaces allowed',
              met: false,
              hasInput: hasInput,
            ),
        ],
      ),
    );
  }
}

class _RequirementRow extends StatelessWidget {
  final String label;
  final bool met;
  final bool hasInput;

  const _RequirementRow({
    required this.label,
    required this.met,
    required this.hasInput,
  });

  @override
  Widget build(BuildContext context) {
    final color = met
        ? AppColors.success
        : (hasInput ? AppColors.lightTextSecondary : AppColors.lightTextMuted);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 15,
            color: color,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySmall(color),
            ),
          ),
        ],
      ),
    );
  }
}
