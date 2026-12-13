enum AlertType {
  dailyLog,
  reAssessment;

  static AlertType fromApi(String s) => switch (s) {
    'daily_log' => AlertType.dailyLog,
    're_assessment' => AlertType.reAssessment,
    _ => throw FormatException('Unknown alert type: $s'),
  };
}

class AlertItem {
  final String id;
  final AlertType type;
  final String message;
  final bool isRead;
  final DateTime? readAt;
  final DateTime createdAt;

  const AlertItem({
    required this.id,
    required this.type,
    required this.message,
    required this.isRead,
    required this.readAt,
    required this.createdAt,
  });

  factory AlertItem.fromJson(Map<String, dynamic> j) => AlertItem(
    id: j['id'] as String,
    type: AlertType.fromApi(j['type'] as String),
    message: j['message'] as String,
    isRead: j['is_read'] as bool,
    readAt: j['read_at'] == null ? null : DateTime.parse(j['read_at'] as String),
    createdAt: DateTime.parse(j['created_at'] as String),
  );

  AlertItem asRead() => AlertItem(
    id: id,
    type: type,
    message: message,
    isRead: true,
    readAt: readAt ?? DateTime.now().toUtc(),
    createdAt: createdAt,
  );
}

class AlertsOverview {
  final List<AlertItem> items; // unresolved, newest first (server order)
  const AlertsOverview(this.items);

  int get unreadCount => items.where((a) => !a.isRead).length;

  /// The API returns a plain array (and keeps resolved alerts with `resolved_at` set).
  /// Only unresolved alerts (`resolved_at == null`) are shown.
  factory AlertsOverview.fromJson(dynamic j) {
    final list = j is List ? j : ((j as Map<String, dynamic>)['items'] as List);
    return AlertsOverview(
      list
          .where((e) => (e as Map<String, dynamic>)['resolved_at'] == null)
          .map((e) => AlertItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  AlertsOverview withRead(Set<String> ids) =>
      AlertsOverview([for (final a in items) ids.contains(a.id) ? a.asRead() : a]);
}