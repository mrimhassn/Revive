import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPrefs {
  final SharedPreferences _p;
  AppPrefs(this._p);

  static const _kTheme = 'theme_mode';
  static const _kOnboarding = 'onboarding_seen';

  ThemeMode get themeMode => switch (_p.getString(_kTheme)) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  Future<void> setThemeMode(ThemeMode m) => _p.setString(_kTheme, m.name);

  bool get onboardingSeen => _p.getBool(_kOnboarding) ?? false;
  Future<void> setOnboardingSeen() => _p.setBool(_kOnboarding, true);
}

/// Overridden in main() with the real instance.
final appPrefsProvider =
Provider<AppPrefs>((ref) => throw UnimplementedError('Override appPrefsProvider in main()'));