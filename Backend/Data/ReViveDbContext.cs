using Microsoft.EntityFrameworkCore;
using ReVive.Entities;

namespace ReVive.Data;

public class ReViveDbContext : DbContext
{
    public ReViveDbContext(DbContextOptions<ReViveDbContext> options)
        : base(options)
    {
    }

    public DbSet<User> Users { get; set; }
    public DbSet<Assessment> Assessments { get; set; }
    public DbSet<DailyLog> DailyLogs { get; set; }
    public DbSet<Alert> Alerts { get; set; }
    public DbSet<Guidance> Guidance { get; set; }

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        modelBuilder.ApplyConfigurationsFromAssembly(
            typeof(ReViveDbContext).Assembly);
    }
}