import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../config/app_config.dart';
import 'api_exception.dart';
import 'token_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) => TokenStorage());

final dioProvider = Provider<Dio>((ref) {
  final tokens = ref.watch(tokenStorageProvider);

  final dio = Dio(BaseOptions(
    baseUrl: AppConfig.baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 20), // the ML call can take a bit longer
    headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
  ));

  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      final t = await tokens.access;
      if (t != null) options.headers['Authorization'] = 'Bearer $t';
      handler.next(options);
    },
    onError: (e, handler) {
      // JWT lasts 24h with no refresh: any 401 outside /auth means sign in again.
      final isAuthCall = e.requestOptions.path.startsWith('/api/auth/');
      if (e.response?.statusCode == 401 && !isAuthCall) {
        ref.read(authProvider.notifier).sessionExpired();
      }
      handler.next(e.copyWith(error: ApiException.from(e)));
    },
  ));

  if (kDebugMode) {
    // Method, URL and status only. Bodies are not logged because they contain passwords and tokens.
    dio.interceptors.add(LogInterceptor(requestHeader: false, requestBody: false, responseBody: false));
  }
  return dio;
});

/// Use in repositories: wraps a call and throws ApiException only.
Future<T> guard<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    throw e.error is ApiException ? e.error as ApiException : ApiException.from(e);
  }
}