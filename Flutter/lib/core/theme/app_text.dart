import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppText {
  static TextStyle heading(double size, Color c, {double ls = 0, double? h}) =>
      GoogleFonts.plusJakartaSans(
          fontSize: size, fontWeight: FontWeight.w600, color: c, letterSpacing: ls, height: h);

  static TextStyle body(double size, Color c,
      {FontWeight w = FontWeight.w400, double ls = 0, double? h}) =>
      GoogleFonts.inter(
          fontSize: size, fontWeight: w, color: c, letterSpacing: ls, height: h);

  static TextTheme textTheme(AppColors c) => TextTheme(
    headlineSmall: heading(24, c.textPrimary, ls: -0.6, h: 32 / 24),
    titleLarge: heading(20, c.textPrimary, ls: -0.2, h: 28 / 20),
    bodyMedium: body(14, c.textSecondary, h: 20 / 14),
    labelLarge: body(14, c.textPrimary, w: FontWeight.w600, ls: 0.14),
    labelMedium: body(12, c.textSecondary, w: FontWeight.w500, ls: 0.24),
    labelSmall: body(11, c.textSecondary, w: FontWeight.w500, ls: 0.33),
  );
}