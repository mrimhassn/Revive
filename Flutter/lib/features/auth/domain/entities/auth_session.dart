class AuthUser {
  final String id;
  final String fullName;
  final String email;
  const AuthUser({required this.id, required this.fullName, required this.email});

  factory AuthUser.fromJson(Map<String, dynamic> j) => AuthUser(
    id: j['id'] as String,
    fullName: j['full_name'] as String,
    email: j['email'] as String,
  );
}

class AuthSession {
  final String token;
  final DateTime expiresAt;
  final AuthUser user;
  const AuthSession({required this.token, required this.expiresAt, required this.user});

  factory AuthSession.fromJson(Map<String, dynamic> j) => AuthSession(
    token: j['token'] as String,
    expiresAt: DateTime.parse(j['expires_at'] as String),
    user: AuthUser.fromJson(j['user'] as Map<String, dynamic>),
  );
}

class RegisterInput {
  final String fullName;
  final String email;
  final String password;
  final int age;
  final String gender; // male | female | prefer_not_to_say
  final int academicYear; // 1..4
  final String timeZone;

  const RegisterInput({
    required this.fullName,
    required this.email,
    required this.password,
    required this.age,
    required this.gender,
    required this.academicYear,
    required this.timeZone,
  });

  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'email': email,
    'password': password,
    'age': age,
    'gender': gender,
    'academic_year': academicYear,
    'time_zone': timeZone,
  };
}