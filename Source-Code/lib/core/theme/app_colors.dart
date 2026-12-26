import 'package:flutter/material.dart';

/// High-contrast, healthcare-appropriate color tokens for MedCabinet.
abstract final class AppColors {
  static const Color primary = Color(0xFF0F766E); // Deep Teal
  static const Color secondary = Color(0xFF0284C7); // Calm Medical Blue

  // Light surfaces
  static const Color lightBackground = Color(0xFFF6F9F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFDCE6E6);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF0B1416);
  static const Color darkSurface = Color(0xFF132024);
  static const Color darkBorder = Color(0xFF24383D);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // Semantic status colors (always paired with icon + text for accessibility)
  static const Color success = Color(0xFF15803D);
  static const Color successBgLight = Color(0xFFDCFCE7);
  static const Color successBgDark = Color(0xFF14532D);

  static const Color warning = Color(0xFFB45309);
  static const Color warningBgLight = Color(0xFFFEF3C7);
  static const Color warningBgDark = Color(0xFF78350F);

  static const Color danger = Color(0xFFB91C1C);
  static const Color dangerBgLight = Color(0xFFFEE2E2);
  static const Color dangerBgDark = Color(0xFF7F1D1D);

  static const Color info = Color(0xFF1D4ED8);
  static const Color infoBgLight = Color(0xFFDBEAFE);
  static const Color infoBgDark = Color(0xFF1E3A8A);
}
