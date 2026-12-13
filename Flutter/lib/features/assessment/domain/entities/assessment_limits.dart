/// Mirrors the server limits (appsettings FeatureLimits).
class AssessmentLimits {
  static const score10Max = 10.0;         // stress, anxiety, exam, support, financial, family
  static const hoursMax = 24.0;           // study + sleep
  static const technicalGuardMax = 10.0;  // depression_score, physical_activity (backend: 0–10)
}