import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_text.dart';

class AppTheme {
  static const double rCard = 12;
  static const double rPill = 9999;

  static ThemeData light() => _build(AppColors.light, Brightness.light);
  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors c, Brightness b) {
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: c.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: c.primary,
        brightness: b,
      ).copyWith(
        primary: c.primary,
        onPrimary: c.onPrimary,
        surface: c.surface,
        onSurface: c.textPrimary,
      ),
      textTheme: AppText.textTheme(c),
      extensions: [c],
      dividerColor: c.divider,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceVariant,
        hintStyle: AppText.body(14, c.hint),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: _border(c, false),
        enabledBorder: _border(c, false),
        focusedBorder: _border(c, true),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          shape: const StadiumBorder(),
          textStyle: AppText.body(14, c.onPrimary, w: FontWeight.w600, ls: 0.14),
        ),
      ),
    );
  }

  static OutlineInputBorder _border(AppColors c, bool focused) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(rCard),
    borderSide: c.border.a == 0 && !focused
        ? BorderSide.none
        : BorderSide(color: focused ? c.link : c.border, width: 1),
  );
}