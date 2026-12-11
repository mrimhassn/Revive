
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

        // Get prediction before opening the database transaction.
        var prediction = await _mlClient.PredictAsync(
            new MlPredictRequest
            {
                StressLevel = request.StressLevel,
                AnxietyScore = request.AnxietyScore,
                DepressionScore = request.DepressionScore,
                ExamPressure = request.ExamPressure,
                StudyHoursPerDay = request.StudyHoursPerDay,
                SleepHours = request.SleepHours,
                SocialSupport = request.SocialSupport,
                FinancialStress = request.FinancialStress,
                FamilyExpectation = request.FamilyExpectation,
                PhysicalActivity = request.PhysicalActivity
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
        var latestAssessment = await _context.Assessments
            .Where(a => a.UserId == userId)
            .OrderByDescending(a => a.CreatedAt)
            .FirstOrDefaultAsync(cancellationToken);

        var nowUtc = _clock.UtcNow;

        if (latestAssessment is not null &&
            nowUtc - latestAssessment.CreatedAt < TimeSpan.FromDays(7))
        {
            throw ApiException.AssessmentCooldown();
        }

        var localDate = TimeZoneHelper.GetLocalDate(
            nowUtc,
            user.TimeZoneId);

        var assessment = new Assessment
        {
            Id = Guid.NewGuid(),
            UserId = userId,

            StressLevel = request.StressLevel,
            AnxietyScore = request.AnxietyScore,
            DepressionScore = request.DepressionScore,
            ExamPressure = request.ExamPressure,
            StudyHoursPerDay = request.StudyHoursPerDay,
            SleepHours = request.SleepHours,
            SocialSupport = request.SocialSupport,
            FinancialStress = request.FinancialStress,
            FamilyExpectation = request.FamilyExpectation,
            PhysicalActivity = request.PhysicalActivity,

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

    private void ValidateFeatures(CreateAssessmentRequest request)
    {
        Validate(nameof(request.StressLevel), request.StressLevel, _limits.StressLevel);
        Validate(nameof(request.AnxietyScore), request.AnxietyScore, _limits.AnxietyScore);
        Validate(nameof(request.DepressionScore), request.DepressionScore, _limits.DepressionScore);
        Validate(nameof(request.ExamPressure), request.ExamPressure, _limits.ExamPressure);
        Validate(nameof(request.StudyHoursPerDay), request.StudyHoursPerDay, _limits.StudyHoursPerDay);
        Validate(nameof(request.SleepHours), request.SleepHours, _limits.SleepHours);
        Validate(nameof(request.SocialSupport), request.SocialSupport, _limits.SocialSupport);
        Validate(nameof(request.FinancialStress), request.FinancialStress, _limits.FinancialStress);
        Validate(nameof(request.FamilyExpectation), request.FamilyExpectation, _limits.FamilyExpectation);
        Validate(nameof(request.PhysicalActivity), request.PhysicalActivity, _limits.PhysicalActivity);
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
            throw new ArgumentException(
                $"{featureName} must be between {limit.Min} and {limit.Max}.");
        }
    }
}
