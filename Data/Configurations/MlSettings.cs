
using System.ComponentModel.DataAnnotations;

namespace ReVive.Configuration;

public class MlSettings
{
    public const string SectionName = "Ml";

    [Required]
    [Url]
    public string BaseUrl { get; set; } = string.Empty;

    [Range(1, 120)]
    public int TimeoutSeconds { get; set; } = 10;
}
