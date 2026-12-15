using System.Text;
using DISA.Backend.Data;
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
    private readonly AppDbContext _db;

    public AuthService(
        UserRepository userRepository,
        JwtService jwtService,
        AppDbContext db)
    {
        _userRepository = userRepository;
        _jwtService = jwtService;
        _db = db;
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

    // REGISTER PARTNER
    public async Task<AuthResponseDto> RegisterPartnerAsync(
        RegisterPartnerDto dto)
    {
        var email = dto.Email.Trim().ToLowerInvariant();
        var fullName = dto.FullName.Trim();
        var businessName = dto.BusinessName.Trim();

        if (fullName.Length < 2 || businessName.Length < 2)
        {
            throw new ArgumentException(
                "Full name and business name are required.");
        }

        if (Encoding.UTF8.GetByteCount(dto.Password) > 72)
        {
            throw new ArgumentException(
                "Password must not exceed 72 bytes.");
        }

        if (await _userRepository.EmailExistsAsync(email))
        {
            throw new InvalidOperationException(
                "Email already exists.");
        }

        var now = DateTime.UtcNow;
        var user = new User
        {
            Id = Guid.NewGuid(),
            FullName = fullName,
            Email = email,
            PasswordHash = BCrypt.Net.BCrypt.HashPassword(dto.Password, 12),
            PhoneNumber = dto.PhoneNumber?.Trim(),
            Role = "Partner",
            IsActive = true,
            RewardPoints = 0,
            CreatedAt = now
        };

        var partnerProfile = new PartnerProfile
        {
            Id = Guid.NewGuid(),
            UserId = user.Id,
            BusinessName = businessName,
            Description = dto.Description?.Trim(),
            Address = dto.Address?.Trim(),
            ContactPhone = dto.PhoneNumber?.Trim(),
            ApprovalStatus = "Pending",
            CreatedAt = now
        };

        var request = new ModerationRequest
        {
            Id = Guid.NewGuid(),
            PartnerId = partnerProfile.Id,
            TargetType = "PartnerProfile",
            TargetId = partnerProfile.Id,
            Title = $"Đăng ký đối tác: {businessName}",
            Content = $"{fullName} ({email}) • {dto.Address ?? "Chưa cập nhật địa chỉ"}\n{dto.Description ?? ""}".Trim(),
            Status = "Pending",
            SubmittedAt = now
        };

        _db.Users.Add(user);
        _db.PartnerProfiles.Add(partnerProfile);
        _db.ModerationRequests.Add(request);

        try
        {
            await _db.SaveChangesAsync();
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

    // UPDATE PROFILE
    public async Task<object> UpdateProfileAsync(
        Guid userId,
        UpdateProfileDto dto)
    {
        var user = await _db.Users
            .Include(x => x.PartnerProfile)
            .FirstOrDefaultAsync(x => x.Id == userId && x.IsActive)
            ?? throw new UnauthorizedAccessException("Tài khoản không hợp lệ.");

        var fullName = dto.FullName.Trim();
        if (fullName.Length < 2)
        {
            throw new ArgumentException("Họ tên phải có ít nhất 2 ký tự.");
        }

        user.FullName = fullName;
        user.PhoneNumber = dto.PhoneNumber?.Trim();
        user.AvatarUrl = dto.AvatarUrl?.Trim();
        user.UpdatedAt = DateTime.UtcNow;

        if (user.PartnerProfile != null)
        {
            if (!string.IsNullOrWhiteSpace(dto.BusinessName))
            {
                user.PartnerProfile.BusinessName = dto.BusinessName.Trim();
            }
            user.PartnerProfile.Description = dto.Description?.Trim();
            user.PartnerProfile.Address = dto.Address?.Trim();
            user.PartnerProfile.ContactPhone = dto.PhoneNumber?.Trim();
        }

        await _db.SaveChangesAsync();
        return BuildProfilePayload(user);
    }

    public async Task<object?> GetProfileAsync(Guid userId)
    {
        var user = await _db.Users
            .AsNoTracking()
            .Include(x => x.PartnerProfile)
            .FirstOrDefaultAsync(x => x.Id == userId && x.IsActive);

        return user == null ? null : BuildProfilePayload(user);
    }

    private static object BuildProfilePayload(User user) => new
    {
        user.Id,
        user.FullName,
        user.Email,
        user.PhoneNumber,
        user.AvatarUrl,
        user.Role,
        user.RewardPoints,
        user.CreatedAt,
        PartnerProfile = user.PartnerProfile == null
            ? null
            : new
            {
                user.PartnerProfile.Id,
                user.PartnerProfile.BusinessName,
                user.PartnerProfile.Description,
                user.PartnerProfile.Address,
                user.PartnerProfile.ContactPhone,
                user.PartnerProfile.ApprovalStatus,
                user.PartnerProfile.ReviewNote
            }
    };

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