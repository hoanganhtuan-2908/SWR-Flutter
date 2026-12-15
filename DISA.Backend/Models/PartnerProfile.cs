using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class PartnerProfile
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid UserId { get; set; }

    [Required]
    [MaxLength(200)]
    public string BusinessName { get; set; } = string.Empty;

    public string? Description { get; set; }

    [MaxLength(300)]
    public string? Address { get; set; }

    [MaxLength(20)]
    public string? ContactPhone { get; set; }

    [Required]
    [MaxLength(30)]
    public string ApprovalStatus { get; set; } = "Pending";

    [MaxLength(500)]
    public string? ReviewNote { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime? ReviewedAt { get; set; }

    public User User { get; set; } = null!;

    public ICollection<PartnerPlace> Places { get; set; }
        = new List<PartnerPlace>();

    public ICollection<Voucher> Vouchers { get; set; }
        = new List<Voucher>();

    public ICollection<ModerationRequest> ModerationRequests { get; set; }
        = new List<ModerationRequest>();
}
