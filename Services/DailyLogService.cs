using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using ReVive.Common.Errors;
using ReVive.Common.Extensions;
using ReVive.Common.Time;
using ReVive.Data;
using ReVive.DTOs.DailyLogs;
using ReVive.Entities;

namespace ReVive.Services;

public sealed class DailyLogService : IDailyLogService
{
    private readonly ReViveDbContext _context;
    private readonly IAlertService _alertService;
    private readonly IClock _clock;
    private readonly ILogger<DailyLogService> _logger;

    public DailyLogService(
        ReViveDbContext context,
        IAlertService alertService,
        IClock clock,
        ILogger<DailyLogService> logger)
    {
        _context = context;
        _alertService = alertService;
        _clock = clock;
        _logger = logger;
    }

    public async Task<DailyLogUpsertResult> UpsertTodayAsync(
        Guid userId,
        UpsertDailyLogRequest request,
        CancellationToken cancellationToken = default)
    {
        var user = await _context.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(u => u.Id == userId, cancellationToken)
            ?? throw ApiException.Unauthorized();

        var now = _clock.UtcNow;
        var localDate = TimeZoneHelper.GetLocalDate(now, user.TimeZoneId);

        var existing = await _context.DailyLogs
            .FirstOrDefaultAsync(
                d => d.UserId == userId && d.LocalDate == localDate,
                cancellationToken);

        DailyLog log;
        bool created;

        if (existing is not null)
        {
            Apply(existing, request, now);
            await _context.SaveChangesAsync(cancellationToken);

            log = existing;
            created = false;
        }
        else
        {
            log = new DailyLog
            {
                Id = Guid.NewGuid(),
                UserId = userId,
                LocalDate = localDate,
                CreatedAt = now,
                SubmittedAt = now
            };

            Apply(log, request, now);
            _context.DailyLogs.Add(log);
            created = true;

            try
            {
                await _context.SaveChangesAsync(cancellationToken);
            }
            catch (DbUpdateException ex)
                when (ex.IsUniqueConstraintViolation())
            {
                // Another request created today's log concurrently; update that row instead.
                _context.Entry(log).State = EntityState.Detached;

                existing = await _context.DailyLogs
                    .FirstOrDefaultAsync(
                        d => d.UserId == userId && d.LocalDate == localDate,
                        cancellationToken);

                if (existing is null)
                    throw;

                Apply(existing, request, now);
                await _context.SaveChangesAsync(cancellationToken);

                log = existing;
                created = false;
            }
        }

        await TryEvaluateAlertsAsync(userId, cancellationToken);

        return new DailyLogUpsertResult(Map(log), created);
    }

    public async Task<IReadOnlyList<DailyLogResponse>> GetAllAsync(
        Guid userId,
        CancellationToken cancellationToken = default)
    {
        return await _context.DailyLogs
            .AsNoTracking()
            .Where(d => d.UserId == userId)
            .OrderByDescending(d => d.LocalDate)
            .ThenByDescending(d => d.SubmittedAt)
            .Select(d => new DailyLogResponse
            {
                Id = d.Id,
                LocalDate = d.LocalDate,
                Mood = d.Mood,
                SleepHours = d.SleepHours,
                StudyHours = d.StudyHours,
                StressLevel = d.StressLevel,
                TasksCount = d.TasksCount,
                Notes = d.Notes,
                CreatedAt = d.CreatedAt,
                SubmittedAt = d.SubmittedAt
            })
            .ToListAsync(cancellationToken);
    }

    public async Task<DailyLogResponse?> GetTodayAsync(
        Guid userId,
        CancellationToken cancellationToken = default)
    {
        var user = await _context.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(u => u.Id == userId, cancellationToken)
            ?? throw ApiException.Unauthorized();

        var localDate = TimeZoneHelper.GetLocalDate(
            _clock.UtcNow,
            user.TimeZoneId);

        return await _context.DailyLogs
            .AsNoTracking()
            .Where(d => d.UserId == userId && d.LocalDate == localDate)
            .Select(d => new DailyLogResponse
            {
                Id = d.Id,
                LocalDate = d.LocalDate,
                Mood = d.Mood,
                SleepHours = d.SleepHours,
                StudyHours = d.StudyHours,
                StressLevel = d.StressLevel,
                TasksCount = d.TasksCount,
                Notes = d.Notes,
                CreatedAt = d.CreatedAt,
                SubmittedAt = d.SubmittedAt
            })
            .FirstOrDefaultAsync(cancellationToken);
    }

    public async Task<DailyLogResponse?> GetByIdAsync(
        Guid userId,
        Guid logId,
        CancellationToken cancellationToken = default)
    {
        return await _context.DailyLogs
            .AsNoTracking()
            .Where(d => d.Id == logId && d.UserId == userId)
            .Select(d => new DailyLogResponse
            {
                Id = d.Id,
                LocalDate = d.LocalDate,
                Mood = d.Mood,
                SleepHours = d.SleepHours,
                StudyHours = d.StudyHours,
                StressLevel = d.StressLevel,
                TasksCount = d.TasksCount,
                Notes = d.Notes,
                CreatedAt = d.CreatedAt,
                SubmittedAt = d.SubmittedAt
            })
            .FirstOrDefaultAsync(cancellationToken);
    }

    private static void Apply(
        DailyLog log,
        UpsertDailyLogRequest request,
        DateTime now)
    {
        log.Mood = request.Mood!.Value;
        log.SleepHours = request.SleepHours!.Value;
        log.StudyHours = request.StudyHours!.Value;
        log.StressLevel = request.StressLevel!.Value;
        log.TasksCount = request.TasksCount!.Value;
        log.Notes = request.Notes;
        log.SubmittedAt = now;
    }

    private async Task TryEvaluateAlertsAsync(
        Guid userId,
        CancellationToken cancellationToken)
    {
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
            _logger.LogWarning(
                ex,
                "Alert evaluation failed after saving a daily log for user {UserId}.",
                userId);
        }
    }

    private static DailyLogResponse Map(DailyLog log)
    {
        return new DailyLogResponse
        {
            Id = log.Id,
            LocalDate = log.LocalDate,
            Mood = log.Mood,
            SleepHours = log.SleepHours,
            StudyHours = log.StudyHours,
            StressLevel = log.StressLevel,
            TasksCount = log.TasksCount,
            Notes = log.Notes,
            CreatedAt = log.CreatedAt,
            SubmittedAt = log.SubmittedAt
        };
    }
}
