import 'package:dio/dio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/dio_client.dart';
import '../domain/entities/user_profile.dart';
import '../domain/repositories/profile_repository.dart';

class RemoteProfileRepository implements ProfileRepository {
  final Dio _dio;

  RemoteProfileRepository(this._dio);

  UserProfile _parse(dynamic data) {
    try {
      return UserProfile.fromJson(data as Map<String, dynamic>);
    } on FormatException {
      throw const ApiException('Unexpected response from the server.');
    } on TypeError {
      throw const ApiException('Unexpected response from the server.');
    }
  }

  @override
  Future<UserProfile> fetch() =>
      guard(() async => _parse((await _dio.get('/api/Profile/me')).data));

  @override
  Future<UserProfile> update(ProfileUpdate u) =>
      guard(() async =>
          _parse((await _dio.put('/api/Profile/me', data: u.toJson())).data));
}
