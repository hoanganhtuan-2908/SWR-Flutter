using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.DTOs;

public class ItineraryItemDto
{
    [Required]
    [MaxLength(200)]
    public string PlaceName { get; set; } = string.Empty;

    public string? Address { get; set; }

    public string? Description { get; set; }

    public string? ImageUrl { get; set; }

    [Range(-90, 90)]
    public double? Latitude { get; set; }

    [Range(-180, 180)]
    public double? Longitude { get; set; }

    [Range(1, 365)]
    public int DayNumber { get; set; } = 1;

    [Range(0, 10000)]
    public int SortOrder { get; set; }

    public TimeSpan? StartTime { get; set; }

    public TimeSpan? EndTime { get; set; }

    [Range(0, 1000000000)]
    public decimal EstimatedCost { get; set; }
}