using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace DocuMind.Data.Migrations
{
    /// <inheritdoc />
    public partial class AddModelUsedToDocument : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "ModelUsed",
                table: "Documents",
                type: "character varying(128)",
                maxLength: 128,
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "ModelUsed",
                table: "Documents");
        }
    }
}
