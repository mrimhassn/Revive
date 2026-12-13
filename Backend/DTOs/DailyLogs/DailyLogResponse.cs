namespace ReVive.DTOs.DailyLogs;

public sealed class DailyLogResponse
{
    public Guid Id { get; init; }

    public DateOnly LocalDate { get; init; }

    public byte Mood { get; init; }

    public double SleepHours { get; init; }

    public double StudyHours { get; init; }

    public double StressLevel { get; init; }

    public int TasksCount { get; init; }

    public string? Notes { get; init; }

    public DateTime CreatedAt { get; init; }

    public DateTime SubmittedAt { get; init; }
}
