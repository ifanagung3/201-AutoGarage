import 'package:flutter/material.dart';

/// The single colour palette of the app. Screens use these tokens instead of
/// raw hex values so every screen draws from the same set.
class AppColors {
  // Brand: the red of the 201 Auto Garage logo.
  static const Color accentRed = Color(0xFFFF3B45);
  static const Color primary = accentRed;
  static const Color primaryDark = Color(0xFFB91C2C);
  static const Color primarySoft = Color(0xFFFFEEEE);
  static const Color primaryGlow = Color(0x66FF3B45);
  static const Color dangerSoft = Color(0xFFFECACA);
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentRed, primaryDark],
  );

  // Status colours: green only means done/success, blue only means in progress.
  static const Color accentGreen = Color(0xFF10B981);
  static const Color success = accentGreen;
  static const Color successDark = Color(0xFF059669);

  /// Hijau untuk tombol berteks putih dan ikon di latar putih (kontras 5,5:1).
  static const Color successStrong = Color(0xFF047857);
  static const Color info = Color(0xFF2563EB);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerDark = Color(0xFF7F1D1D);

  // Category accents for admin charts and notification types.
  static const Color categoryPink = Color(0xFFEC4899);
  static const Color categoryCyan = Color(0xFF06B6D4);

  // Light surfaces (main app).
  static const Color softBg = Color(0xFFF6F7F9);
  static const Color inputBg = Color(0xFFFFFFFF);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color outline = Color(0xFFE5E7EB);
  static const Color textPrimary = Color(0xFF17191D);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textSubtle = Color(0xFF9CA3AF);

  // Dark surfaces (auth screens and admin).
  static const Color authBg = Color(0xFF0B0E13);
  static const Color darkNavy = Color(0xFF11151C);
  static const Color darkSlate = Color(0xFF1A2029);
  static const Color authInputBg = Color(0xFF171C24);
  static const Color authOutline = Color(0xFF2A313C);
  static const Color authInk = Color(0xFFF2F4F7);
  static const Color authMuted = Color(0xFF9CA6B5);
  static const Color adminNavy = Color(0xFF0F172A);
  static const Color adminSlate = Color(0xFF1E293B);

  static const Color snackBar = Color(0xFF22252B);
  static const Color shadow = Color(0x08000000);

  // Third-party brand marks; only for their logos and buttons.
  static const Color googleBlue = Color(0xFF4285F4);
  static const Color googleGreen = Color(0xFF34A853);
  static const Color googleYellow = Color(0xFFFBBC05);
  static const Color googleRed = Color(0xFFEA4335);
  static const Color facebookBlue = Color(0xFF1877F2);
}
