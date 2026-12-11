
using System.Collections.Generic;

namespace ReVive.Common.Errors;

public class ApiException : Exception
{
    public int StatusCode { get; }
    public string Code { get; }
    public string Title { get; }
    public IDictionary<string, string[]>? Errors { get; }

    public ApiException(
        int statusCode,
        string code,
        string title,
        string? detail = null,
        IDictionary<string, string[]>? errors = null)
        : base(detail ?? title)
    {
        StatusCode = statusCode;
        Code = code;
        Title = title;
        Errors = errors;
    }

    public static ApiException Validation(string field, string message) =>
        ValidationFailed(
            new Dictionary<string, string[]> { [field] = [message] });

    public static ApiException ValidationFailed(
        IDictionary<string, string[]> errors) =>
        new(
            400,
            "validation_error",
            "Validation failed",
            "One or more fields are invalid.",
            errors);

    public static ApiException InvalidCredentials() =>
        new(
            401,
            "invalid_credentials",
            "Invalid credentials",
            "Invalid email or password.");

    public static ApiException Unauthorized() =>
        new(
            401,
            "unauthorized",
            "Unauthorized",
            "Authentication is required or the token is invalid or expired.");

    public static ApiException NotFound() =>
        new(
            404,
            "not_found",
            "Not found",
            "The requested resource was not found.");

    public static ApiException NoAssessment() =>
        new(
            404,
            "no_assessment",
            "No assessment",
            "The student has not completed an assessment yet.");

    public static ApiException EmailExists() =>
        new(
            409,
            "email_exists",
            "Email already registered",
            "This email is already registered.");

    public static ApiException AssessmentCooldown() =>
        new(
            409,
            "assessment_cooldown",
            "Assessment cooldown active",
            "You can submit a new assessment once every 7 days.");

    public static ApiException MlInvalidResponse() =>
        new(
            502,
            "ml_invalid_response",
            "Invalid ML response",
            "The prediction service returned an unusable response.");

    public static ApiException MlUnavailable() =>
        new(
            503,
            "ml_unavailable",
            "Prediction service unavailable",
            "The prediction service is currently unavailable.");

    public static ApiException LogNotFound() =>
        new(
            404,
            "log_not_found",
            "Daily log not found",
            "The requested daily log was not found.");

    public static ApiException AlertNotFound() =>
        new(
            404,
            "alert_not_found",
            "Alert not found",
            "The requested alert was not found.");
}
