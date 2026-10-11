import 'package:flutter/material.dart';

/// Centralized color system for MedVision AI.
/// Do not hardcode colors anywhere else in the app — always reference AppColors.
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF2F6FED);
  static const Color primaryDark = Color(0xFF1E4FB8);
  static const Color primaryLight = Color(0xFFE8F0FE);
  static const Color secondary = Color(0xFF15C39A);
  static const Color secondaryDark = Color(0xFF0E9C7B);

  // Risk levels
  static const Color riskLow = Color(0xFF22A559);
  static const Color riskModerate = Color(0xFFE8A317);
  static const Color riskHigh = Color(0xFFE85D3B);
  static const Color riskEmergency = Color(0xFFD32F2F);

  // Neutral - Light theme
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceAlt = Color(0xFFF7FAFC);
  static const Color lightBorder = Color(0xFFE2E8F0);
  static const Color lightTextPrimary = Color(0xFF10182B);
  static const Color lightTextSecondary = Color(0xFF5A6478);
  static const Color lightTextMuted = Color(0xFF8D96A8);

  // Neutral - Dark theme
  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF141B2E);
  static const Color darkSurfaceAlt = Color(0xFF1B2337);
  static const Color darkBorder = Color(0xFF262F45);
  static const Color darkTextPrimary = Color(0xFFF3F6FB);
  static const Color darkTextSecondary = Color(0xFFAEB7C9);
  static const Color darkTextMuted = Color(0xFF7C869C);

  // Semantic
  static const Color success = Color(0xFF22A559);
  static const Color warning = Color(0xFFE8A317);
  static const Color error = Color(0xFFE23D3D);
  static const Color info = Color(0xFF2F6FED);

  // Gradients (used sparingly — main AI card and emergency screen only)
  static const List<Color> aiGradient = [Color(0xFF2F6FED), Color(0xFF15C39A)];
  static const List<Color> emergencyGradient = [Color(0xFFD32F2F), Color(0xFFB71C1C)];

  static Color riskColor(String level) {
    switch (level.toUpperCase()) {
      case 'LOW':
        return riskLow;
      case 'MODERATE':
        return riskModerate;
      case 'HIGH':
        return riskHigh;
      case 'EMERGENCY':
        return riskEmergency;
      default:
        return riskLow;
    }
  }
}
