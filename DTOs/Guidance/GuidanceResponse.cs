
namespace ReVive.DTOs.Guidance;

public sealed class GuidanceResponse
{
    public int Id { get; init; }

    public string RiskLevel { get; init; } = string.Empty;

    public string Category { get; init; } = string.Empty;

    public string Title { get; init; } = string.Empty;

    public string Content { get; init; } = string.Empty;

    public int DisplayOrder { get; init; }
}
