
using System.Net;
using System.Net.Http.Json;
using System.Text.Json;
using Microsoft.Extensions.Options;
using ReVive.Common.Constants;
using ReVive.Common.Errors;
using ReVive.Configuration;

namespace ReVive.Services.Ml;

public class MlClient : IMlClient
{
    private readonly HttpClient _httpClient;
    private readonly ILogger<MlClient> _logger;

    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.SnakeCaseLower
    };

    public MlClient(
        HttpClient httpClient,
        IOptions<MlSettings> settings,
        ILogger<MlClient> logger)
    {
        _httpClient = httpClient;
        _logger = logger;

        _httpClient.BaseAddress =
            new Uri(settings.Value.BaseUrl.TrimEnd('/') + "/");

        _httpClient.Timeout =
            TimeSpan.FromSeconds(settings.Value.TimeoutSeconds);
    }

    public async Task<MlPredictResponse> PredictAsync(
        MlPredictRequest request,
        CancellationToken cancellationToken = default)
    {
        HttpResponseMessage response;

        try
        {
            response = await _httpClient.PostAsJsonAsync(
                "predict",
                request,
                JsonOptions,
                cancellationToken);
        }
        catch (OperationCanceledException)
            when (!cancellationToken.IsCancellationRequested)
        {
            throw new ApiException(
                503,
                "ml_service_timeout",
                "ML Service Unavailable",
                "The ML service did not respond in time.");
        }
        catch (HttpRequestException)
        {
            throw new ApiException(
                503,
                "ml_service_unavailable",
                "ML Service Unavailable",
                "The ML service is currently unavailable.");
        }

        using (response)
        {
            if (!response.IsSuccessStatusCode)
            {
                _logger.LogWarning(
                    "ML service returned HTTP status {StatusCode}.",
                    (int)response.StatusCode);

                if (response.StatusCode == HttpStatusCode.ServiceUnavailable)
                {
                    throw new ApiException(
                        503,
                        "ml_service_unavailable",
                        "ML Service Unavailable",
                        "The ML service is currently unavailable.");
                }

                throw new ApiException(
                    502,
                    "ml_service_error",
                    "ML Service Error",
                    "The ML service could not process the prediction.");
            }

            MlPredictResponse? result;

            try
            {
                result = await response.Content.ReadFromJsonAsync<MlPredictResponse>(
                    JsonOptions,
                    cancellationToken);
            }
            catch (JsonException)
            {
                throw new ApiException(
                    502,
                    "invalid_ml_response",
                    "Invalid ML Response",
                    "The ML service returned an invalid response.");
            }
            catch (NotSupportedException)
            {
                throw new ApiException(
                    502,
                    "invalid_ml_response",
                    "Invalid ML Response",
                    "The ML service returned an invalid response.");
            }

            if (result is null ||
                !IsValidRiskLevel(result.RiskLevel) ||
                string.IsNullOrWhiteSpace(result.ModelVersion) ||
                result.ModelVersion.Length > 50)
            {
                throw new ApiException(
                    502,
                    "invalid_ml_response",
                    "Invalid ML Response",
                    "The ML service returned an unexpected response.");
            }

            return result;
        }
    }

    private static bool IsValidRiskLevel(string? riskLevel)
    {
        return riskLevel is RiskLevels.Low
            or RiskLevels.Medium
            or RiskLevels.High;
    }
}
