import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/fake_profile_repository.dart';
import '../../data/remote_profile_repository.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) =>
AppConfig.useFake ? FakeProfileRepository() : RemoteProfileRepository(ref.watch(dioProvider)));

class ProfileNotifier extends AsyncNotifier<UserProfile> {
  @override
  Future<UserProfile> build() {
    ref.watch(authProvider); // reset when the account changes
    return ref.read(profileRepositoryProvider).fetch();
  }

  /// Throws ApiException on failure (the caller shows it).
  Future<void> save(ProfileUpdate u) async {
    final p = await ref.read(profileRepositoryProvider).update(u);
    state = AsyncData(p);
  }
}

final profileProvider = AsyncNotifierProvider<ProfileNotifier, UserProfile>(ProfileNotifier.new);