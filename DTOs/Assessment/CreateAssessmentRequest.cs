
using System.ComponentModel.DataAnnotations;

namespace ReVive.DTOs.Assessment;

public sealed class CreateAssessmentRequest
{
    public double StressLevel { get; init; }

    public double AnxietyScore { get; init; }

    public double DepressionScore { get; init; }

    public double ExamPressure { get; init; }

    public double StudyHoursPerDay { get; init; }

    public double SleepHours { get; init; }

    public double SocialSupport { get; init; }

    public double FinancialStress { get; init; }

    public double FamilyExpectation { get; init; }

    public double PhysicalActivity { get; init; }
}
