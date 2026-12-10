using System.Security.Claims;
using DISA.Backend.DTOs;
using DISA.Backend.Hubs;
using DISA.Backend.Repositories;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.SignalR;

namespace DISA.Backend.Controllers;

[ApiController]
[Authorize(Roles = "Traveler")]
[Route("api/group-trips/{id:guid}")]
public class LocationsController : ControllerBase
{
    private readonly LocationService _service;

    private readonly LocationRepository _repository;

    private readonly IHubContext<GroupTripHub> _hub;

    private readonly ILogger<LocationsController> _logger;

    public LocationsController(
        LocationService service,
        LocationRepository repository,
        IHubContext<GroupTripHub> hub,
        ILogger<LocationsController> logger)
    {
        _service = service;
        _repository = repository;
        _hub = hub;
        _logger = logger;
    }

    private Guid CurrentUserId()
    {
        if (!Guid.TryParse(
            User.FindFirstValue(ClaimTypes.NameIdentifier),
            out var userId))
        {
            throw new UnauthorizedAccessException(
                "Invalid user token.");
        }

        return userId;
    }

    private async Task<IActionResult> ExecuteAsync(
        Func<Task<IActionResult>> action)
    {
        try
        {
            return await action();
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new
            {
                message = ex.Message
            });
        }
        catch (UnauthorizedAccessException ex)
        {
            return Unauthorized(new
            {
                message = ex.Message
            });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new
            {
                message = ex.Message
            });
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new
            {
                message = ex.Message
            });
        }
    }

    private async Task NotifyGroupAsync(Guid groupId)
    {
        try
        {
            var userIds = await _repository
                .GetActiveUserIdsAsync(groupId);

            await _hub.Clients.Users(userIds)
                .SendAsync("LocationChanged", new
                {
                    groupId,
                    updatedAt = DateTime.UtcNow
                });
        }
        catch (Exception ex)
        {
            _logger.LogWarning(
                ex,
                "Unable to notify group {GroupId}",
                groupId);
        }
    }

    // START SHARING
    [HttpPost("location/start")]
    public Task<IActionResult> StartSharing(Guid id)
    {
        return ExecuteAsync(async () =>
        {
            await _service.StartSharingAsync(
                id, CurrentUserId());

            await NotifyGroupAsync(id);

            return Ok(new
            {
                message = "Location sharing enabled."
            });
        });
    }

    // UPDATE LOCATION
    [HttpPost("location")]
    public Task<IActionResult> UpdateLocation(
        Guid id,
        [FromBody] UpdateLocationDto dto)
    {
        return ExecuteAsync(async () =>
        {
            var result = await _service.UpdateLocationAsync(
                id, CurrentUserId(), dto);

            await NotifyGroupAsync(id);

            return Ok(result);
        });
    }

    // GET LOCATIONS
    [HttpGet("locations")]
    public Task<IActionResult> GetLocations(Guid id)
    {
        return ExecuteAsync(async () =>
        {
            return Ok(await _service.GetLocationsAsync(
                id, CurrentUserId()));
        });
    }

    // STOP SHARING
    [HttpPost("location/stop")]
    public Task<IActionResult> StopSharing(Guid id)
    {
        return ExecuteAsync(async () =>
        {
            await _service.StopSharingAsync(
                id, CurrentUserId());

            await NotifyGroupAsync(id);

            return Ok(new
            {
                message = "Location sharing stopped."
            });
        });
    }

    // GET DISTANCE ALERTS
    [HttpGet("alerts")]
    public Task<IActionResult> GetAlerts(Guid id)
    {
        return ExecuteAsync(async () =>
        {
            return Ok(await _service.GetAlertsAsync(
                id, CurrentUserId()));
        });
    }
}