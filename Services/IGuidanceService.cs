
using ReVive.DTOs.Guidance;

namespace ReVive.Services;

public interface IGuidanceService
{
    Task<IReadOnlyList<GuidanceResponse>> GetByRiskLevelAsync(
        string riskLevel,
        string? category = null,
        CancellationToken cancellationToken = default);
}
