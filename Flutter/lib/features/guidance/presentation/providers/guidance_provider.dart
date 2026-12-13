import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/fake_guidance_repository.dart';
import '../../data/remote_guidance_repository.dart';
import '../../domain/entities/guidance_bundle.dart';
import '../../domain/repositories/guidance_repository.dart';

final guidanceRepositoryProvider = Provider<GuidanceRepository>((ref) =>
AppConfig.useFake ? FakeGuidanceRepository() : RemoteGuidanceRepository(ref.watch(dioProvider)));

final guidanceProvider = FutureProvider<GuidanceBundle?>((ref) {
  ref.watch(authProvider); // reset when the account changes
  return ref.watch(guidanceRepositoryProvider).fetch();
});