const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String todayLabel(DateTime d) => '${_days[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';

String greeting(DateTime d) =>
    d.hour < 12 ? 'Good morning' : (d.hour < 18 ? 'Good afternoon' : 'Good evening');

String relativeTime(DateTime utc) {
  final diff = DateTime.now().toUtc().difference(utc.toUtc());
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';
  final d = diff.inDays;
  return d == 1 ? 'yesterday' : '$d days ago';
}
String monthYear(DateTime d) => '${_months[d.month - 1]} ${d.year}';

/// "2026-12-09" → "Dec 9, 2026"
String prettyDate(String ymd) {
  final p = ymd.split('-');
  if (p.length != 3) return ymd;
  final m = int.tryParse(p[1]);
  final d = int.tryParse(p[2]);
  if (m == null || d == null || m < 1 || m > 12) return ymd;
  return '${_months[m - 1]} $d, ${p[0]}';
}
/// "2026-12-12" or an ISO timestamp → local DateTime (date-only values are local dates).
DateTime? parseApiDate(dynamic v) {
  if (v == null) return null;
  final s = v.toString();
  if (s.isEmpty) return null;
  if (s.length == 10) {
    final p = s.split('-');
    if (p.length == 3) {
      final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
      if (y != null && m != null && d != null) return DateTime(y, m, d);
    }
    return null;
  }
  return DateTime.tryParse(s)?.toLocal();
}

bool isToday(DateTime? d) {
  if (d == null) return false;
  final n = DateTime.now();
  return d.year == n.year && d.month == n.month && d.day == n.day;
}

String dayAgoLabel(DateTime d) {
  final n = DateTime.now();
  final days = DateTime(n.year, n.month, n.day).difference(DateTime(d.year, d.month, d.day)).inDays;
  if (days <= 0) return 'today';
  if (days == 1) return 'yesterday';
  return '$days days ago';
}