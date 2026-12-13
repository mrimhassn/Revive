
using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
using ReVive.Validation;

namespace ReVive.DTOs.Profile;

[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]
public sealed class UpdateProfileRequest
{
    [Required(ErrorMessage = "Required.")]
    [StringLength(
        ProfileRules.FullNameMaxLength,
        MinimumLength = ProfileRules.FullNameMinLength,
        ErrorMessage = "Must be between 2 and 100 characters.")]
    public string FullName { get; init; } = string.Empty;

    [Range(
        ProfileRules.MinAge,
        ProfileRules.MaxAge,
        ErrorMessage = "Must be between 18 and 60.")]
    public byte Age { get; init; }

    [Required(ErrorMessage = "Required.")]
    [StringLength(20, ErrorMessage = "Must be at most 20 characters.")]
    [RegularExpression(
        "^(male|female|prefer_not_to_say)$",
        ErrorMessage = "Gender must be male, female, or prefer_not_to_say.")]
    public string Gender { get; init; } = string.Empty;

    [Range(
        ProfileRules.MinAcademicYear,
        ProfileRules.MaxAcademicYear,
        ErrorMessage = "Must be between 1 and 4.")]
    public byte AcademicYear { get; init; }

    [Required(ErrorMessage = "Required.")]
    [StringLength(
        ProfileRules.TimeZoneIdMaxLength,
        ErrorMessage = "Must be at most 64 characters.")]
    public string TimeZoneId { get; init; } = "UTC";
}
