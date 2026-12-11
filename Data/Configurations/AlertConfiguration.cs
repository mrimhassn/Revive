using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using ReVive.Entities;

namespace ReVive.Data.Configurations;

public class AlertConfiguration : IEntityTypeConfiguration<Alert>
{
    public void Configure(EntityTypeBuilder<Alert> builder)
    {
        builder.ToTable("Alerts", t =>
        {
            t.HasCheckConstraint("CK_Alerts_Type", "[Type] IN ('daily_log', 're_assessment')");
            // ReadAt is set if and only if IsRead is true
            t.HasCheckConstraint(
                "CK_Alerts_ReadAt_IsRead",
                "([IsRead] = 0 AND [ReadAt] IS NULL) OR ([IsRead] = 1 AND [ReadAt] IS NOT NULL)");
        });

        builder.HasKey(a => a.Id);
        builder.Property(a => a.Id).HasColumnType("uniqueidentifier");

        builder.Property(a => a.UserId)
            .HasColumnType("uniqueidentifier")
            .IsRequired();

        builder.Property(a => a.Type)
            .HasColumnType("nvarchar(20)")
            .HasMaxLength(20)
            .IsRequired();

        builder.Property(a => a.Message)
            .HasColumnType("nvarchar(300)")
            .HasMaxLength(300)
            .IsRequired();

        builder.Property(a => a.IsRead)
            .HasColumnType("bit")
            .HasDefaultValue(false)
            .IsRequired();

        builder.Property(a => a.ReadAt)
            .HasColumnType("datetime2")
            .IsRequired(false);

        builder.Property(a => a.ResolvedAt)
            .HasColumnType("datetime2")
            .IsRequired(false);

        builder.Property(a => a.CreatedAt)
            .HasColumnType("datetime2")
            .IsRequired();

        // Active (unresolved) alerts: (UserId, Type, CreatedAt DESC) WHERE ResolvedAt IS NULL
        builder.HasIndex(a => new { a.UserId, a.Type, a.CreatedAt })
            .IsDescending(false, false, true)
            .HasFilter("[ResolvedAt] IS NULL")
            .HasDatabaseName("IX_Alerts_Active_UserId_Type_CreatedAt");

        builder.HasOne(a => a.User)
            .WithMany(u => u.Alerts)
            .HasForeignKey(a => a.UserId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}