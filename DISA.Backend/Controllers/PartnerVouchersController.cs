using System.Security.Claims;
using DISA.Backend.DTOs;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DISA.Backend.Controllers;

[ApiController]
[Authorize(Roles = "Partner")]
[Route("api/partner/vouchers")]
public class PartnerVouchersController : ControllerBase
{
    private readonly PartnerService _service;

    public PartnerVouchersController(PartnerService service)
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
    public Task<IActionResult> GetAll() =>
        ExecuteAsync(async () => Ok(await _service.GetMyVouchersAsync(CurrentUserId())));

    [HttpPost]
    public Task<IActionResult> Create([FromBody] UpsertVoucherDto dto) =>
        ExecuteAsync(async () => StatusCode(201, await _service.CreateVoucherAsync(CurrentUserId(), dto)));

    [HttpPut("{id:guid}")]
    public Task<IActionResult> Update(Guid id, [FromBody] UpsertVoucherDto dto) =>
        ExecuteAsync(async () => Ok(await _service.UpdateVoucherAsync(CurrentUserId(), id, dto)));

    [HttpDelete("{id:guid}")]
    public Task<IActionResult> Delete(Guid id) =>
        ExecuteAsync(async () =>
        {
            await _service.DeleteVoucherAsync(CurrentUserId(), id);
            return NoContent();
        });

    [HttpPost("{id:guid}/submit")]
    public Task<IActionResult> Submit(Guid id) =>
        ExecuteAsync(async () => Ok(await _service.SubmitVoucherAsync(CurrentUserId(), id)));

    [HttpPost("confirm")]
    public Task<IActionResult> Confirm([FromBody] ConfirmVoucherDto dto) =>
        ExecuteAsync(async () => Ok(await _service.ConfirmVoucherUsageAsync(CurrentUserId(), dto)));

    [HttpGet("usage")]
    public Task<IActionResult> Usage() =>
        ExecuteAsync(async () => Ok(await _service.GetVoucherUsageStatsAsync(CurrentUserId())));
}
