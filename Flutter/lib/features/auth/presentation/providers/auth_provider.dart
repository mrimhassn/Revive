import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/fake_auth_repository.dart';
import '../../data/remote_auth_repository.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) =>
AppConfig.useFake ? FakeAuthRepository() : RemoteAuthRepository(ref.watch(dioProvider)));

enum AuthStatus { loggedOut, loggedIn }

/// One-off message shown on the auth screen (e.g. session expired).
class AuthNoticeNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? v) => state = v;
}

final authNoticeProvider = NotifierProvider<AuthNoticeNotifier, String?>(AuthNoticeNotifier.new);

const sessionExpiredMessage = 'Your session expired. Please sign in again.';

class AuthNotifier extends Notifier<AuthStatus> {
  Timer? _timer;

  @override
  AuthStatus build() {
    ref.onDispose(() => _timer?.cancel());
    return AuthStatus.loggedOut;
  }

  /// Called once at startup: keep the session only if the 24h JWT is still valid.
  Future<void> restore() async {
    final tokens = ref.read(tokenStorageProvider);
    final token = await tokens.access;
    final exp = await tokens.expiresAt;
    if (token != null && exp != null && exp.isAfter(DateTime.now().toUtc())) {
      state = AuthStatus.loggedIn;
      _schedule(exp);
    } else {
      if (token != null) ref.read(authNoticeProvider.notifier).set(sessionExpiredMessage);
      await tokens.clear();
    }
  }

  Future<void> login(String email, String password) async =>
      _open(await ref.read(authRepositoryProvider).login(email.trim().toLowerCase(), password));

  Future<void> register(RegisterInput input) async =>
      _open(await ref.read(authRepositoryProvider).register(input));

  Future<void> _open(AuthSession s) async {
    await ref.read(tokenStorageProvider).save(access: s.token, expiresAt: s.expiresAt);
    ref.read(authNoticeProvider.notifier).set(null);
    state = AuthStatus.loggedIn;
    _schedule(s.expiresAt);
  }

  /// Manual logout.
  Future<void> logout() async {
    _timer?.cancel();
    await ref.read(tokenStorageProvider).clear();
    state = AuthStatus.loggedOut;
  }

  /// Token expired or the server answered 401 outside /auth.
  Future<void> sessionExpired() async {
    if (state != AuthStatus.loggedIn) return;
    await logout();
    ref.read(authNoticeProvider.notifier).set(sessionExpiredMessage);
  }

  /// Called when the app returns from the background.
  Future<void> checkExpiry() async {
    if (state != AuthStatus.loggedIn) return;
    final exp = await ref.read(tokenStorageProvider).expiresAt;
    if (exp == null || !exp.isAfter(DateTime.now().toUtc())) await sessionExpired();
  }

  void _schedule(DateTime exp) {
    _timer?.cancel();
    final d = exp.difference(DateTime.now().toUtc());
    _timer = Timer(d.isNegative ? Duration.zero : d, sessionExpired);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthStatus>(AuthNotifier.new);