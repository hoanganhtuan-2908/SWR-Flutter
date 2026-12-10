using System.Security.Claims;
using DISA.Backend.DTOs;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DISA.Backend.Controllers;

[ApiController]
[Authorize(Roles = "Traveler")]
[Route("api/group-trips")]
public class GroupTripsController : ControllerBase
{
    private readonly GroupTripService _service;

    public GroupTripsController(
        GroupTripService service)
    {
        _service = service;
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
        catch (ArgumentException ex)
        {
            return BadRequest(new
            {
                message = ex.Message
            });
        }
        catch (UnauthorizedAccessException ex)
        {
            return StatusCode(403, new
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

    // CREATE GROUP
    [HttpPost]
    public Task<IActionResult> Create(
        [FromBody] CreateGroupTripDto dto)
    {
        return ExecuteAsync(async () =>
        {
            var result = await _service.CreateAsync(
                CurrentUserId(), dto);

            return StatusCode(201, result);
        });
    }

    // JOIN GROUP
    [HttpPost("join")]
    public Task<IActionResult> Join(
        [FromBody] JoinGroupTripDto dto)
    {
        return ExecuteAsync(async () =>
        {
            var result = await _service.JoinAsync(
                CurrentUserId(), dto);

            return Ok(result);
        });
    }

    // GET MY GROUPS
    [HttpGet("my-groups")]
    public Task<IActionResult> GetMyGroups()
    {
        return ExecuteAsync(async () =>
        {
            return Ok(await _service.GetMyGroupsAsync(
                CurrentUserId()));
        });
    }

    // GET GROUP DETAILS
    [HttpGet("{id:guid}")]
    public Task<IActionResult> GetById(Guid id)
    {
        return ExecuteAsync(async () =>
        {
            return Ok(await _service.GetByIdAsync(
                id, CurrentUserId()));
        });
    }

    // GET GROUP MEMBERS
    [HttpGet("{id:guid}/members")]
    public Task<IActionResult> GetMembers(Guid id)
    {
        return ExecuteAsync(async () =>
        {
            return Ok(await _service.GetMembersAsync(
                id, CurrentUserId()));
        });
    }

    // START GROUP TRIP
    [HttpPost("{id:guid}/start")]
    public Task<IActionResult> Start(Guid id)
    {
        return ExecuteAsync(async () =>
        {
            return Ok(await _service.StartAsync(
                id, CurrentUserId()));
        });
    }

    // END GROUP TRIP
    [HttpPost("{id:guid}/end")]
    public Task<IActionResult> End(Guid id)
    {
        return ExecuteAsync(async () =>
        {
            return Ok(await _service.EndAsync(
                id, CurrentUserId()));
        });
    }

    // LEAVE GROUP
    [HttpPost("{id:guid}/leave")]
    public Task<IActionResult> Leave(Guid id)
    {
        return ExecuteAsync(async () =>
        {
            await _service.LeaveAsync(
                id, CurrentUserId());

            return Ok(new
            {
                message = "Left group successfully."
            });
        });
    }

    // UPDATE SETTINGS
    [HttpPut("{id:guid}/settings")]
    public Task<IActionResult> UpdateSettings(
        Guid id,
        [FromBody] UpdateGroupSettingsDto dto)
    {
        return ExecuteAsync(async () =>
        {
            return Ok(await _service.UpdateSettingsAsync(
                id, CurrentUserId(), dto));
        });
    }
}