using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace ReVive.Migrations
{
    /// <inheritdoc />
    public partial class WidenSleepStudyHoursRange : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_SleepHours",
                table: "Assessments");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_StudyHoursPerDay",
                table: "Assessments");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_SleepHours",
                table: "Assessments",
                sql: "[SleepHours] >= 0 AND [SleepHours] <= 24");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_StudyHoursPerDay",
                table: "Assessments",
                sql: "[StudyHoursPerDay] >= 0 AND [StudyHoursPerDay] <= 24");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_SleepHours",
                table: "Assessments");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_StudyHoursPerDay",
                table: "Assessments");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_SleepHours",
                table: "Assessments",
                sql: "[SleepHours] >= 0 AND [SleepHours] <= 10");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_StudyHoursPerDay",
                table: "Assessments",
                sql: "[StudyHoursPerDay] >= 0 AND [StudyHoursPerDay] <= 10");
        }
    }
}
