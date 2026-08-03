import 'package:flutter/material.dart';

/// KISANAI Material 3 color system.
/// Values are taken directly from the Stitch design tokens so every
/// screen in the app matches the approved UI exactly.
class AppColors {
  AppColors._();

  // Primary
  static const Color primary = Color(0xFF0D631B);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFF2E7D32);
  static const Color onPrimaryContainer = Color(0xFFCBFFC2);
  static const Color primaryFixed = Color(0xFFA3F69C);
  static const Color primaryFixedDim = Color(0xFF88D982);
  static const Color onPrimaryFixed = Color(0xFF002204);
  static const Color onPrimaryFixedVariant = Color(0xFF005312);
  static const Color inversePrimary = Color(0xFF88D982);

  // Secondary
  static const Color secondary = Color(0xFF006E1C);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color secondaryContainer = Color(0xFF98F994);
  static const Color onSecondaryContainer = Color(0xFF0C7521);
  static const Color secondaryFixed = Color(0xFF98F994);
  static const Color secondaryFixedDim = Color(0xFF7DDC7A);
  static const Color onSecondaryFixed = Color(0xFF002204);
  static const Color onSecondaryFixedVariant = Color(0xFF005313);

  // Tertiary
  static const Color tertiary = Color(0xFF1D622B);
  static const Color onTertiary = Color(0xFFFFFFFF);
  static const Color tertiaryContainer = Color(0xFF387B41);
  static const Color onTertiaryContainer = Color(0xFFC7FFC5);
  static const Color tertiaryFixed = Color(0xFFABF4AC);
  static const Color tertiaryFixedDim = Color(0xFF90D792);
  static const Color onTertiaryFixed = Color(0xFF002107);
  static const Color onTertiaryFixedVariant = Color(0xFF07521D);

  // Error
  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF93000A);

  // Surface
  static const Color surface = Color(0xFFF8FAF7);
  static const Color onSurface = Color(0xFF191C1B);
  static const Color surfaceDim = Color(0xFFD8DBD8);
  static const Color surfaceBright = Color(0xFFF8FAF7);
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF2F4F1);
  static const Color surfaceContainer = Color(0xFFECEEEB);
  static const Color surfaceContainerHigh = Color(0xFFE7E9E6);
  static const Color surfaceContainerHighest = Color(0xFFE1E3E0);
  static const Color surfaceVariant = Color(0xFFE1E3E0);
  static const Color onSurfaceVariant = Color(0xFF40493D);
  static const Color inverseSurface = Color(0xFF2E312F);
  static const Color inverseOnSurface = Color(0xFFEFF1EE);
  static const Color outline = Color(0xFF707A6C);
  static const Color outlineVariant = Color(0xFFBFCABA);
  static const Color background = Color(0xFFF8FAF7);
  static const Color onBackground = Color(0xFF191C1B);
  static const Color surfaceTint = Color(0xFF1B6D24);

  // Convenience aliases used by existing widgets/screens
  static const Color white = Colors.white;
  static const Color card = surfaceContainerLowest;
  static const Color textDark = onSurface;
  static const Color textLight = onSurfaceVariant;
  static const Color success = secondary;
  static const Color warning = Color(0xFFFF9800);
  static const Color divider = outlineVariant;
}
