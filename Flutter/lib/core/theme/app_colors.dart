import 'package:flutter/material.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color background, surface, surfaceVariant, primary, onPrimary;
  final Color textPrimary, textSecondary, textMuted, hint, border, divider, link;
  final Color tabActive, onTabActive;
  // dashboard tokens
  final Color textSoft, accent, accentContainer, onAccentContainer;
  final Color chipBg, onChip, secondary, onSecondary, danger, navInactive, pill;

  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.primary,
    required this.onPrimary,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.hint,
    required this.border,
    required this.divider,
    required this.link,
    required this.tabActive,
    required this.onTabActive,
    required this.textSoft,
    required this.accent,
    required this.accentContainer,
    required this.onAccentContainer,
    required this.chipBg,
    required this.onChip,
    required this.secondary,
    required this.onSecondary,
    required this.danger,
    required this.navInactive,
    required this.pill,
  });

  static const light = AppColors(
    background: Color(0xFFFAF9F5),
    surface: Color(0xFFFFFFFF),
    surfaceVariant: Color(0xFFF4F4F0),
    primary: Color(0xFF0F1743),
    onPrimary: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF1B1C1A),
    textSecondary: Color(0xFF46464F),
    textMuted: Color(0xFF46464F),
    hint: Color(0xFF767680),
    border: Color(0x00000000),
    divider: Color(0xFFE3E2DF),
    link: Color(0xFF455D97),
    tabActive: Color(0xFFFFFFFF),
    onTabActive: Color(0xFF1B1C1A),
    textSoft: Color(0xFF46464F),
    accent: Color(0xFFEEE2BE),
    accentContainer: Color(0xFFEEE2BE),
    onAccentContainer: Color(0xFF211B05),
    chipBg: Color(0xFFDAE2FF),
    onChip: Color(0xFF001946),
    secondary: Color(0xFF455D97),
    onSecondary: Color(0xFFFFFFFF),
    danger: Color(0xFFBA1A1A),
    navInactive: Color(0xFF767680),
    pill: Color(0xFFE9E8E4),
  );

  static const dark = AppColors(
    background: Color(0xFF010736),
    surface: Color(0xFF0D1F4B),
    surfaceVariant: Color(0x99010736),
    primary: Color(0xFFFDF1CC),
    onPrimary: Color(0xFF010736),
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFCBD5E1),
    textMuted: Color(0xFF94A3B8),
    hint: Color(0xFF64748B),
    border: Color(0xFF203A72),
    divider: Color(0xFF203A72),
    link: Color(0xFFFDF1CC),
    tabActive: Color(0xFFFDF1CC),
    onTabActive: Color(0xFF010736),
    textSoft: Color(0xFFB8C7E8),
    accent: Color(0xFFFDF1CC),
    accentContainer: Color(0x26FDF1CC),
    onAccentContainer: Color(0xFFFDF1CC),
    chipBg: Color(0xFF203A72),
    onChip: Color(0xFFFDF1CC),
    secondary: Color(0xFF203A72),
    onSecondary: Color(0xFFFDF1CC),
    danger: Color(0xFFFF8A8A),
    navInactive: Color(0xFF7A8BB8),
    pill: Color(0x99010736),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) =>
      t < 0.5 ? this : (other as AppColors? ?? this);
}

extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}