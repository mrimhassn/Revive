using Microsoft.EntityFrameworkCore;
using ReVive.Common.Errors;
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
            var normalizedCategory = category.Trim();

            query = query.Where(g =>
                g.Category.ToLower() == normalizedCategory.ToLower());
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

    public async Task<IReadOnlyList<GuidanceResponse>> GetForUserAsync(
        Guid userId,
        string? category = null,
        CancellationToken cancellationToken = default)
    {
        var riskLevel = await _context.Assessments
            .AsNoTracking()
            .Where(a => a.UserId == userId)
            .OrderByDescending(a => a.CreatedAt)
            .Select(a => a.RiskLevel)
            .FirstOrDefaultAsync(cancellationToken);

        if (riskLevel is null)
            throw ApiException.NoAssessment();

        return await GetByRiskLevelAsync(
            riskLevel,
            category,
            cancellationToken);
    }
}
