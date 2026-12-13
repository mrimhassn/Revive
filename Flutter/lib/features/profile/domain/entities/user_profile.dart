class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final int age;
  final String gender; // male | female | prefer_not_to_say
  final int academicYear;
  final String timeZone;
  final DateTime createdAt;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.age,
    required this.gender,
    required this.academicYear,
    required this.timeZone,
    required this.createdAt,
  });

  String get initial => fullName.trim().isEmpty ? '?' : fullName.trim()[0].toUpperCase();

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
    id: j['id'] as String,
    fullName: j['full_name'] as String,
    email: j['email'] as String,
    age: j['age'] as int,
    gender: j['gender'] as String,
    academicYear: j['academic_year'] as int,
    timeZone: (j['time_zone_id'] ?? j['time_zone']) as String,
    createdAt: DateTime.parse(j['created_at'] as String),
  );
}

/// PUT /api/profile: all fields required. Email and password cannot change.
class ProfileUpdate {
  final String fullName;
  final int age;
  final String gender;
  final int academicYear;
  final String timeZone;
  const ProfileUpdate({
    required this.fullName,
    required this.age,
    required this.gender,
    required this.academicYear,
    required this.timeZone,
  });

  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'age': age,
    'gender': gender,
    'academic_year': academicYear,
    'time_zone_id': timeZone,
  };
}