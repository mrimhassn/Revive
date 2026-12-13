final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Each function returns an error message, or null when valid (limits from the API reference).
String? validateEmail(String v) {
  final t = v.trim();
  if (t.isEmpty) return 'Enter your email';
  if (t.length > 256 || !_emailRe.hasMatch(t)) return 'Enter a valid email';
  return null;
}

String? validateFullName(String v) {
  final n = v.trim();
  return (n.length < 2 || n.length > 100) ? 'Name must be 2–100 characters' : null;
}

String? validateAge(String v) {
  final a = int.tryParse(v.trim());
  return (a == null || a < 18 || a > 60) ? 'Age must be between 18 and 60' : null;
}

String? validatePassword(String p) {
  final ok = p.length >= 8 &&
      p.length <= 64 &&
      RegExp(r'[A-Za-z]').hasMatch(p) &&
      RegExp(r'\d').hasMatch(p);
  return ok ? null : '8–64 characters with a letter and a digit';
}