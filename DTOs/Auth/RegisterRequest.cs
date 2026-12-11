
using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
using ReVive.Validation;

namespace ReVive.DTOs.Auth;

[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]
public sealed class RegisterRequest
{
    [Required(ErrorMessage = "Required.")]
    [StringLength(ProfileRules.FullNameMaxLength,
        MinimumLength = ProfileRules.FullNameMinLength,
        ErrorMessage = "Must be between 2 and 100 characters.")]
    public string FullName { get; set; } = string.Empty;

    [Required(ErrorMessage = "Required.")]
    [StringLength(ProfileRules.EmailMaxLength,
        ErrorMessage = "Must be at most 256 characters.")]
    [EmailAddress(ErrorMessage = "Must be a valid email address.")]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = "Required.")]
    [StringLength(ProfileRules.PasswordMaxLength,
        MinimumLength = ProfileRules.PasswordMinLength,
        ErrorMessage = "Must be between 8 and 64 characters.")]
    [RegularExpression(ProfileRules.PasswordPattern,
        ErrorMessage = "Must contain at least one letter and one digit.")]
    public string Password { get; set; } = string.Empty;

    [Required(ErrorMessage = "Required.")]
    [Range(ProfileRules.MinAge, ProfileRules.MaxAge,
        ErrorMessage = "Must be between 18 and 60.")]
    public int? Age { get; set; }

    [Required(ErrorMessage = "Required.")]
    [AllowedValues(
        ProfileRules.GenderMale,
        ProfileRules.GenderFemale,
        ProfileRules.GenderPreferNotToSay,
        ErrorMessage = "Must be one of: male, female, prefer_not_to_say.")]
    public string Gender { get; set; } = string.Empty;

    [Required(ErrorMessage = "Required.")]
    [Range(ProfileRules.MinAcademicYear, ProfileRules.MaxAcademicYear,
        ErrorMessage = "Must be between 1 and 4.")]
    public int? AcademicYear { get; set; }

    public string? TimeZone { get; set; }
}
