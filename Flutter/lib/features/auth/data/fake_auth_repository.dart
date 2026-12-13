import '../domain/entities/auth_session.dart';
import '../domain/repositories/auth_repository.dart';

class FakeAuthRepository implements AuthRepository {
  AuthSession _session(String name, String email) => AuthSession(
    token: 'fake-token',
    expiresAt: DateTime.now().toUtc().add(const Duration(hours: 24)),
    user: AuthUser(id: 'fake-id', fullName: name, email: email.toLowerCase()),
  );

  @override
  Future<AuthSession> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 600));
    return _session('Student', email);
  }

  @override
  Future<AuthSession> register(RegisterInput input) async {
    await Future.delayed(const Duration(milliseconds: 600));
    return _session(input.fullName, input.email);
  }
}