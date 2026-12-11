
using System;
using System.Threading;
using System.Threading.Tasks;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using ReVive.Common.Errors;
using ReVive.Common.Extensions;
using ReVive.Common.Time;
using ReVive.Data;
using ReVive.DTOs.Auth;
using ReVive.Entities;
using ReVive.Validation;

namespace ReVive.Services;

public sealed class AuthService(
    ReViveDbContext db,
    IPasswordHasher<User> passwordHasher,
    ITokenService tokenService,
    IClock clock) : IAuthService
{
    private static readonly User DummyUser = new();

    private static readonly string DummyHash =
        new PasswordHasher<User>().HashPassword(
            DummyUser, "ReVive-dummy-Password-1");

    public async Task<AuthResponse> RegisterAsync(
        RegisterRequest request,
        CancellationToken cancellationToken)
    {
        var email = NormalizeEmail(request.Email);
        var fullName = request.FullName.Trim();

        if (fullName.Length < ProfileRules.FullNameMinLength)
            throw ApiException.Validation(
                "full_name",
                "Must be between 2 and 100 characters.");

        if (await db.Users.AnyAsync(
            u => u.Email == email, cancellationToken))
            throw ApiException.EmailExists();

        var now = clock.UtcNow;

        var user = new User
        {
            Id = Guid.NewGuid(),
            FullName = fullName,
            Email = email,
            Age = (byte)request.Age!.Value,
            Gender = request.Gender,
            AcademicYear = (byte)request.AcademicYear!.Value,
            TimeZoneId = TimeZoneHelper.NormalizeId(request.TimeZone),
            CreatedAt = now,
            UpdatedAt = now
        };

        user.PasswordHash =
            passwordHasher.HashPassword(user, request.Password);

        db.Users.Add(user);

        try
        {
            await db.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException ex)
            when (ex.IsUniqueConstraintViolation())
        {
            throw ApiException.EmailExists();
        }

        return BuildResponse(user);
    }

    public async Task<AuthResponse> LoginAsync(
        LoginRequest request,
        CancellationToken cancellationToken)
    {
        var email = NormalizeEmail(request.Email);

        var user = await db.Users.FirstOrDefaultAsync(
            u => u.Email == email, cancellationToken);

        if (user is null)
        {
            passwordHasher.VerifyHashedPassword(
                DummyUser, DummyHash, request.Password);

            throw ApiException.InvalidCredentials();
        }

        var result = passwordHasher.VerifyHashedPassword(
            user, user.PasswordHash, request.Password);

        if (result == PasswordVerificationResult.Failed)
            throw ApiException.InvalidCredentials();

        if (result == PasswordVerificationResult.SuccessRehashNeeded)
        {
            user.PasswordHash =
                passwordHasher.HashPassword(user, request.Password);

            user.UpdatedAt = clock.UtcNow;

            await db.SaveChangesAsync(cancellationToken);
        }

        return BuildResponse(user);
    }

    private AuthResponse BuildResponse(User user)
    {
        var token = tokenService.CreateToken(user);

        return new AuthResponse(
            token.Token,
            token.ExpiresAtUtc,
            new AuthUserResponse(user.Id, user.FullName, user.Email));
    }

    private static string NormalizeEmail(string email)
        => email.Trim().ToLowerInvariant();
}
