using System.Data;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using ReVive.Common.Constants;
using ReVive.Common.Time;
using ReVive.Data;
using ReVive.DTOs.Alerts;
using ReVive.Entities;

namespace ReVive.Services;

public sealed class AlertService : IAlertService
{
    private static readonly TimeSpan ReAssessmentThreshold =
        TimeSpan.FromHours(168);

    private static readonly TimeSpan RepeatInterval =
        TimeSpan.FromHours(24);

    private readonly ReViveDbContext _context;
    private readonly IClock _clock;
    private readonly ILogger<AlertService> _logger;

    public AlertService(
        ReViveDbContext context,
        IClock clock,
        ILogger<AlertService> logger)
    {
        _context = context;
        _clock = clock;
        _logger = logger;
    }

    public async Task EvaluateAsync(
        Guid userId,
        CancellationToken cancellationToken = default)
    {
        await using var transaction =
            await _context.Database.BeginTransactionAsync(
                IsolationLevel.ReadCommitted,
                cancellationToken);

        // Serialize alert evaluation per user so concurrent GET /alerts
        // and GET /dashboard requests cannot create duplicate alerts.
        var user = await _context.Users
            .FromSqlInterpolated(
                $"SELECT * FROM [Users] WITH (UPDLOCK, HOLDLOCK) WHERE [Id] = {userId}")
            .AsNoTracking()
            .FirstOrDefaultAsync(cancellationToken);

        if (user is null)
        {
            await transaction.RollbackAsync(cancellationToken);
            return;
        }

        var now = _clock.UtcNow;
        var localDate = TimeZoneHelper.GetLocalDate(now, user.TimeZoneId);

        var latestAssessment = await _context.Assessments
            .AsNoTracking()
            .Where(a => a.UserId == userId)
            .OrderByDescending(a => a.CreatedAt)
            .Select(a => new { a.CreatedAt })
            .FirstOrDefaultAsync(cancellationToken);

        var hasTodayLog = await _context.DailyLogs
            .AsNoTracking()
            .AnyAsync(
                d => d.UserId == userId && d.LocalDate == localDate,
                cancellationToken);

        var unresolved = await _context.Alerts
            .Where(a => a.UserId == userId && a.ResolvedAt == null)
            .OrderByDescending(a => a.CreatedAt)
            .ToListAsync(cancellationToken);

        var reAssessmentActive =
            latestAssessment is not null &&
            now - latestAssessment.CreatedAt >= ReAssessmentThreshold;

        var dailyLogActive = !hasTodayLog;

        // Resolve alerts whose triggering condition is no longer active.
        foreach (var alert in unresolved.ToList())
        {
            if (alert.Type == AlertTypes.ReAssessment && !reAssessmentActive)
            {
                alert.ResolvedAt = now;
                unresolved.Remove(alert);
            }
            else if (alert.Type == AlertTypes.DailyLog)
            {
                // daily_log alerts are scoped to the local day they were
                // raised for. A previous day's alert is stale even if the
                // student still has not checked in, so a fresh one is raised
                // for the current local day instead of reusing the old row.
                var alertLocalDate = TimeZoneHelper.GetLocalDate(
                    alert.CreatedAt,
                    user.TimeZoneId);

                if (!dailyLogActive || alertLocalDate < localDate)
                {
                    alert.ResolvedAt = now;
                    unresolved.Remove(alert);
                }
            }
        }

        Alert? EnsureAlert(string type)
        {
            var existing = unresolved.FirstOrDefault(a => a.Type == type);

            if (existing is null)
            {
                var alert = new Alert
                {
                    Id = Guid.NewGuid(),
                    UserId = userId,
                    Type = type,
                    Message = MessageFor(type),
                    IsRead = false,
                    ReadAt = null,
                    ResolvedAt = null,
                    CreatedAt = now
                };

                _context.Alerts.Add(alert);
                unresolved.Add(alert);

                return alert;
            }

            if (!existing.IsRead)
                return existing;

            // A read alert becomes a repeat reminder after 24 hours while
            // its condition is still active. The row is reused so we never
            // create duplicate unresolved alerts for the same type.
            if (existing.ReadAt is { } readAt &&
                readAt <= now - RepeatInterval)
            {
                existing.IsRead = false;
                existing.ReadAt = null;

                return existing;
            }

            return null;
        }

        // Re-assessment takes precedence while its condition is active.
        // If it is read and its repeat interval has not elapsed, the
        // daily-log alert may become the single active alert.
        var active = reAssessmentActive
            ? EnsureAlert(AlertTypes.ReAssessment)
            : null;

        if (active is null && dailyLogActive)
            active = EnsureAlert(AlertTypes.DailyLog);

        // Keep at most one unread alert so unread_alert_count stays 0 or 1.
        // Any other unread alert is superseded until the active one is read.
        if (active is not null)
        {
            foreach (var other in unresolved)
            {
                if (other.Id != active.Id && !other.IsRead)
                    other.ResolvedAt = now;
            }
        }

        await _context.SaveChangesAsync(cancellationToken);
        await transaction.CommitAsync(cancellationToken);
    }

    public async Task<IReadOnlyList<AlertResponse>> GetAlertsAsync(
        Guid userId,
        CancellationToken cancellationToken = default)
    {
        try
        {
            await EvaluateAsync(userId, cancellationToken);
        }
        catch (OperationCanceledException)
            when (cancellationToken.IsCancellationRequested)
        {
            throw;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(
                ex,
                "Alert evaluation failed while reading alerts for user {UserId}.",
                userId);
        }

        var alerts = await _context.Alerts
            .AsNoTracking()
            .Where(a => a.UserId == userId)
            .OrderByDescending(a => a.CreatedAt)
            .ToListAsync(cancellationToken);

        return alerts.Select(Map).ToList();
    }

    public async Task<AlertResponse?> MarkReadAsync(
        Guid userId,
        Guid alertId,
        CancellationToken cancellationToken = default)
    {
        var alert = await _context.Alerts
            .FirstOrDefaultAsync(
                a => a.Id == alertId && a.UserId == userId,
                cancellationToken);

        if (alert is null)
            return null;

        if (!alert.IsRead)
        {
            alert.IsRead = true;
            alert.ReadAt = _clock.UtcNow;

            await _context.SaveChangesAsync(cancellationToken);
        }

        return Map(alert);
    }

    private static string MessageFor(string type) => type switch
    {
        AlertTypes.ReAssessment =>
            "Your re-assessment is due. Please complete a new assessment when you can.",
        AlertTypes.DailyLog =>
            "You haven't logged today's check-in yet.",
        _ => "You have a new alert."
    };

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
