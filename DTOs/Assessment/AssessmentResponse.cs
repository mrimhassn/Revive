
namespace ReVive.DTOs.Assessment;

public sealed class AssessmentResponse
{
    public Guid Id { get; init; }

    public string RiskLevel { get; init; } = string.Empty;

    public string? ModelVersion { get; init; }

    public DateOnly LocalDate { get; init; }

    public DateTime CreatedAt { get; init; }
}
