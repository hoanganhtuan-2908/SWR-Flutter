namespace DISA.Backend.Models;

public class MemberLocation
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid GroupMemberId { get; set; }

    public GroupMember GroupMember { get; set; } = null!;

    public double Latitude { get; set; }

    public double Longitude { get; set; }

    public double Accuracy { get; set; }

    public double? Speed { get; set; }

    public double? Heading { get; set; }

    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}