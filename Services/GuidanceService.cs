
using Microsoft.EntityFrameworkCore;
using ReVive.Common.Constants;
using ReVive.Data;
using ReVive.DTOs.Guidance;

namespace ReVive.Services;

public sealed class GuidanceService : IGuidanceService
{
    private readonly ReViveDbContext _context;

    public GuidanceService(ReViveDbContext context)
    {
        _context = context;
    }

    public async Task<IReadOnlyList<GuidanceResponse>> GetByRiskLevelAsync(
        string riskLevel,
        string? category = null,
        CancellationToken cancellationToken = default)
    {
        var query = _context.Guidance
            .AsNoTracking()
            .Where(g => g.RiskLevel == riskLevel);

        if (!string.IsNullOrWhiteSpace(category))
        {
            query = query.Where(g => g.Category == category);
        }

        return await query
            .OrderBy(g => g.DisplayOrder)
            .ThenBy(g => g.Id)
            .Select(g => new GuidanceResponse
            {
                Id = g.Id,
                RiskLevel = g.RiskLevel,
                Category = g.Category,
                Title = g.Title,
                Content = g.Content,
                DisplayOrder = g.DisplayOrder
            })
            .ToListAsync(cancellationToken);
    }
}
