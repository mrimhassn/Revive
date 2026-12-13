import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:revive/app.dart';
import 'package:revive/core/network/dio_client.dart';
import 'package:revive/core/network/token_storage.dart';
import 'package:revive/core/storage/app_prefs.dart';
import 'package:revive/features/auth/data/fake_auth_repository.dart';
import 'package:revive/features/auth/presentation/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryTokenStorage extends TokenStorage {
  @override
  Future<String?> get access async => null;
  @override
  Future<DateTime?> get expiresAt async => null;
  @override
  Future<void> save({required String access, required DateTime expiresAt}) async {}
  @override
  Future<void> clear() async {}
}

void main() {
  testWidgets('ReViveApp builds inside ProviderScope', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appPrefsProvider.overrideWithValue(AppPrefs(prefs)),
          tokenStorageProvider.overrideWithValue(_MemoryTokenStorage()),
          authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        ],
        child: const ReViveApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 3));

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
