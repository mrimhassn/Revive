
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ReVive.Common.Errors;
using ReVive.DTOs.Profile;
using ReVive.Services;

namespace ReVive.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class ProfileController : ControllerBase
{
    private readonly IProfileService _profileService;

    public ProfileController(IProfileService profileService)
    {
        _profileService = profileService;
    }

    [HttpGet("me")]
    public async Task<IActionResult> GetMyProfile(
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
            throw ApiException.Unauthorized();

        var profile = await _profileService.GetProfileAsync(
            userId,
            cancellationToken);

        if (profile is null)
            throw ApiException.NotFound();

        return Ok(profile);
    }

    [HttpPut("me")]
    public async Task<IActionResult> UpdateMyProfile(
        [FromBody] UpdateProfileRequest request,
        CancellationToken cancellationToken)
    {
        if (!TryGetUserId(out var userId))
            throw ApiException.Unauthorized();

        var profile = await _profileService.UpdateProfileAsync(
            userId,
            request,
            cancellationToken);

        if (profile is null)
            throw ApiException.NotFound();

        return Ok(profile);
    }

    private bool TryGetUserId(out Guid userId)
    {
        var userIdValue =
            User.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? User.FindFirstValue("sub");

        return Guid.TryParse(userIdValue, out userId);
    }
}
