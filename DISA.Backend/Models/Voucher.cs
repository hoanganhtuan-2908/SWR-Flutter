using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class Voucher
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid PartnerId { get; set; }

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

    public decimal DiscountValue { get; set; }

    public int PointsCost { get; set; } = 100;

    public int QuantityTotal { get; set; } = 100;

    public int QuantityRedeemed { get; set; }

    public DateTime ValidFrom { get; set; } = DateTime.UtcNow;

    public DateTime ValidTo { get; set; } = DateTime.UtcNow.AddMonths(3);

    [Required]
    [MaxLength(30)]
    public string ModerationStatus { get; set; } = "Draft";

    [MaxLength(500)]
    public string? ModerationNote { get; set; }

    public bool IsActive { get; set; } = true;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime? UpdatedAt { get; set; }

    public PartnerProfile Partner { get; set; } = null!;

    public PartnerPlace? Place { get; set; }

    public ICollection<UserVoucher> UserVouchers { get; set; }
        = new List<UserVoucher>();
}
