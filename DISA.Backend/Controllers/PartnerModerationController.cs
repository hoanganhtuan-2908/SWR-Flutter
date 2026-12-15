using System.Security.Claims;
using DISA.Backend.DTOs;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DISA.Backend.Controllers;

[ApiController]
[Authorize(Roles = "Partner")]
[Route("api/partner/moderation")]
public class PartnerModerationController : ControllerBase
{
    private readonly PartnerService _service;

    public PartnerModerationController(PartnerService service)
    {
        _service = service;
    }

    private Guid CurrentUserId() =>
        Guid.Parse(User.FindFirstValue(ClaimTypes.NameIdentifier)!);

    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        try
        {
            return Ok(await _service.GetMyModerationRequestsAsync(CurrentUserId()));
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
    }

    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateModerationRequestDto dto)
    {
        try
        {
            return StatusCode(201, await _service.CreateManualModerationRequestAsync(CurrentUserId(), dto));
        }
        catch (KeyNotFoundException ex)
        {
            return NotFound(new { message = ex.Message });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }
}
