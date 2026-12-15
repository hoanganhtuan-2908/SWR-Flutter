using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class User
{
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    [MaxLength(100)]
    public string FullName { get; set; } = string.Empty;

    [Required]
    [MaxLength(255)]
    public string Email { get; set; } = string.Empty;

    [Required]
    public string PasswordHash { get; set; } = string.Empty;

    [MaxLength(20)]
    public string? PhoneNumber { get; set; }

    public string? AvatarUrl { get; set; }

    [MaxLength(30)]
    public string Role { get; set; } = "Traveler";

    public bool IsActive { get; set; } = true;

    public int RewardPoints { get; set; } = 500;

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime? UpdatedAt { get; set; }

    public PartnerProfile? PartnerProfile { get; set; }

    public ICollection<Itinerary> Itineraries { get; set; }
        = new List<Itinerary>();

    public ICollection<GroupMember> GroupMembers { get; set; }
        = new List<GroupMember>();

    public ICollection<UserVoucher> UserVouchers { get; set; }
        = new List<UserVoucher>();
}