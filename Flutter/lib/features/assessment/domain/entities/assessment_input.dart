class AssessmentInput {
  final double studyHoursPerDay;
  final double sleepHours;
  final double stressLevel;
  final double anxietyScore;
  final double examPressure;
  final double socialSupport;
  final double financialStress;
  final double familyExpectation;

  /// No official scale/unit yet (A1, A2): the user types the value, it starts empty.
  final double? depressionScore;
  final double? physicalActivity;

  const AssessmentInput({
    this.studyHoursPerDay = 6,
    this.sleepHours = 7,
    this.stressLevel = 5,
    this.anxietyScore = 5,
    this.examPressure = 5,
    this.socialSupport = 5,
    this.financialStress = 5,
    this.familyExpectation = 5,
    this.depressionScore,
    this.physicalActivity,
  });

  AssessmentInput copyWith({
    double? studyHoursPerDay,
    double? sleepHours,
    double? stressLevel,
    double? anxietyScore,
    double? examPressure,
    double? socialSupport,
    double? financialStress,
    double? familyExpectation,
    double? depressionScore,
    double? physicalActivity,
    bool clearDepression = false,
    bool clearPhysicalActivity = false,
  }) =>
      AssessmentInput(
        studyHoursPerDay: studyHoursPerDay ?? this.studyHoursPerDay,
        sleepHours: sleepHours ?? this.sleepHours,
        stressLevel: stressLevel ?? this.stressLevel,
        anxietyScore: anxietyScore ?? this.anxietyScore,
        examPressure: examPressure ?? this.examPressure,
        socialSupport: socialSupport ?? this.socialSupport,
        financialStress: financialStress ?? this.financialStress,
        familyExpectation: familyExpectation ?? this.familyExpectation,
        depressionScore: clearDepression ? null : (depressionScore ?? this.depressionScore),
        physicalActivity: clearPhysicalActivity ? null : (physicalActivity ?? this.physicalActivity),
      );

  bool get isComplete => depressionScore != null && physicalActivity != null;

  /// Exactly the 10 properties the API accepts (snake_case, no extras).
  Map<String, dynamic> toJson() {
    if (!isComplete) throw StateError('Assessment is incomplete');
    return {
      'stress_level': stressLevel,
      'anxiety_score': anxietyScore,
      'depression_score': depressionScore,
      'exam_pressure': examPressure,
      'study_hours_per_day': studyHoursPerDay,
      'sleep_hours': sleepHours,
      'social_support': socialSupport,
      'financial_stress': financialStress,
      'family_expectation': familyExpectation,
      'physical_activity': physicalActivity,
    };
  }
}