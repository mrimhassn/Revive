import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revive/core/network/dio_client.dart';
import 'package:revive/core/network/token_storage.dart';
import 'package:revive/features/auth/data/fake_auth_repository.dart';
import 'package:revive/features/auth/presentation/providers/auth_provider.dart';

class FakeTokenStorage extends TokenStorage {
  String? token;
  DateTime? exp;

  @override
  Future<String?> get access async => token;
  @override
  Future<DateTime?> get expiresAt async => exp;
  @override
  Future<void> save({required String access, required DateTime expiresAt}) async {
    token = access;
    exp = expiresAt;
  }

  @override
  Future<void> clear() async {
    token = null;
    exp = null;
  }
}

ProviderContainer make(FakeTokenStorage s) {
  final c = ProviderContainer(overrides: [
    tokenStorageProvider.overrideWithValue(s),
    authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
  ]);
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('restore keeps a valid session', () async {
    final s = FakeTokenStorage()
      ..token = 't'
      ..exp = DateTime.now().toUtc().add(const Duration(hours: 3));
    final c = make(s);
    await c.read(authProvider.notifier).restore();
    expect(c.read(authProvider), AuthStatus.loggedIn);
  });

  test('restore drops an expired session and leaves a notice', () async {
    final s = FakeTokenStorage()
      ..token = 't'
      ..exp = DateTime.now().toUtc().subtract(const Duration(minutes: 1));
    final c = make(s);
    await c.read(authProvider.notifier).restore();
    expect(c.read(authProvider), AuthStatus.loggedOut);
    expect(s.token, isNull);
    expect(c.read(authNoticeProvider), sessionExpiredMessage);
  });

  test('login stores the token, logout clears it', () async {
    final s = FakeTokenStorage();
    final c = make(s);
    await c.read(authProvider.notifier).login('A@B.com', 'Passw0rd1');
    expect(c.read(authProvider), AuthStatus.loggedIn);
    expect(s.token, isNotNull);

    await c.read(authProvider.notifier).logout();
    expect(c.read(authProvider), AuthStatus.loggedOut);
    expect(s.token, isNull);
    expect(c.read(authNoticeProvider), isNull); // manual logout shows no notice
  });

  test('sessionExpired logs out and shows the notice', () async {
    final s = FakeTokenStorage();
    final c = make(s);
    await c.read(authProvider.notifier).login('a@b.com', 'Passw0rd1');
    await c.read(authProvider.notifier).sessionExpired();
    expect(c.read(authProvider), AuthStatus.loggedOut);
    expect(c.read(authNoticeProvider), sessionExpiredMessage);
  });

  test('checkExpiry signs out when the token is past its expiry', () async {
    final s = FakeTokenStorage();
    final c = make(s);
    await c.read(authProvider.notifier).login('a@b.com', 'Passw0rd1');
    s.exp = DateTime.now().toUtc().subtract(const Duration(seconds: 1));
    await c.read(authProvider.notifier).checkExpiry();
    expect(c.read(authProvider), AuthStatus.loggedOut);
  });
}
