using System;

namespace ReVive.Entities;

public class DailyLog
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public DateOnly LocalDate { get; set; }
    public byte Mood { get; set; }
    public double SleepHours { get; set; }
    public double StudyHours { get; set; }
    public double StressLevel { get; set; }
    public int TasksCount { get; set; }
    public string? Notes { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime SubmittedAt { get; set; }

    public User User { get; set; } = null!;
}