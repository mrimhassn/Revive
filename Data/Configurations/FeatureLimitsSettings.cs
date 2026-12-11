
namespace ReVive.Configuration;

public class FeatureLimitsSettings
{
    public FeatureLimit StressLevel { get; set; } = new();
    public FeatureLimit AnxietyScore { get; set; } = new();
    public FeatureLimit DepressionScore { get; set; } = new();
    public FeatureLimit ExamPressure { get; set; } = new();
    public FeatureLimit StudyHoursPerDay { get; set; } = new();
    public FeatureLimit SleepHours { get; set; } = new();
    public FeatureLimit SocialSupport { get; set; } = new();
    public FeatureLimit FinancialStress { get; set; } = new();
    public FeatureLimit FamilyExpectation { get; set; } = new();
    public FeatureLimit PhysicalActivity { get; set; } = new();
}

public class FeatureLimit
{
    public double Min { get; set; }
    public double Max { get; set; }
}
