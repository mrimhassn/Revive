
using System.Text.Json.Serialization;

namespace ReVive.DTOs.Assessment;

public sealed class CreateAssessmentRequest
{
    [JsonRequired]
    public double StressLevel { get; init; }

    [JsonRequired]
    public double AnxietyScore { get; init; }

    [JsonRequired]
    public double DepressionScore { get; init; }

    [JsonRequired]
    public double ExamPressure { get; init; }

    [JsonRequired]
    public double StudyHoursPerDay { get; init; }

    [JsonRequired]
    public double SleepHours { get; init; }

    [JsonRequired]
    public double SocialSupport { get; init; }

    [JsonRequired]
    public double FinancialStress { get; init; }

    [JsonRequired]
    public double FamilyExpectation { get; init; }

    [JsonRequired]
    public double PhysicalActivity { get; init; }
}
