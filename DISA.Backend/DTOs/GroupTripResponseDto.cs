namespace DISA.Backend.DTOs;

public class GroupTripResponseDto
{
    public Guid Id { get; set; }

    public Guid ItineraryId { get; set; }

    public Guid LeaderId { get; set; }

    public string LeaderName { get; set; } = string.Empty;

    public string Name { get; set; } = string.Empty;

    public string? Description { get; set; }

    public string Destination { get; set; } = string.Empty;

    public string InviteCode { get; set; } = string.Empty;

    public string Status { get; set; } = string.Empty;

    public int MaxMembers { get; set; }

    public int MemberCount { get; set; }

    public double DistanceLimitMeters { get; set; }

    public DateTime CreatedAt { get; set; }

    public DateTime? StartedAt { get; set; }

    public DateTime? EndedAt { get; set; }

    public List<ItineraryItemDto> Items { get; set; }
        = new();

    public List<GroupMemberResponseDto> Members { get; set; }
        = new();
}