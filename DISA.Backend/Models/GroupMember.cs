using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class GroupMember
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid GroupTripId { get; set; }

    public GroupTrip GroupTrip { get; set; } = null!;

    public Guid UserId { get; set; }

    public User User { get; set; } = null!;

    [MaxLength(20)]
    public string Role { get; set; } = "Member";

    public bool IsSharingLocation { get; set; } = false;

    public bool IsActive { get; set; } = true;

    public DateTime JoinedAt { get; set; } = DateTime.UtcNow;

    public DateTime? LeftAt { get; set; }

    public MemberLocation? Location { get; set; }
}