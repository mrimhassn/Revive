
using Microsoft.AspNetCore.Diagnostics;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Logging;

namespace ReVive.Common.Errors;

public sealed class ApiExceptionHandler(
    IProblemDetailsService problemDetailsService,
    ILogger<ApiExceptionHandler> logger) : IExceptionHandler
{
    public async ValueTask<bool> TryHandleAsync(
        HttpContext httpContext,
        Exception exception,
        CancellationToken cancellationToken)
    {
        // Do not generate an error response when the client cancels the request.
        if (exception is OperationCanceledException
            && httpContext.RequestAborted.IsCancellationRequested)
        {
            return false;
        }

        ProblemDetails problem;

        if (exception is ApiException apiException)
        {
            if (apiException.StatusCode >= 500)
            {
                logger.LogWarning(
                    apiException,
                    "API error {Code}",
                    apiException.Code);
            }

            problem = ApiProblem.Create(
                apiException.StatusCode,
                apiException.Code,
                apiException.Title,
                apiException.Message,
                apiException.Errors);
        }
        else
        {
            logger.LogError(exception, "Unhandled exception");

            problem = ApiProblem.Create(
                500,
                "server_error",
                "Server error",
                "An unexpected error occurred.");
        }

        httpContext.Response.StatusCode = problem.Status!.Value;

        return await problemDetailsService.TryWriteAsync(
            new ProblemDetailsContext
            {
                HttpContext = httpContext,
                ProblemDetails = problem,
                Exception = exception
            });
    }
}
