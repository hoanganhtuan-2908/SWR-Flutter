using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class PartnerPlace
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid PartnerId { get; set; }

    [Required]
    [MaxLength(200)]
    public string Name { get; set; } = string.Empty;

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

    [Required]
    [MaxLength(30)]
    public string ModerationStatus { get; set; } = "Draft";

    [MaxLength(500)]
    public string? ModerationNote { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime? UpdatedAt { get; set; }

    public PartnerProfile Partner { get; set; } = null!;

    public ICollection<Voucher> Vouchers { get; set; }
        = new List<Voucher>();
}
