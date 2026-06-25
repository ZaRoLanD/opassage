import 'package:flutter/material.dart';

abstract class AppColors {
  // Couleurs principales
  static const primary = Color(0xFF4A0080);      // Violet foncé
  static const primaryLight = Color(0xFF6A00B8); // Violet clair
  static const accent = Color(0xFFFFCC00);        // Jaune O'Passage
  static const accentDark = Color(0xFFF5A800);    // Jaune foncé

  // Neutres
  static const background = Color(0xFFF0EFF5);   // Gris très clair (panel login)
  static const white = Color(0xFFFFFFFF);
  static const black = Color(0xFF1A1A1A);
  static const grey = Color(0xFF9E9E9E);
  static const greyLight = Color(0xFFE0E0E0);

  // Textes
  static const textPrimary = Color(0xFF1A1A1A);
  static const textSecondary = Color(0xFF666666);
}

abstract class AppTextStyles {
  static const fontFamily = 'Poppins'; // à ajouter dans pubspec si disponible

  static const logoTitle = TextStyle(
    fontSize: 42,
    fontWeight: FontWeight.w800,
    color: AppColors.accent,
    letterSpacing: -0.5,
  );

  static const tagline = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w400,
    color: AppColors.white,
  );

  static const welcomeTitle = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: AppColors.primary,
  );

  static const label = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  static const buttonText = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.accent,
    letterSpacing: 0.5,
  );
}