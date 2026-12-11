using System;
using System.Collections.Generic;

namespace ReVive.Entities;

public class User
{
    public Guid Id { get; set; }
    public string FullName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string PasswordHash { get; set; } = string.Empty;
    public byte Age { get; set; }
    public string Gender { get; set; } = string.Empty;
    public byte AcademicYear { get; set; }
    public string TimeZoneId { get; set; } = "UTC";
    public DateTime CreatedAt { get; set; }
    public DateTime UpdatedAt { get; set; }

    public ICollection<Assessment> Assessments { get; set; } = new List<Assessment>();
    public ICollection<DailyLog> DailyLogs { get; set; } = new List<DailyLog>();
    public ICollection<Alert> Alerts { get; set; } = new List<Alert>();
}