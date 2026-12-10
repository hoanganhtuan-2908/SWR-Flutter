using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.DTOs;

public class CreateGroupTripDto
{
    [Required]
    public Guid ItineraryId { get; set; }

    [Required]
    [StringLength(200, MinimumLength = 2)]
    public string Name { get; set; } = string.Empty;

    [MaxLength(1000)]
    public string? Description { get; set; }

    [Range(2, 50)]
    public int MaxMembers { get; set; } = 20;

    [Range(50, 10000)]
    public double DistanceLimitMeters { get; set; } = 500;
}