using System.Security.Claims;
using DISA.Backend.DTOs;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DISA.Backend.Controllers;

[ApiController]
[Authorize(Roles = "Traveler")]
[Route("api/vouchers")]
public class VouchersController : ControllerBase
{
    private readonly VoucherService _service;

    public VouchersController(VoucherService service)
    {
        _service = service;
    }

    private Guid CurrentUserId() =>
        Guid.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    private async Task<IActionResult> ExecuteAsync(Func<Task<IActionResult>> action)
    {
        try
        {
            return await action();
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (UnauthorizedAccessException ex)
        {
            return Unauthorized(new { message = ex.Message });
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

    [HttpGet]
    public Task<IActionResult> GetAvailable() =>
        ExecuteAsync(async () => Ok(await _service.GetAvailableVouchersAsync()));

    [HttpPost("{id:guid}/redeem")]
    public Task<IActionResult> Redeem(Guid id, [FromBody] RedeemVoucherDto? dto) =>
        ExecuteAsync(async () => StatusCode(201, await _service.RedeemVoucherAsync(CurrentUserId(), id, dto)));

    [HttpGet("my")]
    public Task<IActionResult> GetMy() =>
        ExecuteAsync(async () => Ok(await _service.GetMyVouchersAsync(CurrentUserId())));

    [HttpPut("my/{id:guid}/attach-itinerary")]
    public Task<IActionResult> AttachItinerary(Guid id, [FromBody] AttachVoucherItineraryDto dto) =>
        ExecuteAsync(async () => Ok(await _service.AttachToItineraryAsync(CurrentUserId(), id, dto)));

    [HttpGet("itinerary/{id:guid}")]
    public Task<IActionResult> GetByItinerary(Guid id) =>
        ExecuteAsync(async () => Ok(await _service.GetItineraryVouchersAsync(CurrentUserId(), id)));
}
