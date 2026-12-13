import '../domain/entities/user_profile.dart';
import '../domain/repositories/profile_repository.dart';

class FakeProfileRepository implements ProfileRepository {
  UserProfile _p = UserProfile(
    id: 'fake-id',
    fullName: 'Sara Ahmed',
    email: 'sara@example.com',
    age: 21,
    gender: 'female',
    academicYear: 3,
    timeZone: 'Africa/Cairo',
    createdAt: DateTime.now().toUtc().subtract(const Duration(days: 40)),
  );

  @override
  Future<UserProfile> fetch() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _p;
  }

  @override
  Future<UserProfile> update(ProfileUpdate u) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _p = UserProfile(
      id: _p.id,
      fullName: u.fullName,
      email: _p.email,
      age: u.age,
      gender: u.gender,
      academicYear: u.academicYear,
      timeZone: u.timeZone,
      createdAt: _p.createdAt,
    );
  }
}