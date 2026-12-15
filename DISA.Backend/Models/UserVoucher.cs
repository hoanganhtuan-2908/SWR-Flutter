using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class UserVoucher
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid VoucherId { get; set; }

    public Guid UserId { get; set; }

    public Guid? ItineraryId { get; set; }

    [Required]
    [MaxLength(40)]
    public string RedemptionCode { get; set; } = string.Empty;

    [Required]
    [MaxLength(20)]
    public string Status { get; set; } = "Redeemed";

    public DateTime RedeemedAt { get; set; } = DateTime.UtcNow;

    public DateTime? UsedAt { get; set; }

    public Guid? ConfirmedByPartnerId { get; set; }

    public Voucher Voucher { get; set; } = null!;

    public User User { get; set; } = null!;

    public Itinerary? Itinerary { get; set; }
}
