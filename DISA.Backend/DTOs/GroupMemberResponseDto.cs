namespace DISA.Backend.DTOs;

public class GroupMemberResponseDto
{
    public Guid Id { get; set; }

    public Guid UserId { get; set; }

    public string FullName { get; set; } = string.Empty;

    public string? AvatarUrl { get; set; }

    public string Role { get; set; } = string.Empty;

    public bool IsSharingLocation { get; set; }

    public DateTime JoinedAt { get; set; }
}