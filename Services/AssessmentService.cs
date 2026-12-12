
using System.Data;
using Microsoft.EntityFrameworkCore;
using ReVive.Common.Constants;
using ReVive.Common.Errors;
using ReVive.Common.Time;
using ReVive.Configuration;
using ReVive.Data;
using ReVive.DTOs.Assessment;
using ReVive.Entities;
using ReVive.Services.Ml;

namespace ReVive.Services;

public sealed class AssessmentService : IAssessmentService
{
    private static readonly TimeSpan CooldownPeriod = TimeSpan.FromDays(7);

    private readonly ReViveDbContext _context;
    private readonly IMlClient _mlClient;
    private readonly FeatureLimitsSettings _limits;
    private readonly IClock _clock;

    public AssessmentService(
        ReViveDbContext context,
        IMlClient mlClient,
        Microsoft.Extensions.Options.IOptions<FeatureLimitsSettings> limits,
        IClock clock)
    {
        _context = context;
        _mlClient = mlClient;
        _limits = limits.Value;
        _clock = clock;
    }

    public async Task<AssessmentResponse> CreateAsync(
        Guid userId,
        CreateAssessmentRequest request,
        CancellationToken cancellationToken = default)
    {
        var userExists = await _context.Users
            .AnyAsync(u => u.Id == userId, cancellationToken);

        if (!userExists)
            throw new KeyNotFoundException("User was not found.");

        ValidateFeatures(request);

        // Read-only cooldown pre-check before calling the ML service.
        await EnsureNotInCooldownAsync(userId, _clock.UtcNow, cancellationToken);

        // Get prediction before opening the database transaction.
        var prediction = await _mlClient.PredictAsync(
            new MlPredictRequest
            {
                StressLevel = request.StressLevel!.Value,
                AnxietyScore = request.AnxietyScore!.Value,
                DepressionScore = request.DepressionScore!.Value,
                ExamPressure = request.ExamPressure!.Value,
                StudyHoursPerDay = request.StudyHoursPerDay!.Value,
                SleepHours = request.SleepHours!.Value,
                SocialSupport = request.SocialSupport!.Value,
                FinancialStress = request.FinancialStress!.Value,
                FamilyExpectation = request.FamilyExpectation!.Value,
                PhysicalActivity = request.PhysicalActivity!.Value
            },
            cancellationToken);

        if (prediction.RiskLevel is not
            (RiskLevels.Low or RiskLevels.Medium or RiskLevels.High))
        {
            throw ApiException.MlInvalidResponse();
        }

        // Start a transaction to serialize assessment submissions per user.
        await using var transaction =
            await _context.Database.BeginTransactionAsync(
                IsolationLevel.ReadCommitted,
                cancellationToken);

        // Lock this user's database row until the transaction completes.
        var user = await _context.Users
            .FromSqlInterpolated(
                $"SELECT * FROM [Users] WITH (UPDLOCK, HOLDLOCK) WHERE [Id] = {userId}")
            .AsNoTracking()
            .FirstOrDefaultAsync(cancellationToken);

        if (user is null)
            throw new KeyNotFoundException("User was not found.");

        // Recheck the cooldown after acquiring the user lock.
        var nowUtc = _clock.UtcNow;
        await EnsureNotInCooldownAsync(userId, nowUtc, cancellationToken);

        var localDate = TimeZoneHelper.GetLocalDate(
            nowUtc,
            user.TimeZoneId);

        var assessment = new Assessment
        {
            Id = Guid.NewGuid(),
            UserId = userId,

            StressLevel = request.StressLevel!.Value,
            AnxietyScore = request.AnxietyScore!.Value,
            DepressionScore = request.DepressionScore!.Value,
            ExamPressure = request.ExamPressure!.Value,
            StudyHoursPerDay = request.StudyHoursPerDay!.Value,
            SleepHours = request.SleepHours!.Value,
            SocialSupport = request.SocialSupport!.Value,
            FinancialStress = request.FinancialStress!.Value,
            FamilyExpectation = request.FamilyExpectation!.Value,
            PhysicalActivity = request.PhysicalActivity!.Value,

            RiskLevel = prediction.RiskLevel,
            ModelVersion = prediction.ModelVersion,

            LocalDate = localDate,
            CreatedAt = nowUtc
        };

        _context.Assessments.Add(assessment);

        await _context.SaveChangesAsync(cancellationToken);

        await transaction.CommitAsync(cancellationToken);

        return new AssessmentResponse
        {
            Id = assessment.Id,
            RiskLevel = assessment.RiskLevel,
            ModelVersion = assessment.ModelVersion,
            LocalDate = assessment.LocalDate,
            CreatedAt = assessment.CreatedAt
        };
    }

    private async Task EnsureNotInCooldownAsync(
        Guid userId,
        DateTime nowUtc,
        CancellationToken cancellationToken)
    {
        var latestCreatedAt = await _context.Assessments
            .AsNoTracking()
            .Where(a => a.UserId == userId)
            .OrderByDescending(a => a.CreatedAt)
            .Select(a => (DateTime?)a.CreatedAt)
            .FirstOrDefaultAsync(cancellationToken);

        if (latestCreatedAt is not null &&
            nowUtc - latestCreatedAt.Value < CooldownPeriod)
        {
            throw ApiException.AssessmentCooldown();
        }
    }

    private void ValidateFeatures(CreateAssessmentRequest request)
    {
        Validate("stress_level", request.StressLevel!.Value, _limits.StressLevel);
        Validate("anxiety_score", request.AnxietyScore!.Value, _limits.AnxietyScore);
        Validate("depression_score", request.DepressionScore!.Value, _limits.DepressionScore);
        Validate("exam_pressure", request.ExamPressure!.Value, _limits.ExamPressure);
        Validate("study_hours_per_day", request.StudyHoursPerDay!.Value, _limits.StudyHoursPerDay);
        Validate("sleep_hours", request.SleepHours!.Value, _limits.SleepHours);
        Validate("social_support", request.SocialSupport!.Value, _limits.SocialSupport);
        Validate("financial_stress", request.FinancialStress!.Value, _limits.FinancialStress);
        Validate("family_expectation", request.FamilyExpectation!.Value, _limits.FamilyExpectation);
        Validate("physical_activity", request.PhysicalActivity!.Value, _limits.PhysicalActivity);
    }

    private static void Validate(
        string featureName,
        double value,
        FeatureLimit limit)
    {
        if (!double.IsFinite(value) ||
            value < limit.Min ||
            value > limit.Max)
        {
            throw ApiException.Validation(
                featureName,
                $"Must be between {limit.Min} and {limit.Max}.");
        }
    }
}
