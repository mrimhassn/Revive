import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _kAccess = 'access_token';
  static const _kExpires = 'expires_at';
  final _s = const FlutterSecureStorage();

  Future<String?> get access => _s.read(key: _kAccess);

  Future<DateTime?> get expiresAt async {
    final v = await _s.read(key: _kExpires);
    return v == null ? null : DateTime.tryParse(v);
  }

  Future<void> save({required String access, required DateTime expiresAt}) async {
    await _s.write(key: _kAccess, value: access);
    await _s.write(key: _kExpires, value: expiresAt.toUtc().toIso8601String());
  }

  Future<void> clear() async {
    await _s.delete(key: _kAccess);
    await _s.delete(key: _kExpires);
  }
}