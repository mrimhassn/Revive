
using System.Collections.Generic;
using Microsoft.AspNetCore.Mvc;

namespace ReVive.Common.Errors;

public static class ApiProblem
{
    public static ProblemDetails Create(
        int status,
        string code,
        string title,
        string? detail = null,
        IDictionary<string, string[]>? errors = null)
    {
        var problem = new ProblemDetails
        {
            Type = "about:blank",
            Status = status,
            Title = title,
            Detail = detail
        };

        problem.Extensions["code"] = code;

        if (errors is not null)
            problem.Extensions["errors"] = errors;

        return problem;
    }
}
