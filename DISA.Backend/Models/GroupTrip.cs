using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class GroupTrip
{
    public Guid Id { get; set; } = Guid.NewGuid();

    [Required]
    [MaxLength(200)]
    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }

    public Guid LeaderId { get; set; }

    public User Leader { get; set; } = null!;

    public Guid ItineraryId { get; set; }

    public Itinerary Itinerary { get; set; } = null!;

    [Required]
    [MaxLength(12)]
    public string InviteCode { get; set; } = string.Empty;

    public int MaxMembers { get; set; } = 20;

    public double DistanceLimitMeters { get; set; } = 500;

    [MaxLength(30)]
    public string Status { get; set; } = "Waiting";

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime? StartedAt { get; set; }

    public DateTime? EndedAt { get; set; }

    public ICollection<GroupMember> Members { get; set; }
        = new List<GroupMember>();
}