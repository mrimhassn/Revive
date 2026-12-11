
namespace ReVive.Validation;

public static class ProfileRules
{
    public const int FullNameMinLength = 2;
    public const int FullNameMaxLength = 100;
    public const int EmailMaxLength = 256;
    public const int PasswordMinLength = 8;
    public const int PasswordMaxLength = 64;

    public const int MinAge = 18;
    public const int MaxAge = 60;

    public const int MinAcademicYear = 1;
    public const int MaxAcademicYear = 4;

    public const int TimeZoneIdMaxLength = 64;

    public const string GenderMale = "male";
    public const string GenderFemale = "female";
    public const string GenderPreferNotToSay = "prefer_not_to_say";

    public const string PasswordPattern = @"(?s)^(?=.*\p{L})(?=.*[0-9]).+$";
}
