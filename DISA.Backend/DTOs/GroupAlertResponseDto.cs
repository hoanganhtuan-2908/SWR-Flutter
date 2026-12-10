namespace DISA.Backend.DTOs;

public class GroupAlertResponseDto
{
    public Guid Id { get; set; }

    public Guid GroupTripId { get; set; }

    public Guid GroupMemberId { get; set; }

    public string FullName { get; set; } = string.Empty;

    public string AlertType { get; set; } = string.Empty;

    public double DistanceMeters { get; set; }

    public string Message { get; set; } = string.Empty;

    public bool IsResolved { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime? ResolvedAt { get; set; }
}