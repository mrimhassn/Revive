
using System;
using System.Text.RegularExpressions;

namespace ReVive.Common.Time;

public static partial class TimeZoneHelper
{
    public const string DefaultTimeZoneId = "UTC";
    public const int MaxLength = 64;

    [GeneratedRegex(@"^[A-Za-z0-9_+/-]+$")]
    private static partial Regex IanaIdPattern();

    public static string NormalizeId(string? timeZoneId)
    {
        if (string.IsNullOrWhiteSpace(timeZoneId))
            return DefaultTimeZoneId;

        var id = timeZoneId.Trim();

        return TryResolve(id, out _) ? id : DefaultTimeZoneId;
    }

    public static TimeZoneInfo Resolve(string? timeZoneId)
        => TryResolve(timeZoneId, out var timeZone)
            ? timeZone
            : TimeZoneInfo.Utc;

    public static DateOnly GetLocalDate(
        DateTime utcNow,
        string? timeZoneId)
    {
        var utc = DateTime.SpecifyKind(
            utcNow,
            DateTimeKind.Utc);

        return DateOnly.FromDateTime(
            TimeZoneInfo.ConvertTimeFromUtc(
                utc,
                Resolve(timeZoneId)));
    }

    private static bool TryResolve(
        string? id,
        out TimeZoneInfo timeZone)
    {
        timeZone = TimeZoneInfo.Utc;

        if (string.IsNullOrWhiteSpace(id)
            || id.Length > MaxLength
            || id.Contains("..", StringComparison.Ordinal)
            || !IanaIdPattern().IsMatch(id))
        {
            return false;
        }

        try
        {
            return TimeZoneInfo.TryFindSystemTimeZoneById(
                id,
                out timeZone!);
        }
        catch (Exception ex) when (
            ex is ArgumentException or InvalidTimeZoneException)
        {
            timeZone = TimeZoneInfo.Utc;
            return false;
        }
    }
}
