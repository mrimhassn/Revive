
using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace ReVive.DTOs.Assessment;

[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]
public sealed class CreateAssessmentRequest
{
    [Required(ErrorMessage = "Required.")]
    public double? StressLevel { get; init; }

    [Required(ErrorMessage = "Required.")]
    public double? AnxietyScore { get; init; }

    [Required(ErrorMessage = "Required.")]
    public double? DepressionScore { get; init; }

    [Required(ErrorMessage = "Required.")]
    public double? ExamPressure { get; init; }

    [Required(ErrorMessage = "Required.")]
    public double? StudyHoursPerDay { get; init; }

    [Required(ErrorMessage = "Required.")]
    public double? SleepHours { get; init; }

    [Required(ErrorMessage = "Required.")]
    public double? SocialSupport { get; init; }

    [Required(ErrorMessage = "Required.")]
    public double? FinancialStress { get; init; }

    [Required(ErrorMessage = "Required.")]
    public double? FamilyExpectation { get; init; }

    [Required(ErrorMessage = "Required.")]
    public double? PhysicalActivity { get; init; }
}
