
using Microsoft.EntityFrameworkCore;
using ReVive.Common.Time;
using ReVive.Data;
using ReVive.DTOs.Profile;

namespace ReVive.Services;

public sealed class ProfileService : IProfileService
{
    private readonly ReViveDbContext _context;

    public ProfileService(ReViveDbContext context)
    {
        _context = context;
    }

    public async Task<ProfileResponse?> GetProfileAsync(
        Guid userId,
        CancellationToken cancellationToken = default)
    {
        var user = await _context.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(
                u => u.Id == userId,
                cancellationToken);

        return user is null ? null : MapToResponse(user);
    }

    public async Task<ProfileResponse?> UpdateProfileAsync(
        Guid userId,
        UpdateProfileRequest request,
        CancellationToken cancellationToken = default)
    {
        var user = await _context.Users
            .FirstOrDefaultAsync(
                u => u.Id == userId,
                cancellationToken);

        if (user is null)
            return null;

        user.FullName = request.FullName.Trim();
        user.Age = request.Age;
        user.Gender = request.Gender.Trim();
        user.AcademicYear = request.AcademicYear;

        user.TimeZoneId = TimeZoneHelper.NormalizeId(
            request.TimeZoneId);

        user.UpdatedAt = DateTime.UtcNow;

        await _context.SaveChangesAsync(cancellationToken);

        return MapToResponse(user);
    }

    private static ProfileResponse MapToResponse(
        Entities.User user)
    {
        return new ProfileResponse
        {
            Id = user.Id,
            FullName = user.FullName,
            Email = user.Email,
            Age = user.Age,
            Gender = user.Gender,
            AcademicYear = user.AcademicYear,
            TimeZoneId = user.TimeZoneId,
            CreatedAt = user.CreatedAt,
            UpdatedAt = user.UpdatedAt
        };
    }
}
