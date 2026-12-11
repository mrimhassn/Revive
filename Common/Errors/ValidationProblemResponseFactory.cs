
using System.Collections.Generic;
using System.Linq;
using System.Text.Json;
using Microsoft.AspNetCore.Mvc;

namespace ReVive.Common.Errors;

public static class ValidationProblemResponseFactory
{
    private const string GenericMessage =
        "The value is invalid, has the wrong type, or is not an allowed property.";

    public static IActionResult Create(ActionContext context)
    {
        var errors = new Dictionary<string, List<string>>();

        foreach (var entry in context.ModelState)
        {
            if (entry.Value is null || entry.Value.Errors.Count == 0)
                continue;

            var field = ToFieldName(entry.Key);

            if (!errors.TryGetValue(field, out var messages))
                errors[field] = messages = [];

            foreach (var error in entry.Value.Errors)
            {
                var message = string.IsNullOrWhiteSpace(error.ErrorMessage)
                    ? GenericMessage
                    : error.ErrorMessage;

                if (!messages.Contains(message))
                    messages.Add(message);
            }
        }

        var problem = ApiProblem.Create(
            400,
            "validation_error",
            "Validation failed",
            "One or more fields are invalid.",
            errors.ToDictionary(e => e.Key, e => e.Value.ToArray()));

        return new ObjectResult(problem)
        {
            StatusCode = 400,
            ContentTypes = { "application/problem+json" }
        };
    }

    private static string ToFieldName(string key)
    {
        var trimmed = key.StartsWith("$.") ? key[2..] : key;

        if (trimmed is "" or "$")
            return "request";

        return string.Join('.',
            trimmed.Split('.')
                .Select(segment =>
                    JsonNamingPolicy.SnakeCaseLower.ConvertName(segment)));
    }
}
