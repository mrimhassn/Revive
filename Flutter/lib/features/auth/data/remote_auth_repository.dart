import 'package:dio/dio.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/auth_session.dart';
import '../domain/repositories/auth_repository.dart';

class RemoteAuthRepository implements AuthRepository {
  final Dio _dio;
  RemoteAuthRepository(this._dio);

  @override
  Future<AuthSession> login(String email, String password) => guard(() async {
    final r = await _dio.post('/api/auth/login', data: {'email': email, 'password': password});
    return AuthSession.fromJson(r.data as Map<String, dynamic>);
  });

  @override
  Future<AuthSession> register(RegisterInput input) => guard(() async {
    final r = await _dio.post('/api/auth/register', data: input.toJson());
    return AuthSession.fromJson(r.data as Map<String, dynamic>);
  });
}