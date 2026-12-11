using ReVive.DTOs.Alerts;

namespace ReVive.Services;

public interface IAlertService
{
    Task EvaluateAsync(
        Guid userId,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<AlertResponse>> GetAlertsAsync(
        Guid userId,
        CancellationToken cancellationToken = default);

    Task<AlertResponse?> MarkReadAsync(
        Guid userId,
        Guid alertId,
        CancellationToken cancellationToken = default);
}
