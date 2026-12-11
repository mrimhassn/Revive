using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using ReVive.Entities;

namespace ReVive.Data.Configurations;

public class GuidanceConfiguration : IEntityTypeConfiguration<Guidance>
{
    public void Configure(EntityTypeBuilder<Guidance> builder)
    {
        builder.ToTable("Guidance", t =>
        {
            t.HasCheckConstraint("CK_Guidance_RiskLevel", "[RiskLevel] IN ('Low', 'Medium', 'High')");
        });

        builder.HasKey(g => g.Id);
        builder.Property(g => g.Id)
            .HasColumnType("int")
            .ValueGeneratedOnAdd(); // identity

        builder.Property(g => g.RiskLevel)
            .HasColumnType("nvarchar(10)")
            .HasMaxLength(10)
            .IsRequired();

        builder.Property(g => g.Category)
            .HasColumnType("nvarchar(50)")
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(g => g.Title)
            .HasColumnType("nvarchar(100)")
            .HasMaxLength(100)
            .IsRequired();

        builder.Property(g => g.Content)
            .HasColumnType("nvarchar(1000)")
            .HasMaxLength(1000)
            .IsRequired();

        builder.Property(g => g.DisplayOrder)
            .HasColumnType("int")
            .IsRequired();

        builder.HasIndex(g => new { g.RiskLevel, g.DisplayOrder })
            .HasDatabaseName("IX_Guidance_RiskLevel_DisplayOrder");

        // No FK or navigation: matched to assessments by RiskLevel value only.
        // No seed data here, as requested.
    }
}