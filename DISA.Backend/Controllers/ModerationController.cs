using DISA.Backend.DTOs;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DISA.Backend.Controllers;

[ApiController]
[Authorize(Roles = "Manager,Admin")]
[Route("api/moderation")]
public class ModerationController : ControllerBase
{
    private readonly ModerationAdminService _service;

    public ModerationController(ModerationAdminService service)
    {
        _service = service;
    }

    [HttpGet]
    public async Task<IActionResult> GetAll() =>
        Ok(await _service.GetAllModerationRequestsAsync());

    [HttpPost("{id:guid}/review")]
    public async Task<IActionResult> Review(Guid id, [FromBody] ReviewModerationDto dto)
    {
        try
        {
            return Ok(await _service.ReviewRequestAsync(id, dto));
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    [HttpGet("partners")]
    public async Task<IActionResult> GetPartners() =>
        Ok(await _service.GetPartnersAsync());

    [HttpPost("partners/{id:guid}/review")]
    [Authorize(Roles = "Admin")]
    public async Task<IActionResult> ReviewPartner(Guid id, [FromBody] ReviewModerationDto dto)
    {
        try
        {
            return Ok(await _service.ReviewPartnerAsync(id, dto));
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }
}
