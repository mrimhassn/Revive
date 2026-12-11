using System.ComponentModel.DataAnnotations;

namespace ReVive.DTOs.DailyLogs;

public sealed class UpsertDailyLogRequest
{
    [Range(1, 5, ErrorMessage = "Must be between 1 and 5.")]
    public byte Mood { get; init; }

    [Range(0.0, 24.0, ErrorMessage = "Must be between 0 and 24.")]
    public double SleepHours { get; init; }

    [Range(0.0, 24.0, ErrorMessage = "Must be between 0 and 24.")]
    public double StudyHours { get; init; }

    [Range(0.0, 10.0, ErrorMessage = "Must be between 0 and 10.")]
    public double StressLevel { get; init; }

    [Range(0, int.MaxValue, ErrorMessage = "Must be zero or greater.")]
    public int TasksCount { get; init; }

    [MaxLength(500, ErrorMessage = "Must be at most 500 characters.")]
    public string? Notes { get; init; }
}
