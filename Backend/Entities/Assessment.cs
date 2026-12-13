using System;

namespace ReVive.Entities;

public class Assessment
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }

    // The 10 model features
    public double StressLevel { get; set; }
    public double AnxietyScore { get; set; }
    public double DepressionScore { get; set; }
    public double ExamPressure { get; set; }
    public double StudyHoursPerDay { get; set; }
    public double SleepHours { get; set; }
    public double SocialSupport { get; set; }
    public double FinancialStress { get; set; }
    public double FamilyExpectation { get; set; }
    public double PhysicalActivity { get; set; }

    // Prediction
    public string RiskLevel { get; set; } = string.Empty;
    public string? ModelVersion { get; set; }

    public DateOnly LocalDate { get; set; }
    public DateTime CreatedAt { get; set; }

    public User User { get; set; } = null!;
}