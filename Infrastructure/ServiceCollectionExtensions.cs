
using System;
using System.Text;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Authentication.JwtBearer;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Options;
using Microsoft.IdentityModel.Tokens;
using ReVive.Common.Errors;
using ReVive.Common.Time;
using ReVive.Configuration;
using ReVive.Data;
using ReVive.Entities;
using ReVive.Services;
using ReVive.Services.Ml;

namespace ReVive.Infrastructure;


public static class ServiceCollectionExtensions
{
    public static IServiceCollection AddReViveErrorHandling(
        this IServiceCollection services)
    {
        services.AddProblemDetails(options =>
            options.CustomizeProblemDetails = context =>
            {
                context.ProblemDetails.Extensions.Remove("traceId");

                if (!context.ProblemDetails.Extensions.ContainsKey("code"))
                {
                    var code = context.ProblemDetails.Status switch
                    {
                        StatusCodes.Status404NotFound => "not_found",
                        StatusCodes.Status405MethodNotAllowed => "method_not_allowed",
                        _ => null
                    };

                    if (code is not null)
                        context.ProblemDetails.Extensions["code"] = code;
                }
            });

        services.AddExceptionHandler<ApiExceptionHandler>();

        return services;
    }

    public static IServiceCollection AddReViveAuthentication(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        services.AddOptions<JwtSettings>()
            .Bind(configuration.GetSection(JwtSettings.SectionName))
            .ValidateDataAnnotations()
            .ValidateOnStart();

        services.AddAuthentication(
                JwtBearerDefaults.AuthenticationScheme)
            .AddJwtBearer();

        services.AddOptions<JwtBearerOptions>(
                JwtBearerDefaults.AuthenticationScheme)
            .Configure<IOptions<JwtSettings>>((options, jwtOptions) =>
            {
                var jwt = jwtOptions.Value;

                options.MapInboundClaims = false;

                options.TokenValidationParameters =
                    new TokenValidationParameters
                    {
                        ValidateIssuer = true,
                        ValidIssuer = jwt.Issuer,
                        ValidateAudience = true,
                        ValidAudience = jwt.Audience,
                        ValidateLifetime = true,
                        ValidateIssuerSigningKey = true,
                        IssuerSigningKey = new SymmetricSecurityKey(
                            Encoding.UTF8.GetBytes(jwt.SigningKey)),
                        ValidAlgorithms = [SecurityAlgorithms.HmacSha256],
                        ClockSkew = TimeSpan.FromSeconds(30)
                    };

                options.Events = new JwtBearerEvents
                {
                    OnChallenge = async context =>
                    {
                        context.HandleResponse();

                        context.Response.StatusCode =
                            StatusCodes.Status401Unauthorized;

                        context.Response.Headers.WWWAuthenticate = "Bearer";

                        var problemDetails = context.HttpContext
                            .RequestServices
                            .GetRequiredService<IProblemDetailsService>();

                        await problemDetails.TryWriteAsync(
                            new ProblemDetailsContext
                            {
                                HttpContext = context.HttpContext,
                                ProblemDetails = ApiProblem.Create(
                                    401,
                                    "unauthorized",
                                    "Unauthorized",
                                    "Authentication is required or the token is invalid or expired.")
                            });
                    }
                };
            });

        services.AddAuthorizationBuilder()
            .SetFallbackPolicy(
                new AuthorizationPolicyBuilder()
                    .RequireAuthenticatedUser()
                    .Build());

        return services;
    }

    public static IServiceCollection AddReViveServices(
        this IServiceCollection services)
    {
        services.AddSingleton<IClock, UtcClock>();

        services.AddSingleton<IPasswordHasher<User>,
            PasswordHasher<User>>();

        services.AddSingleton<ITokenService, TokenService>();

        services.AddScoped<IAuthService, AuthService>();

        // Batch 2 services
        services.AddScoped<IProfileService, ProfileService>();
        services.AddScoped<IGuidanceService, GuidanceService>();
        services.AddScoped<IAssessmentService, AssessmentService>();

        // Batch 3 services
        services.AddScoped<IAlertService, AlertService>();
        services.AddScoped<IDailyLogService, DailyLogService>();
        services.AddScoped<IDashboardService, DashboardService>();

        return services;
    }

    public static IServiceCollection AddReViveMl(
        this IServiceCollection services,
        IConfiguration configuration)
    {
        services.AddOptions<MlSettings>()
            .Bind(configuration.GetSection("Ml"))
            .ValidateDataAnnotations()
            .ValidateOnStart();

        services.AddOptions<FeatureLimitsSettings>()
            .Bind(configuration.GetSection("FeatureLimits"))
            .ValidateOnStart();

        services.AddHttpClient<IMlClient, MlClient>();

        return services;
    }
}
