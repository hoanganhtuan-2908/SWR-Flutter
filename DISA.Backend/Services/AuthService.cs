using System.Text;
using DISA.Backend.DTOs;
using DISA.Backend.Models;
using DISA.Backend.Repositories;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace DISA.Backend.Services;

public class AuthService
{
    private readonly UserRepository _userRepository;
    private readonly JwtService _jwtService;

    public AuthService(
        UserRepository userRepository,
        JwtService jwtService)
    {
        _userRepository = userRepository;
        _jwtService = jwtService;
    }

    // REGISTER
    public async Task<AuthResponseDto> RegisterAsync(
        RegisterDto dto)
    {
        var email = dto.Email.Trim().ToLowerInvariant();
        var fullName = dto.FullName.Trim();

        if (fullName.Length < 2)
        {
            throw new ArgumentException(
                "Full name is invalid.");
        }

        if (Encoding.UTF8.GetByteCount(dto.Password) > 72)
        {
            throw new ArgumentException(
                "Password must not exceed 72 bytes.");
        }

        var emailExists = await _userRepository
            .EmailExistsAsync(email);

        if (emailExists)
        {
            throw new InvalidOperationException(
                "Email already exists.");
        }

        var user = new User
        {
            Id = Guid.NewGuid(),

            FullName = fullName,

            Email = email,

            PasswordHash = BCrypt.Net.BCrypt
                .HashPassword(dto.Password, 12),

            PhoneNumber = dto.PhoneNumber,

            Role = "Traveler",

            IsActive = true,

            CreatedAt = DateTime.UtcNow
        };

        try
        {
            await _userRepository.AddAsync(user);
        }
        catch (DbUpdateException ex)
            when (ex.InnerException is SqlException sql
                  && (sql.Number == 2601 || sql.Number == 2627))
        {
            throw new InvalidOperationException(
                "Email already exists.");
        }

        return GenerateAuthResponse(user);
    }

    // LOGIN
    public async Task<AuthResponseDto> LoginAsync(
        LoginDto dto)
    {
        var email = dto.Email.Trim().ToLowerInvariant();

        if (Encoding.UTF8.GetByteCount(dto.Password) > 72)
        {
            throw new UnauthorizedAccessException(
                "Invalid email or password.");
        }

        var user = await _userRepository
            .GetByEmailAsync(email);

        if (user == null || !user.IsActive)
        {
            throw new UnauthorizedAccessException(
                "Invalid email or password.");
        }

        var isValidPassword = BCrypt.Net.BCrypt.Verify(
            dto.Password,
            user.PasswordHash);

        if (!isValidPassword)
        {
            throw new UnauthorizedAccessException(
                "Invalid email or password.");
        }

        return GenerateAuthResponse(user);
    }

    // AUTH RESPONSE
    private AuthResponseDto GenerateAuthResponse(User user)
    {
        var (token, expiresAt) =
            _jwtService.GenerateAccessToken(user);

        return new AuthResponseDto
        {
            UserId = user.Id,

            FullName = user.FullName,

            Email = user.Email,

            Role = user.Role,

            AccessToken = token,

            ExpiresAt = expiresAt
        };
    }
}