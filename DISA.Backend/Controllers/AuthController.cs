using System.Security.Claims;
using DISA.Backend.DTOs;
using DISA.Backend.Repositories;
using DISA.Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace DISA.Backend.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController : ControllerBase
{
    private readonly AuthService _authService;
    private readonly UserRepository _userRepository;

    public AuthController(
        AuthService authService,
        UserRepository userRepository)
    {
        _authService = authService;
        _userRepository = userRepository;
    }

    // POST: api/auth/register
    [HttpPost("register")]
    [AllowAnonymous]
    public async Task<IActionResult> Register(
        [FromBody] RegisterDto dto)
    {
        try
        {
            var result = await _authService
                .RegisterAsync(dto);

            return StatusCode(201, new
            {
                message = "Register successfully.",
                data = result
            });
        }
        catch (InvalidOperationException)
        {
            return Conflict(new
            {
                message = "Email already exists."
            });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new
            {
                message = ex.Message
            });
        }
    }

    // POST: api/auth/register-partner
    [HttpPost("register-partner")]
    [AllowAnonymous]
    public async Task<IActionResult> RegisterPartner(
        [FromBody] RegisterPartnerDto dto)
    {
        try
        {
            var result = await _authService
                .RegisterPartnerAsync(dto);

            return StatusCode(201, new
            {
                message = "Partner registered successfully.",
                data = result
            });
        }
        catch (InvalidOperationException)
        {
            return Conflict(new
            {
                message = "Email already exists."
            });
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new
            {
                message = ex.Message
            });
        }
    }

    // POST: api/auth/login
    [HttpPost("login")]
    [AllowAnonymous]
    public async Task<IActionResult> Login(
        [FromBody] LoginDto dto)
    {
        try
        {
            var result = await _authService
                .LoginAsync(dto);

            return Ok(new
            {
                message = "Login successfully.",
                data = result
            });
        }
        catch (UnauthorizedAccessException ex)
        {
            return Unauthorized(new
            {
                message = ex.Message
            });
        }
    }

    // GET: api/auth/me
    [HttpGet("me")]
    [Authorize]
    public async Task<IActionResult> Me()
    {
        var userId = User.FindFirstValue(
            ClaimTypes.NameIdentifier);

        if (!Guid.TryParse(userId, out var id))
        {
            return Unauthorized();
        }

        var profile = await _authService.GetProfileAsync(id);

        if (profile == null)
        {
            return Unauthorized();
        }

        return Ok(profile);
    }

    // PUT: api/auth/me
    [HttpPut("me")]
    [Authorize]
    public async Task<IActionResult> UpdateMe(
        [FromBody] UpdateProfileDto dto)
    {
        var userId = User.FindFirstValue(
            ClaimTypes.NameIdentifier);

        if (!Guid.TryParse(userId, out var id))
        {
            return Unauthorized();
        }

        try
        {
            var result = await _authService.UpdateProfileAsync(id, dto);
            return Ok(result);
        }
        catch (UnauthorizedAccessException)
        {
            return Unauthorized();
        }
        catch (ArgumentException ex)
        {
            return BadRequest(new { message = ex.Message });
        }
    }
}