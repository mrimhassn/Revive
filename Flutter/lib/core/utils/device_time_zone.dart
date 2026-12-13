import 'package:flutter_timezone/flutter_timezone.dart';

/// Device IANA time zone id (e.g. Africa/Cairo). Falls back to UTC.
Future<String> deviceTimeZone() async {
  try {
    final Object tz = await FlutterTimezone.getLocalTimezone();
    return tz is String ? tz : (tz as dynamic).identifier as String;
  } catch (_) {
    return 'UTC';
  }
}