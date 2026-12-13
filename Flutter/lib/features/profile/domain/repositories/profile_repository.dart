import '../entities/user_profile.dart';

abstract class ProfileRepository {
  Future<UserProfile> fetch();
  Future<UserProfile> update(ProfileUpdate u);
}