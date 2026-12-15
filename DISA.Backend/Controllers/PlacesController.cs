using DISA.Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DISA.Backend.Controllers;

[ApiController]
[Authorize]
[Route("api/places")]
public class PlacesController : ControllerBase
{
    private readonly PartnerService _service;

    public PlacesController(PartnerService service)
    {
        _service = service;
    }

    [HttpGet]
    public async Task<IActionResult> GetPublic() =>
        Ok(await _service.GetPublicApprovedPlacesAsync());
}
