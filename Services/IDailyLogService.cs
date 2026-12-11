using ReVive.DTOs.DailyLogs;

namespace ReVive.Services;

public sealed record DailyLogUpsertResult(
    DailyLogResponse Log,
    bool Created);

public interface IDailyLogService
{
    Task<DailyLogUpsertResult> UpsertTodayAsync(
        Guid userId,
        UpsertDailyLogRequest request,
        CancellationToken cancellationToken = default);

    Task<IReadOnlyList<DailyLogResponse>> GetAllAsync(
        Guid userId,
        CancellationToken cancellationToken = default);

    Task<DailyLogResponse?> GetTodayAsync(
        Guid userId,
        CancellationToken cancellationToken = default);

    Task<DailyLogResponse?> GetByIdAsync(
        Guid userId,
        Guid logId,
        CancellationToken cancellationToken = default);
}
