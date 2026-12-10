using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class GroupAlert
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid GroupTripId { get; set; }

    public GroupTrip GroupTrip { get; set; } = null!;

    public Guid GroupMemberId { get; set; }

    public GroupMember GroupMember { get; set; } = null!;

    [MaxLength(50)]
    public string AlertType { get; set; } = "DistanceExceeded";

    public double DistanceMeters { get; set; }

    [MaxLength(500)]
    public string Message { get; set; } = string.Empty;

    public bool IsResolved { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime? ResolvedAt { get; set; }
}