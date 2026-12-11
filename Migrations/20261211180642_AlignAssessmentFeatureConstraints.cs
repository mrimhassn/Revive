using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace ReVive.Migrations
{
    /// <inheritdoc />
    public partial class AlignAssessmentFeatureConstraints : Migration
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
                name: "CK_Assessments_AnxietyScore",
                table: "Assessments",
                sql: "[AnxietyScore] >= 0 AND [AnxietyScore] <= 10");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_DepressionScore",
                table: "Assessments",
                sql: "[DepressionScore] >= 0 AND [DepressionScore] <= 10");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_ExamPressure",
                table: "Assessments",
                sql: "[ExamPressure] >= 0 AND [ExamPressure] <= 10");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_FamilyExpectation",
                table: "Assessments",
                sql: "[FamilyExpectation] >= 0 AND [FamilyExpectation] <= 10");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_FinancialStress",
                table: "Assessments",
                sql: "[FinancialStress] >= 0 AND [FinancialStress] <= 10");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_PhysicalActivity",
                table: "Assessments",
                sql: "[PhysicalActivity] >= 0 AND [PhysicalActivity] <= 10");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_SleepHours",
                table: "Assessments",
                sql: "[SleepHours] >= 0 AND [SleepHours] <= 10");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_SocialSupport",
                table: "Assessments",
                sql: "[SocialSupport] >= 0 AND [SocialSupport] <= 10");

            migrationBuilder.AddCheckConstraint(
                name: "CK_Assessments_StudyHoursPerDay",
                table: "Assessments",
                sql: "[StudyHoursPerDay] >= 0 AND [StudyHoursPerDay] <= 10");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_AnxietyScore",
                table: "Assessments");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_DepressionScore",
                table: "Assessments");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_ExamPressure",
                table: "Assessments");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_FamilyExpectation",
                table: "Assessments");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_FinancialStress",
                table: "Assessments");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_PhysicalActivity",
                table: "Assessments");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_SleepHours",
                table: "Assessments");

            migrationBuilder.DropCheckConstraint(
                name: "CK_Assessments_SocialSupport",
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
    }
}
