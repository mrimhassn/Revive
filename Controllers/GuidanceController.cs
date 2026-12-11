using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ReVive.Common.Extensions;
using ReVive.Services;

namespace ReVive.Controllers;

[ApiController]
[Route("api/guidance")]
[Authorize]
public sealed class GuidanceController : ControllerBase
{
    private readonly IGuidanceService _guidanceService;

    public GuidanceController(IGuidanceService guidanceService)
    {
        _guidanceService = guidanceService;
    }

    [HttpGet]
    public async Task<IActionResult> Get(
        [FromQuery] string? category,
        CancellationToken cancellationToken)
    {
        var guidance = await _guidanceService.GetForUserAsync(
            User.GetUserId(),
            category,
            cancellationToken);

        return Ok(guidance);
    }
}
