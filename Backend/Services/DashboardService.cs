using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using ReVive.Data;
using ReVive.DTOs.Alerts;
using ReVive.DTOs.Dashboard;
using ReVive.Entities;

namespace ReVive.Services;

public sealed class DashboardService : IDashboardService
{
    private readonly ReViveDbContext _context;
    private readonly IAlertService _alertService;
    private readonly ILogger<DashboardService> _logger;

    public DashboardService(
        ReViveDbContext context,
        IAlertService alertService,
        ILogger<DashboardService> logger)
    {
        _context = context;
        _alertService = alertService;
        _logger = logger;
    }

    public async Task<DashboardResponse> GetAsync(
        Guid userId,
        CancellationToken cancellationToken = default)
    {
        var alertEvaluationSucceeded = true;

        try
        {
            await _alertService.EvaluateAsync(userId, cancellationToken);
        }
        catch (OperationCanceledException)
            when (cancellationToken.IsCancellationRequested)
        {
            throw;
        }
        catch (Exception ex)
        {
            alertEvaluationSucceeded = false;

            _logger.LogWarning(
                ex,
                "Alert evaluation failed while building the dashboard for user {UserId}.",
                userId);
        }

        var latestAssessment = await _context.Assessments
            .AsNoTracking()
            .Where(a => a.UserId == userId)
            .OrderByDescending(a => a.CreatedAt)
            .Select(a => new { a.RiskLevel, a.CreatedAt })
            .FirstOrDefaultAsync(cancellationToken);

        var lastCheckin = await _context.DailyLogs
            .AsNoTracking()
            .Where(d => d.UserId == userId)
            .OrderByDescending(d => d.LocalDate)
            .Select(d => new { d.LocalDate })
            .FirstOrDefaultAsync(cancellationToken);

        var lastCheckinDate = lastCheckin?.LocalDate;

        var unreadAlerts = await _context.Alerts
            .AsNoTracking()
            .Where(a =>
                a.UserId == userId &&
                a.ResolvedAt == null &&
                !a.IsRead)
            .OrderByDescending(a => a.CreatedAt)
            .ToListAsync(cancellationToken);

        return new DashboardResponse
        {
            LatestLevel = latestAssessment?.RiskLevel,
            LastAssessmentDate = latestAssessment?.CreatedAt,
            LastCheckinDate = lastCheckinDate,
            UnreadAlertCount = !alertEvaluationSucceeded ? 0 : unreadAlerts.Count,
            ActiveAlert = !alertEvaluationSucceeded || unreadAlerts.Count == 0
                ? null
                : Map(unreadAlerts[0])
        };
    }

    private static AlertResponse Map(Alert alert)
    {
        return new AlertResponse
        {
            Id = alert.Id,
            Type = alert.Type,
            Message = alert.Message,
            IsRead = alert.IsRead,
            ReadAt = alert.ReadAt,
            ResolvedAt = alert.ResolvedAt,
            CreatedAt = alert.CreatedAt
        };
    }
}
