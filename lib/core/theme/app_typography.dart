import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTypography {
  AppTypography._();

  static TextStyle _base({
    required double size,
    required FontWeight weight,
    Color? color,
    double? height,
  }) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        color: color, // <-- Removed the hardcoded AppColors.textPrimary default
        height: height,
        letterSpacing: -0.1,
      );

  static TextStyle get displayLarge =>
      _base(size: 32, weight: FontWeight.w700, height: 1.2);
  static TextStyle get displayMedium =>
      _base(size: 28, weight: FontWeight.w700, height: 1.2);
  static TextStyle get headlineLarge =>
      _base(size: 24, weight: FontWeight.w600, height: 1.25);
  static TextStyle get headlineMedium =>
      _base(size: 20, weight: FontWeight.w600, height: 1.3);
  static TextStyle get titleLarge => _base(size: 18, weight: FontWeight.w600);
  static TextStyle get titleMedium => _base(size: 16, weight: FontWeight.w600);
  static TextStyle get bodyLarge => _base(size: 16, weight: FontWeight.w400);
  static TextStyle get bodyMedium => _base(size: 14, weight: FontWeight.w400);
  static TextStyle get bodySmall => _base(size: 13, weight: FontWeight.w400);
  static TextStyle get labelLarge => _base(size: 14, weight: FontWeight.w600);
  static TextStyle get labelMedium => _base(size: 12, weight: FontWeight.w600);
  static TextStyle get numberLarge =>
      _base(size: 28, weight: FontWeight.w600, height: 1.1);
  static TextStyle get numberMedium => _base(size: 20, weight: FontWeight.w600);
  static TextStyle get numberSmall => _base(size: 14, weight: FontWeight.w500);
}
