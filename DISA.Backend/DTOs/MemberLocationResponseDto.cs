namespace DISA.Backend.DTOs;

public class MemberLocationResponseDto
{
    public Guid GroupMemberId { get; set; }

    public Guid UserId { get; set; }

    public string FullName { get; set; } = string.Empty;

    public string? AvatarUrl { get; set; }

    public string Role { get; set; } = string.Empty;

    public bool IsSharingLocation { get; set; }

    public double? Latitude { get; set; }

    public double? Longitude { get; set; }

    public double? Accuracy { get; set; }

    public double? DistanceFromLeader { get; set; }

    public double? DistanceFromMe { get; set; }

    public bool IsOutOfRange { get; set; }

    public bool IsStale { get; set; }

    public DateTime? UpdatedAt { get; set; }

    public string LocationStatus { get; set; } = string.Empty;
}