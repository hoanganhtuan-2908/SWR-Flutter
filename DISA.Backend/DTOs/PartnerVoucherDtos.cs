using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.DTOs;

public class RegisterPartnerDto
{
    [Required]
    [MaxLength(100)]
    public string FullName { get; set; } = string.Empty;

    [Required]
    [EmailAddress]
    [MaxLength(255)]
    public string Email { get; set; } = string.Empty;

    [Required]
    [MinLength(8)]
    public string Password { get; set; } = string.Empty;

    [Required]
    [Compare("Password")]
    public string ConfirmPassword { get; set; } = string.Empty;

    [MaxLength(20)]
    public string? PhoneNumber { get; set; }

    [Required]
    [MaxLength(200)]
    public string BusinessName { get; set; } = string.Empty;

    public string? Description { get; set; }

    [MaxLength(300)]
    public string? Address { get; set; }
}

public class UpdateProfileDto
{
    [Required]
    [MaxLength(100)]
    public string FullName { get; set; } = string.Empty;

    [MaxLength(20)]
    public string? PhoneNumber { get; set; }

    public string? AvatarUrl { get; set; }

    [MaxLength(200)]
    public string? BusinessName { get; set; }

    public string? Description { get; set; }

    [MaxLength(300)]
    public string? Address { get; set; }
}

public class UpsertPartnerPlaceDto
{
    [Required]
    [MaxLength(200)]
    public string Name { get; set; } = string.Empty;

    [Required]
    [MaxLength(120)]
    public string Region { get; set; } = string.Empty;

    [MaxLength(300)]
    public string? Address { get; set; }

    public string? Description { get; set; }

    [MaxLength(60)]
    public string Category { get; set; } = "Điểm đến";

    public string? ImageUrl { get; set; }

    public double? Latitude { get; set; }

    public double? Longitude { get; set; }
}

public class PartnerPlaceResponseDto
{
    public Guid Id { get; set; }
    public Guid PartnerId { get; set; }
    public string PartnerName { get; set; } = string.Empty;
    public string Name { get; set; } = string.Empty;
    public string Region { get; set; } = string.Empty;
    public string? Address { get; set; }
    public string? Description { get; set; }
    public string Category { get; set; } = string.Empty;
    public string? ImageUrl { get; set; }
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }
    public string ModerationStatus { get; set; } = string.Empty;
    public string? ModerationNote { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? UpdatedAt { get; set; }
}

public class UpsertVoucherDto
{
    public Guid? PlaceId { get; set; }

    [Required]
    [MaxLength(40)]
    public string Code { get; set; } = string.Empty;

    [Required]
    [MaxLength(200)]
    public string Title { get; set; } = string.Empty;

    public string? Description { get; set; }

    [Required]
    [MaxLength(20)]
    public string DiscountType { get; set; } = "Percent";

    [Range(0.01, 100000000)]
    public decimal DiscountValue { get; set; }

    [Range(0, 1000000)]
    public int PointsCost { get; set; } = 100;

    [Range(1, 1000000)]
    public int QuantityTotal { get; set; } = 100;

    public DateTime ValidFrom { get; set; } = DateTime.UtcNow;

    public DateTime ValidTo { get; set; } = DateTime.UtcNow.AddMonths(3);

    public bool IsActive { get; set; } = true;
}

public class VoucherResponseDto
{
    public Guid Id { get; set; }
    public Guid PartnerId { get; set; }
    public string PartnerName { get; set; } = string.Empty;
    public Guid? PlaceId { get; set; }
    public string? PlaceName { get; set; }
    public string Code { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string DiscountType { get; set; } = string.Empty;
    public decimal DiscountValue { get; set; }
    public int PointsCost { get; set; }
    public int QuantityTotal { get; set; }
    public int QuantityRedeemed { get; set; }
    public int QuantityRemaining { get; set; }
    public DateTime ValidFrom { get; set; }
    public DateTime ValidTo { get; set; }
    public string ModerationStatus { get; set; } = string.Empty;
    public string? ModerationNote { get; set; }
    public bool IsActive { get; set; }
    public DateTime CreatedAt { get; set; }
}

public class RedeemVoucherDto
{
    public Guid? ItineraryId { get; set; }
}

public class AttachVoucherItineraryDto
{
    public Guid? ItineraryId { get; set; }
}

public class UserVoucherResponseDto
{
    public Guid Id { get; set; }
    public Guid VoucherId { get; set; }
    public string VoucherCode { get; set; } = string.Empty;
    public string VoucherTitle { get; set; } = string.Empty;
    public string PartnerName { get; set; } = string.Empty;
    public string? PlaceName { get; set; }
    public string DiscountType { get; set; } = string.Empty;
    public decimal DiscountValue { get; set; }
    public int PointsCost { get; set; }
    public DateTime ValidTo { get; set; }
    public Guid UserId { get; set; }
    public string TravelerName { get; set; } = string.Empty;
    public string TravelerEmail { get; set; } = string.Empty;
    public Guid? ItineraryId { get; set; }
    public string? ItineraryTitle { get; set; }
    public string RedemptionCode { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public DateTime RedeemedAt { get; set; }
    public DateTime? UsedAt { get; set; }
}

public class ConfirmVoucherDto
{
    [Required]
    [MaxLength(40)]
    public string RedemptionCode { get; set; } = string.Empty;
}

public class VoucherUsageStatsResponseDto
{
    public int TotalVouchers { get; set; }
    public int ApprovedVouchers { get; set; }
    public int TotalRedeemed { get; set; }
    public int TotalUsed { get; set; }
    public List<UserVoucherResponseDto> RecentUsages { get; set; } = new();
}

public class CreateModerationRequestDto
{
    [Required]
    [MaxLength(200)]
    public string Title { get; set; } = string.Empty;

    [Required]
    public string Content { get; set; } = string.Empty;
}

public class ReviewModerationDto
{
    public bool Approved { get; set; }

    [MaxLength(500)]
    public string? ReviewerNote { get; set; }
}

public class ModerationRequestResponseDto
{
    public Guid Id { get; set; }
    public Guid PartnerId { get; set; }
    public string PartnerName { get; set; } = string.Empty;
    public string TargetType { get; set; } = string.Empty;
    public Guid? TargetId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Content { get; set; }
    public string Status { get; set; } = string.Empty;
    public string? ReviewerNote { get; set; }
    public DateTime SubmittedAt { get; set; }
    public DateTime? ReviewedAt { get; set; }
}

public class PartnerSummaryResponseDto
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public string OwnerName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string BusinessName { get; set; } = string.Empty;
    public string? Description { get; set; }
    public string? Address { get; set; }
    public string? ContactPhone { get; set; }
    public string ApprovalStatus { get; set; } = string.Empty;
    public string? ReviewNote { get; set; }
    public int PlaceCount { get; set; }
    public int VoucherCount { get; set; }
    public DateTime CreatedAt { get; set; }
    public DateTime? ReviewedAt { get; set; }
}
