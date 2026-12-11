
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ReVive.Services;

namespace ReVive.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class GuidanceController : ControllerBase
{
    private readonly IGuidanceService _guidanceService;

    public GuidanceController(IGuidanceService guidanceService)
    {
        _guidanceService = guidanceService;
    }

    [HttpGet("{riskLevel}")]
    public async Task<IActionResult> GetByRiskLevel(
        string riskLevel,
        [FromQuery] string? category,
        CancellationToken cancellationToken)
    {
        var validRiskLevel = riskLevel.ToLowerInvariant() switch
        {
            "low" => "Low",
            "medium" => "Medium",
            "high" => "High",
            _ => null
        };

        if (validRiskLevel is null)
        {
            return BadRequest(new
            {
                message = "Risk level must be Low, Medium, or High."
            });
        }

        var guidance = await _guidanceService.GetByRiskLevelAsync(
            validRiskLevel,
            category,
            cancellationToken);

        return Ok(guidance);
    }
}
