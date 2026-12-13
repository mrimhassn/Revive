class CheckInEntry {
  final int mood; // 1..5
  final double sleepHours; // 0..24
  final double studyHours; // 0..24
  final double stressLevel; // 0..10
  final int tasksCount; // >= 0
  final String notes; // max 500

  const CheckInEntry({
    this.mood = 3,
    this.sleepHours = 7,
    this.studyHours = 4,
    this.stressLevel = 5,
    this.tasksCount = 3,
    this.notes = '',
  });

  CheckInEntry copyWith({
    int? mood,
    double? sleepHours,
    double? studyHours,
    double? stressLevel,
    int? tasksCount,
    String? notes,
  }) =>
      CheckInEntry(
        mood: mood ?? this.mood,
        sleepHours: sleepHours ?? this.sleepHours,
        studyHours: studyHours ?? this.studyHours,
        stressLevel: stressLevel ?? this.stressLevel,
        tasksCount: tasksCount ?? this.tasksCount,
        notes: notes ?? this.notes,
      );

  /// Exactly the properties the API accepts. No date is ever sent.
  Map<String, dynamic> toJson() => {
    'mood': mood,
    'sleep_hours': sleepHours,
    'study_hours': studyHours,
    'stress_level': stressLevel,
    'tasks_count': tasksCount,
    if (notes.trim().isNotEmpty) 'notes': notes.trim(),
  };
}

class DailyLog {
  final String id;
  final String localDate; // yyyy-MM-dd
  final CheckInEntry entry;
  final DateTime createdAt;
  final DateTime submittedAt;

  const DailyLog({
    required this.id,
    required this.localDate,
    required this.entry,
    required this.createdAt,
    required this.submittedAt,
  });

  factory DailyLog.fromJson(Map<String, dynamic> j) => DailyLog(
    id: j['id'] as String,
    localDate: j['local_date'] as String,
    entry: CheckInEntry(
      mood: j['mood'] as int,
      sleepHours: (j['sleep_hours'] as num).toDouble(),
      studyHours: (j['study_hours'] as num).toDouble(),
      stressLevel: (j['stress_level'] as num).toDouble(),
      tasksCount: j['tasks_count'] as int,
      notes: (j['notes'] as String?) ?? '',
    ),
    createdAt: DateTime.parse(j['created_at'] as String),
    submittedAt: DateTime.parse(j['submitted_at'] as String),
  );
}

class SaveLogResult {
  final DailyLog log;
  final bool created; // 201 = created, 200 = updated
  const SaveLogResult(this.log, this.created);
}