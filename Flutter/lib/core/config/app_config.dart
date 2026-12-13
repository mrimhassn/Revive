class AppConfig {
  /// true = Fake repositories (UI-only), false = real backend
  static const useFake = false;

  /// Android emulator → host machine = 10.0.2.2 (backend runs on port 5105)
  static const baseUrl = 'http://10.0.2.2:5105';
}