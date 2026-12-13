
using System.Net;
using System.Net.Http.Json;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Options;
using ReVive.Common.Constants;
using ReVive.Common.Errors;
using ReVive.Configuration;

namespace ReVive.Services.Ml;

public class MlClient : IMlClient
{
    private const int MaxErrorBodyBytes = 4096;
    private const int MaxLoggedTextLength = 300;
    private const int MaxLoggedFields = 10;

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
                var summary = await TryReadErrorSummaryAsync(
                    response,
                    cancellationToken);

                _logger.LogWarning(
                    "ML service returned HTTP status {StatusCode}. error={Error} detail={Detail} fields={Fields}",
                    (int)response.StatusCode,
                    summary.Error ?? "(none)",
                    summary.Detail ?? "(none)",
                    summary.Fields ?? "(none)");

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

    private static async Task<(string? Error, string? Detail, string? Fields)> TryReadErrorSummaryAsync(
        HttpResponseMessage response,
        CancellationToken cancellationToken)
    {
        string rawBody;
        try
        {
            await using var stream = await response.Content.ReadAsStreamAsync(
                cancellationToken);
            var buffer = new byte[MaxErrorBodyBytes];
            var totalRead = 0;

            while (totalRead < buffer.Length)
            {
                var read = await stream.ReadAsync(
                    buffer.AsMemory(totalRead, buffer.Length - totalRead),
                    cancellationToken);
                if (read == 0)
                    break;
                totalRead += read;
            }

            if (totalRead == 0)
                return (null, null, null);

            rawBody = Encoding.UTF8.GetString(buffer, 0, totalRead);
        }
        catch (OperationCanceledException)
            when (cancellationToken.IsCancellationRequested)
        {
            throw;
        }
        catch (Exception)
        {
            return (null, null, null);
        }

        try
        {
            using var doc = JsonDocument.Parse(rawBody);
            if (doc.RootElement.ValueKind != JsonValueKind.Object)
                return (null, null, null);

            var root = doc.RootElement;
            var error = ReadTruncatedString(root, "error");
            var detail = ReadTruncatedString(root, "detail");
            var fields = ReadFieldsSummary(root);

            return (error, detail, fields);
        }
        catch (JsonException)
        {
            return (null, null, null);
        }
    }

    private static string? ReadTruncatedString(JsonElement root, string propertyName)
    {
        if (!root.TryGetProperty(propertyName, out var prop) ||
            prop.ValueKind != JsonValueKind.String)
        {
            return null;
        }

        return Truncate(prop.GetString(), MaxLoggedTextLength);
    }

    private static string? ReadFieldsSummary(JsonElement root)
    {
        if (!root.TryGetProperty("fields", out var fieldsProp) ||
            fieldsProp.ValueKind != JsonValueKind.Array)
        {
            return null;
        }

        var parts = new List<string>();
        foreach (var item in fieldsProp.EnumerateArray())
        {
            if (parts.Count >= MaxLoggedFields)
                break;

            if (item.ValueKind != JsonValueKind.Object)
                continue;

            var field = ReadTruncatedString(item, "field") ?? "?";
            var message = ReadTruncatedString(item, "message") ?? "?";
            var type = ReadTruncatedString(item, "type");

            parts.Add(type is null
                ? $"{field}: {message}"
                : $"{field}: {message} ({type})");
        }

        return parts.Count == 0
            ? null
            : Truncate(string.Join("; ", parts), MaxLoggedTextLength);
    }

    private static string? Truncate(string? value, int maxLength)
    {
        if (string.IsNullOrEmpty(value))
            return value;

        return value.Length <= maxLength
            ? value
            : value[..maxLength] + "...";
    }
}
