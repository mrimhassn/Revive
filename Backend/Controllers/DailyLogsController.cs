using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using ReVive.Common.Errors;
using ReVive.Common.Extensions;
using ReVive.DTOs.DailyLogs;
using ReVive.Services;

namespace ReVive.Controllers;

[ApiController]
[Route("api/logs")]
[Authorize]
public sealed class DailyLogsController : ControllerBase
{
    private readonly IDailyLogService _dailyLogService;

    public DailyLogsController(IDailyLogService dailyLogService)
    {
        _dailyLogService = dailyLogService;
    }

    [HttpPost]
    public async Task<IActionResult> Upsert(
        [FromBody] UpsertDailyLogRequest request,
        CancellationToken cancellationToken)
    {
        var result = await _dailyLogService.UpsertTodayAsync(
            User.GetUserId(),
            request,
            cancellationToken);

        if (result.Created)
        {
            return CreatedAtAction(
                nameof(GetById),
                new { id = result.Log.Id },
                result.Log);
        }

        return Ok(result.Log);
    }

    [HttpGet]
    public async Task<IActionResult> GetAll(
        CancellationToken cancellationToken)
    {
        var logs = await _dailyLogService.GetAllAsync(
            User.GetUserId(),
            cancellationToken);

        return Ok(logs);
    }

    [HttpGet("today")]
    public async Task<IActionResult> GetToday(
        CancellationToken cancellationToken)
    {
        var log = await _dailyLogService.GetTodayAsync(
            User.GetUserId(),
            cancellationToken);

        if (log is null)
            throw ApiException.LogNotFound();

        return Ok(log);
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetById(
        Guid id,
        CancellationToken cancellationToken)
    {
        var log = await _dailyLogService.GetByIdAsync(
            User.GetUserId(),
            id,
            cancellationToken);

        if (log is null)
            throw ApiException.LogNotFound();

        return Ok(log);
    }
}
