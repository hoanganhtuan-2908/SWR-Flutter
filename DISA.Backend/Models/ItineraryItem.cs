using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class ItineraryItem
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid ItineraryId { get; set; }

    public Itinerary Itinerary { get; set; } = null!;

    [Required]
    [MaxLength(200)]
    public string PlaceName { get; set; } = string.Empty;

    public string? Address { get; set; }

    public string? Description { get; set; }

    public string? ImageUrl { get; set; }

    public double? Latitude { get; set; }

    public double? Longitude { get; set; }

    public int DayNumber { get; set; } = 1;

    public int SortOrder { get; set; }

    public TimeSpan? StartTime { get; set; }

    public TimeSpan? EndTime { get; set; }

    public decimal EstimatedCost { get; set; }

    public bool IsCompleted { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
}