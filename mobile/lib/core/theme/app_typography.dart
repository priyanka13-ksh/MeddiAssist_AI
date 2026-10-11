import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Centralized typography system. All text styles route through here
/// so font, weight, and sizing stay consistent across the app.
class AppTypography {
  AppTypography._();

  static TextStyle _base({
    required double size,
    required FontWeight weight,
    required Color color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  // Display / headlines
  static TextStyle displayLarge(Color c) => _base(size: 32, weight: FontWeight.w700, color: c, height: 1.2);
  static TextStyle headlineLarge(Color c) => _base(size: 26, weight: FontWeight.w700, color: c, height: 1.25);
  static TextStyle headlineMedium(Color c) => _base(size: 22, weight: FontWeight.w700, color: c, height: 1.25);
  static TextStyle headlineSmall(Color c) => _base(size: 18, weight: FontWeight.w600, color: c, height: 1.3);

  // Titles
  static TextStyle titleLarge(Color c) => _base(size: 17, weight: FontWeight.w600, color: c);
  static TextStyle titleMedium(Color c) => _base(size: 15, weight: FontWeight.w600, color: c);
  static TextStyle titleSmall(Color c) => _base(size: 13, weight: FontWeight.w600, color: c);

  // Body
  static TextStyle bodyLarge(Color c) => _base(size: 16, weight: FontWeight.w400, color: c, height: 1.5);
  static TextStyle bodyMedium(Color c) => _base(size: 14, weight: FontWeight.w400, color: c, height: 1.5);
  static TextStyle bodySmall(Color c) => _base(size: 12, weight: FontWeight.w400, color: c, height: 1.4);

  // Labels / buttons
  static TextStyle labelLarge(Color c) => _base(size: 15, weight: FontWeight.w600, color: c, letterSpacing: 0.2);
  static TextStyle labelMedium(Color c) => _base(size: 13, weight: FontWeight.w600, color: c, letterSpacing: 0.2);
  static TextStyle labelSmall(Color c) => _base(size: 11, weight: FontWeight.w600, color: c, letterSpacing: 0.3);

  // Convenience shortcuts using default light/dark primary text — prefer
  // context-based color lookups (Theme.of(context)) in widgets when possible.
  static TextStyle get button => _base(size: 15, weight: FontWeight.w600, color: Colors.white, letterSpacing: 0.2);
}
