
using System.ComponentModel.DataAnnotations;
using ReVive.Validation;

namespace ReVive.DTOs.Profile;

public sealed class UpdateProfileRequest
{
    [Required]
    [StringLength(
        ProfileRules.FullNameMaxLength,
        MinimumLength = ProfileRules.FullNameMinLength)]
    public string FullName { get; init; } = string.Empty;

    [Range(ProfileRules.MinAge, ProfileRules.MaxAge)]
    public byte Age { get; init; }

    [Required]
    [StringLength(20)]
    [RegularExpression(
        "^(male|female|prefer_not_to_say)$",
        ErrorMessage = "Gender must be male, female, or prefer_not_to_say.")]
    public string Gender { get; init; } = string.Empty;

    [Range(
        ProfileRules.MinAcademicYear,
        ProfileRules.MaxAcademicYear)]
    public byte AcademicYear { get; init; }

    [Required]
    [StringLength(ProfileRules.TimeZoneIdMaxLength)]
    public string TimeZoneId { get; init; } = "UTC";
}
