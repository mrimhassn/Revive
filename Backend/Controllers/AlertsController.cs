using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ReVive.Common.Errors;
using ReVive.Common.Extensions;
using ReVive.Services;

namespace ReVive.Controllers;

[ApiController]
[Route("api/alerts")]
[Authorize]
public sealed class AlertsController : ControllerBase
{
    private readonly IAlertService _alertService;

    public AlertsController(IAlertService alertService)
    {
        _alertService = alertService;
    }

    [HttpGet]
    public async Task<IActionResult> GetAll(
        CancellationToken cancellationToken)
    {
        var alerts = await _alertService.GetAlertsAsync(
            User.GetUserId(),
            cancellationToken);

        return Ok(alerts);
    }

    [HttpPut("{id:guid}/read")]
    public async Task<IActionResult> MarkRead(
        Guid id,
        CancellationToken cancellationToken)
    {
        var alert = await _alertService.MarkReadAsync(
            User.GetUserId(),
            id,
            cancellationToken);

        if (alert is null)
            throw ApiException.AlertNotFound();

        return Ok(alert);
    }
}
