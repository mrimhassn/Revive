
namespace ReVive.DTOs.Profile;

public sealed class ProfileResponse
{
    public Guid Id { get; init; }

    public string FullName { get; init; } = string.Empty;

    public string Email { get; init; } = string.Empty;

    public byte Age { get; init; }

    public string Gender { get; init; } = string.Empty;

    public byte AcademicYear { get; init; }

    public string TimeZoneId { get; init; } = string.Empty;

    public DateTime CreatedAt { get; init; }

    public DateTime UpdatedAt { get; init; }
}
