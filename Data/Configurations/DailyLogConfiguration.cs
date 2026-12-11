using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using ReVive.Entities;

namespace ReVive.Data.Configurations;

public class DailyLogConfiguration : IEntityTypeConfiguration<DailyLog>
{
    public void Configure(EntityTypeBuilder<DailyLog> builder)
    {
        builder.ToTable("DailyLogs", t =>
        {
            t.HasCheckConstraint("CK_DailyLogs_Mood", "[Mood] >= 1 AND [Mood] <= 5");
            t.HasCheckConstraint("CK_DailyLogs_SleepHours", "[SleepHours] >= 0 AND [SleepHours] <= 24");
            t.HasCheckConstraint("CK_DailyLogs_StudyHours", "[StudyHours] >= 0 AND [StudyHours] <= 24");
            t.HasCheckConstraint("CK_DailyLogs_StressLevel", "[StressLevel] >= 0 AND [StressLevel] <= 10");
            t.HasCheckConstraint("CK_DailyLogs_TasksCount", "[TasksCount] >= 0");
        });

        builder.HasKey(d => d.Id);
        builder.Property(d => d.Id).HasColumnType("uniqueidentifier");

        builder.Property(d => d.UserId)
            .HasColumnType("uniqueidentifier")
            .IsRequired();

        builder.Property(d => d.LocalDate)
            .HasColumnType("date")
            .IsRequired();

        builder.Property(d => d.Mood)
            .HasColumnType("tinyint")
            .IsRequired();

        builder.Property(d => d.SleepHours).HasColumnType("float").IsRequired();
        builder.Property(d => d.StudyHours).HasColumnType("float").IsRequired();
        builder.Property(d => d.StressLevel).HasColumnType("float").IsRequired();

        builder.Property(d => d.TasksCount)
            .HasColumnType("int")
            .IsRequired();

        builder.Property(d => d.Notes)
            .HasColumnType("nvarchar(500)")
            .HasMaxLength(500)
            .IsRequired(false);

        builder.Property(d => d.CreatedAt)
            .HasColumnType("datetime2")
            .IsRequired();

        builder.Property(d => d.SubmittedAt)
            .HasColumnType("datetime2")
            .IsRequired();

        // One check-in per student per local day
        builder.HasIndex(d => new { d.UserId, d.LocalDate })
            .IsUnique()
            .HasDatabaseName("UX_DailyLogs_UserId_LocalDate");

        // Basis of the 24 h reminder timer: (UserId, SubmittedAt DESC)
        builder.HasIndex(d => new { d.UserId, d.SubmittedAt })
            .IsDescending(false, true)
            .HasDatabaseName("IX_DailyLogs_UserId_SubmittedAt");

        builder.HasOne(d => d.User)
            .WithMany(u => u.DailyLogs)
            .HasForeignKey(d => d.UserId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}