enum RiskLevel {
  low,
  medium,
  high;

  static RiskLevel fromApi(String s) => switch (s) {
    'Low' => RiskLevel.low,
    'Medium' => RiskLevel.medium,
    'High' => RiskLevel.high,
    _ => throw FormatException('Unknown risk level: $s'),
  };

  String get label => switch (this) {
    RiskLevel.low => 'Low',
    RiskLevel.medium => 'Medium',
    RiskLevel.high => 'High',
  };
  static RiskLevel? tryParse(String? s) => switch (s?.toLowerCase()) {
    'low' => RiskLevel.low,
    'medium' => RiskLevel.medium,
    'high' => RiskLevel.high,
    _ => null,
  };
}