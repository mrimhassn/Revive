using System.ComponentModel.DataAnnotations;
using System.Text.Json.Serialization;

namespace ReVive.DTOs.DailyLogs;

[JsonUnmappedMemberHandling(JsonUnmappedMemberHandling.Disallow)]
public sealed class UpsertDailyLogRequest
{
    [Required(ErrorMessage = "Required.")]
    [Range(1, 5, ErrorMessage = "Must be between 1 and 5.")]
    public byte? Mood { get; init; }

    [Required(ErrorMessage = "Required.")]
    [Range(0.0, 24.0, ErrorMessage = "Must be between 0 and 24.")]
    public double? SleepHours { get; init; }

    [Required(ErrorMessage = "Required.")]
    [Range(0.0, 24.0, ErrorMessage = "Must be between 0 and 24.")]
    public double? StudyHours { get; init; }

    [Required(ErrorMessage = "Required.")]
    [Range(0.0, 10.0, ErrorMessage = "Must be between 0 and 10.")]
    public double? StressLevel { get; init; }

    [Required(ErrorMessage = "Required.")]
    [Range(0, int.MaxValue, ErrorMessage = "Must be zero or greater.")]
    public int? TasksCount { get; init; }

    [MaxLength(500, ErrorMessage = "Must be at most 500 characters.")]
    public string? Notes { get; init; }
}
