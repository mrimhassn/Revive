
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ReVive.Common.Errors;
using ReVive.DTOs.Assessment;
using ReVive.Services;

namespace ReVive.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public sealed class AssessmentsController : ControllerBase
{
    private readonly IAssessmentService _assessmentService;

    public AssessmentsController(IAssessmentService assessmentService)
    {
        _assessmentService = assessmentService;
    }

    [HttpPost]
    public async Task<IActionResult> Create(
        [FromBody] CreateAssessmentRequest request,
        CancellationToken cancellationToken)
    {
        var userIdValue =
            User.FindFirstValue(ClaimTypes.NameIdentifier)
            ?? User.FindFirstValue("sub");

        if (!Guid.TryParse(userIdValue, out var userId))
            throw ApiException.Unauthorized();

        try
        {
            var result = await _assessmentService.CreateAsync(
                userId,
                request,
                cancellationToken);

            return Ok(result);
        }
        catch (KeyNotFoundException)
        {
            throw ApiException.NotFound();
        }
    }
}
