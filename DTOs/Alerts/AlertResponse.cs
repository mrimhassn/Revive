namespace ReVive.DTOs.Alerts;

public sealed class AlertResponse
{
    public Guid Id { get; init; }

    public string Type { get; init; } = string.Empty;

    public string Message { get; init; } = string.Empty;

    public bool IsRead { get; init; }

    public DateTime? ReadAt { get; init; }

    public DateTime? ResolvedAt { get; init; }

    public DateTime CreatedAt { get; init; }
}
