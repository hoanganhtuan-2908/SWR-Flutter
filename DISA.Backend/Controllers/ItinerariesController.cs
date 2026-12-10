using System.Security.Claims;
using DISA.Backend.DTOs;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DISA.Backend.Controllers;

[ApiController]
[Authorize(Roles = "Traveler")]
[Route("api/itineraries")]
public class ItinerariesController : ControllerBase
{
    private readonly ItineraryService _service;

    public ItinerariesController(
        ItineraryService service)
    {
        _service = service;
    }

    private Guid CurrentUserId()
    {
        return Guid.Parse(
            User.FindFirstValue(
                ClaimTypes.NameIdentifier)!);
    }

    [HttpPost]
    public async Task<IActionResult> Create(
        CreateItineraryDto dto)
    {
        try
        {
            var result = await _service.CreateAsync(
                CurrentUserId(), dto);

            return StatusCode(201, result);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }

    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        var result = await _service.GetAllAsync(
            CurrentUserId());

        return Ok(result);
    }

    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetById(Guid id)
    {
        var result = await _service.GetByIdAsync(
            id, CurrentUserId());

        return result == null ? NotFound() : Ok(result);
    }

    [HttpPut("{id:guid}")]
    public async Task<IActionResult> Update(
        Guid id,
        UpdateItineraryDto dto)
    {
        try
        {
            var result = await _service.UpdateAsync(
                id, CurrentUserId(), dto);

            return result == null
                ? NotFound()
                : Ok(result);
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        try
        {
            var result = await _service.DeleteAsync(
                id, CurrentUserId());

            return result ? NoContent() : NotFound();
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpPost("{id:guid}/start")]
    public async Task<IActionResult> Start(Guid id)
    {
        try
        {
            var result = await _service.StartAsync(
                id, CurrentUserId());

            return result == null
                ? NotFound()
                : Ok(result);
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpPost("{id:guid}/complete")]
    public async Task<IActionResult> Complete(Guid id)
    {
        try
        {
            var result = await _service.CompleteAsync(
                id, CurrentUserId());

            return result == null
                ? NotFound()
                : Ok(result);
        }
        catch (InvalidOperationException ex)
        {
            return Conflict(new { message = ex.Message });
        }
    }

    [HttpGet("history")]
    public async Task<IActionResult> History()
    {
        return Ok(await _service.GetHistoryAsync(
            CurrentUserId()));
    }
}