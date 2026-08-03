import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Typography scale mirroring the Stitch design tokens
/// (display-lg, headline-lg, title-lg, body-lg/md, label-lg/md).
class AppTextStyles {
  AppTextStyles._();

  static TextStyle _inter({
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

  static TextStyle displayLg({Color color = AppColors.onPrimary}) => _inter(
        size: 42,
        weight: FontWeight.w400,
        color: color,
        letterSpacing: -0.25,
      );

  static TextStyle headlineLg({Color color = AppColors.onSurface}) => _inter(
        size: 28,
        weight: FontWeight.w600,
        color: color,
      );

  static TextStyle titleLg({Color color = AppColors.onSurface}) => _inter(
        size: 20,
        weight: FontWeight.w500,
        color: color,
      );

  static TextStyle bodyLg({Color color = AppColors.onSurface}) => _inter(
        size: 16,
        weight: FontWeight.w400,
        color: color,
        letterSpacing: 0.5,
      );

  static TextStyle bodyMd({Color color = AppColors.onSurfaceVariant}) => _inter(
        size: 14,
        weight: FontWeight.w400,
        color: color,
        letterSpacing: 0.25,
      );

  static TextStyle labelLg({Color color = AppColors.onSurface}) => _inter(
        size: 14,
        weight: FontWeight.w500,
        color: color,
        letterSpacing: 0.1,
      );

  static TextStyle labelMd({Color color = AppColors.onSurfaceVariant}) => _inter(
        size: 12,
        weight: FontWeight.w500,
        color: color,
        letterSpacing: 0.5,
      );

  // Legacy aliases kept so existing screens/widgets keep compiling.
  static TextStyle get heading => headlineLg();
  static TextStyle get subHeading => titleLg();
  static TextStyle get body => bodyMd();
  static TextStyle get title => labelLg();
}
