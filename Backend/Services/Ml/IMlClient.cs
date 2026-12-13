
namespace ReVive.Services.Ml;

public interface IMlClient
{
    Task<MlPredictResponse> PredictAsync(
        MlPredictRequest request,
        CancellationToken cancellationToken = default);
}

public class MlPredictRequest
{
    public double StressLevel { get; set; }
    public double AnxietyScore { get; set; }
    public double DepressionScore { get; set; }
    public double ExamPressure { get; set; }
    public double StudyHoursPerDay { get; set; }
    public double SleepHours { get; set; }
    public double SocialSupport { get; set; }
    public double FinancialStress { get; set; }
    public double FamilyExpectation { get; set; }
    public double PhysicalActivity { get; set; }
}

public class MlPredictResponse
{
    public string RiskLevel { get; set; } = string.Empty;
    public string? ModelVersion { get; set; }
}
