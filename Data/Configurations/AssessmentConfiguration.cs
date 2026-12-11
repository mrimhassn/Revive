using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using ReVive.Entities;

namespace ReVive.Data.Configurations;

public class AssessmentConfiguration : IEntityTypeConfiguration<Assessment>
{
    public void Configure(EntityTypeBuilder<Assessment> builder)
    {
        // Only confirmed rules get CHECK constraints (A1, A2, A3 features have none).
        builder.ToTable("Assessments", t =>
        {
            t.HasCheckConstraint("CK_Assessments_StressLevel", "[StressLevel] >= 0 AND [StressLevel] <= 10");
            t.HasCheckConstraint("CK_Assessments_StudyHoursPerDay", "[StudyHoursPerDay] >= 0 AND [StudyHoursPerDay] <= 24");
            t.HasCheckConstraint("CK_Assessments_SleepHours", "[SleepHours] >= 0 AND [SleepHours] <= 24");
            t.HasCheckConstraint("CK_Assessments_RiskLevel", "[RiskLevel] IN ('Low', 'Medium', 'High')");
        });

        builder.HasKey(a => a.Id);
        builder.Property(a => a.Id).HasColumnType("uniqueidentifier");

        builder.Property(a => a.UserId)
            .HasColumnType("uniqueidentifier")
            .IsRequired();

        // The 10 model features: double <-> float
        builder.Property(a => a.StressLevel).HasColumnType("float").IsRequired();
        builder.Property(a => a.AnxietyScore).HasColumnType("float").IsRequired();
        builder.Property(a => a.DepressionScore).HasColumnType("float").IsRequired();
        builder.Property(a => a.ExamPressure).HasColumnType("float").IsRequired();
        builder.Property(a => a.StudyHoursPerDay).HasColumnType("float").IsRequired();
        builder.Property(a => a.SleepHours).HasColumnType("float").IsRequired();
        builder.Property(a => a.SocialSupport).HasColumnType("float").IsRequired();
        builder.Property(a => a.FinancialStress).HasColumnType("float").IsRequired();
        builder.Property(a => a.FamilyExpectation).HasColumnType("float").IsRequired();
        builder.Property(a => a.PhysicalActivity).HasColumnType("float").IsRequired();

        builder.Property(a => a.RiskLevel)
            .HasColumnType("nvarchar(10)")
            .HasMaxLength(10)
            .IsRequired();

        builder.Property(a => a.ModelVersion)
            .HasColumnType("nvarchar(50)")
            .HasMaxLength(50)
            .IsRequired(false);

        builder.Property(a => a.LocalDate)
            .HasColumnType("date")
            .IsRequired();

        builder.Property(a => a.CreatedAt)
            .HasColumnType("datetime2")
            .IsRequired();

        // One assessment per student per local day (also the concurrency backstop)
        builder.HasIndex(a => new { a.UserId, a.LocalDate })
            .IsUnique()
            .HasDatabaseName("UX_Assessments_UserId_LocalDate");

        // Latest / history: (UserId, CreatedAt DESC)
        builder.HasIndex(a => new { a.UserId, a.CreatedAt })
            .IsDescending(false, true)
            .HasDatabaseName("IX_Assessments_UserId_CreatedAt");

        builder.HasOne(a => a.User)
            .WithMany(u => u.Assessments)
            .HasForeignKey(a => a.UserId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}