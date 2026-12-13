using ReVive.DTOs.Alerts;

namespace ReVive.DTOs.Dashboard;

public sealed class DashboardResponse
{
    public string? LatestLevel { get; init; }

    public DateTime? LastAssessmentDate { get; init; }

    public DateOnly? LastCheckinDate { get; init; }

    public int UnreadAlertCount { get; init; }

    public AlertResponse? ActiveAlert { get; init; }
}
