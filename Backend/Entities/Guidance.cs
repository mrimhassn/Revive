namespace ReVive.Entities;

public class Guidance
{
    public int Id { get; set; }
    public string RiskLevel { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public int DisplayOrder { get; set; }
}