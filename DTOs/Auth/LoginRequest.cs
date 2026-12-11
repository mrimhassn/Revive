
using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;
using ReVive.Validation;

namespace ReVive.DTOs.Auth;

[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]
public sealed class LoginRequest
{
    [Required(ErrorMessage = "Required.")]
    [StringLength(ProfileRules.EmailMaxLength,
        ErrorMessage = "Must be at most 256 characters.")]
    public string Email { get; set; } = string.Empty;

    [Required(ErrorMessage = "Required.")]
    [StringLength(ProfileRules.PasswordMaxLength,
        ErrorMessage = "Must be at most 64 characters.")]
    public string Password { get; set; } = string.Empty;
}
