using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace ReVive.Migrations
{
    /// <inheritdoc />
    public partial class InitialCreate : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "Guidance",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    RiskLevel = table.Column<string>(type: "nvarchar(10)", maxLength: 10, nullable: false),
                    Category = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: false),
                    Title = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Content = table.Column<string>(type: "nvarchar(1000)", maxLength: 1000, nullable: false),
                    DisplayOrder = table.Column<int>(type: "int", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Guidance", x => x.Id);
                    table.CheckConstraint("CK_Guidance_RiskLevel", "[RiskLevel] IN ('Low', 'Medium', 'High')");
                });

            migrationBuilder.CreateTable(
                name: "Users",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    FullName = table.Column<string>(type: "nvarchar(100)", maxLength: 100, nullable: false),
                    Email = table.Column<string>(type: "nvarchar(256)", maxLength: 256, nullable: false),
                    PasswordHash = table.Column<string>(type: "nvarchar(256)", maxLength: 256, nullable: false),
                    Age = table.Column<byte>(type: "tinyint", nullable: false),
                    Gender = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    AcademicYear = table.Column<byte>(type: "tinyint", nullable: false),
                    TimeZoneId = table.Column<string>(type: "nvarchar(64)", maxLength: 64, nullable: false, defaultValue: "UTC"),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    UpdatedAt = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Users", x => x.Id);
                    table.CheckConstraint("CK_Users_AcademicYear", "[AcademicYear] >= 1 AND [AcademicYear] <= 4");
                    table.CheckConstraint("CK_Users_Age", "[Age] >= 18 AND [Age] <= 60");
                    table.CheckConstraint("CK_Users_Gender", "[Gender] IN ('male', 'female', 'prefer_not_to_say')");
                });

            migrationBuilder.CreateTable(
                name: "Alerts",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    UserId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    Type = table.Column<string>(type: "nvarchar(20)", maxLength: 20, nullable: false),
                    Message = table.Column<string>(type: "nvarchar(300)", maxLength: 300, nullable: false),
                    IsRead = table.Column<bool>(type: "bit", nullable: false, defaultValue: false),
                    ReadAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                    ResolvedAt = table.Column<DateTime>(type: "datetime2", nullable: true),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Alerts", x => x.Id);
                    table.CheckConstraint("CK_Alerts_ReadAt_IsRead", "([IsRead] = 0 AND [ReadAt] IS NULL) OR ([IsRead] = 1 AND [ReadAt] IS NOT NULL)");
                    table.CheckConstraint("CK_Alerts_Type", "[Type] IN ('daily_log', 're_assessment')");
                    table.ForeignKey(
                        name: "FK_Alerts_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "Assessments",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    UserId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    StressLevel = table.Column<double>(type: "float", nullable: false),
                    AnxietyScore = table.Column<double>(type: "float", nullable: false),
                    DepressionScore = table.Column<double>(type: "float", nullable: false),
                    ExamPressure = table.Column<double>(type: "float", nullable: false),
                    StudyHoursPerDay = table.Column<double>(type: "float", nullable: false),
                    SleepHours = table.Column<double>(type: "float", nullable: false),
                    SocialSupport = table.Column<double>(type: "float", nullable: false),
                    FinancialStress = table.Column<double>(type: "float", nullable: false),
                    FamilyExpectation = table.Column<double>(type: "float", nullable: false),
                    PhysicalActivity = table.Column<double>(type: "float", nullable: false),
                    RiskLevel = table.Column<string>(type: "nvarchar(10)", maxLength: 10, nullable: false),
                    ModelVersion = table.Column<string>(type: "nvarchar(50)", maxLength: 50, nullable: true),
                    LocalDate = table.Column<DateOnly>(type: "date", nullable: false),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Assessments", x => x.Id);
                    table.CheckConstraint("CK_Assessments_RiskLevel", "[RiskLevel] IN ('Low', 'Medium', 'High')");
                    table.CheckConstraint("CK_Assessments_SleepHours", "[SleepHours] >= 0 AND [SleepHours] <= 24");
                    table.CheckConstraint("CK_Assessments_StressLevel", "[StressLevel] >= 0 AND [StressLevel] <= 10");
                    table.CheckConstraint("CK_Assessments_StudyHoursPerDay", "[StudyHoursPerDay] >= 0 AND [StudyHoursPerDay] <= 24");
                    table.ForeignKey(
                        name: "FK_Assessments_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "DailyLogs",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    UserId = table.Column<Guid>(type: "uniqueidentifier", nullable: false),
                    LocalDate = table.Column<DateOnly>(type: "date", nullable: false),
                    Mood = table.Column<byte>(type: "tinyint", nullable: false),
                    SleepHours = table.Column<double>(type: "float", nullable: false),
                    StudyHours = table.Column<double>(type: "float", nullable: false),
                    StressLevel = table.Column<double>(type: "float", nullable: false),
                    TasksCount = table.Column<int>(type: "int", nullable: false),
                    Notes = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: true),
                    CreatedAt = table.Column<DateTime>(type: "datetime2", nullable: false),
                    SubmittedAt = table.Column<DateTime>(type: "datetime2", nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_DailyLogs", x => x.Id);
                    table.CheckConstraint("CK_DailyLogs_Mood", "[Mood] >= 1 AND [Mood] <= 5");
                    table.CheckConstraint("CK_DailyLogs_SleepHours", "[SleepHours] >= 0 AND [SleepHours] <= 24");
                    table.CheckConstraint("CK_DailyLogs_StressLevel", "[StressLevel] >= 0 AND [StressLevel] <= 10");
                    table.CheckConstraint("CK_DailyLogs_StudyHours", "[StudyHours] >= 0 AND [StudyHours] <= 24");
                    table.CheckConstraint("CK_DailyLogs_TasksCount", "[TasksCount] >= 0");
                    table.ForeignKey(
                        name: "FK_DailyLogs_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Alerts_Active_UserId_Type_CreatedAt",
                table: "Alerts",
                columns: new[] { "UserId", "Type", "CreatedAt" },
                descending: new[] { false, false, true },
                filter: "[ResolvedAt] IS NULL");

            migrationBuilder.CreateIndex(
                name: "IX_Assessments_UserId_CreatedAt",
                table: "Assessments",
                columns: new[] { "UserId", "CreatedAt" },
                descending: new[] { false, true });

            migrationBuilder.CreateIndex(
                name: "UX_Assessments_UserId_LocalDate",
                table: "Assessments",
                columns: new[] { "UserId", "LocalDate" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_DailyLogs_UserId_SubmittedAt",
                table: "DailyLogs",
                columns: new[] { "UserId", "SubmittedAt" },
                descending: new[] { false, true });

            migrationBuilder.CreateIndex(
                name: "UX_DailyLogs_UserId_LocalDate",
                table: "DailyLogs",
                columns: new[] { "UserId", "LocalDate" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_Guidance_RiskLevel_DisplayOrder",
                table: "Guidance",
                columns: new[] { "RiskLevel", "DisplayOrder" });

            migrationBuilder.CreateIndex(
                name: "UX_Users_Email",
                table: "Users",
                column: "Email",
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "Alerts");

            migrationBuilder.DropTable(
                name: "Assessments");

            migrationBuilder.DropTable(
                name: "DailyLogs");

            migrationBuilder.DropTable(
                name: "Guidance");

            migrationBuilder.DropTable(
                name: "Users");
        }
    }
}
