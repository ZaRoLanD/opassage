import 'package:flutter/material.dart';

const appTextScaleFactor = 0.90;

/// Réduit légèrement la typographie de l'application sans ignorer le réglage
/// d'accessibilité choisi par l'utilisateur dans son téléphone.
@immutable
final class AppTextScaler extends TextScaler {
  final TextScaler systemScaler;

  const AppTextScaler(this.systemScaler);

  @override
  double scale(double fontSize) =>
      systemScaler.scale(fontSize) * appTextScaleFactor;

  @override
  double get textScaleFactor => scale(1);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppTextScaler && other.systemScaler == systemScaler;

  @override
  int get hashCode => systemScaler.hashCode;
}

abstract class AppColors {
  static const primary = Color(0xFF4A0080);
  static const primaryLight = Color(0xFF6A00B8);
  static const accent = Color(0xFFFFCC00);
  static const accentDark = Color(0xFFF5A800);

  static const background = Color(0xFFF0EFF5);
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF1A1A1A);
  static const grey = Color(0xFF9E9E9E);
  static const greyLight = Color(0xFFE0E0E0);

  static const textPrimary = Color(0xFF1A1A1A);
  static const textSecondary = Color(0xFF666666);
}

abstract class AppTextStyles {
  static const fontFamily = 'Inter';

  static const logoTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 42,
    fontWeight: FontWeight.w800,
    color: AppColors.accent,
    letterSpacing: -0.5,
  );

  // Slogan — Inter Regular 400, taille modérée
  static const tagline = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w400,
    color: AppColors.white,
    letterSpacing: 0.2,
  );

  static const welcomeTitle = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );

  static const label = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static const buttonText = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.accent,
    letterSpacing: 0.5,
  );
}

ThemeData buildAppTheme() {
  return ThemeData(
    fontFamily: AppTextStyles.fontFamily,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
    ),
    useMaterial3: true,
  );
}
