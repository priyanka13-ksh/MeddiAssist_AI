import 'package:flutter/material.dart';

/// Centralized elevation/shadow system. Keep shadows subtle — this is a
/// clinical, trustworthy product, not a flashy consumer app.
class AppShadows {
  AppShadows._();

  static List<BoxShadow> card(bool isDark) => [
        BoxShadow(
          color: isDark ? Colors.black.withOpacity(0.35) : const Color(0xFF10182B).withOpacity(0.06),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> subtle(bool isDark) => [
        BoxShadow(
          color: isDark ? Colors.black.withOpacity(0.25) : const Color(0xFF10182B).withOpacity(0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> floating(bool isDark) => [
        BoxShadow(
          color: isDark ? Colors.black.withOpacity(0.45) : const Color(0xFF10182B).withOpacity(0.10),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];
}
