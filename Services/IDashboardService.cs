using ReVive.DTOs.Dashboard;

namespace ReVive.Services;

public interface IDashboardService
{
    Task<DashboardResponse> GetAsync(
        Guid userId,
        CancellationToken cancellationToken = default);
}
