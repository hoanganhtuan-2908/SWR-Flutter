using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class Itinerary
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid UserId { get; set; }

    public User User { get; set; } = null!;

    [Required]
    [MaxLength(200)]
    public string Title { get; set; } = string.Empty;

    [Required]
    [MaxLength(200)]
    public string Destination { get; set; } = string.Empty;

    public string? Description { get; set; }

    public DateTime StartDate { get; set; }

    public DateTime EndDate { get; set; }

    public decimal Budget { get; set; }

    public string? Preferences { get; set; }

    [MaxLength(30)]
    public string TravelType { get; set; } = "Individual";

    [MaxLength(30)]
    public string Status { get; set; } = "Draft";

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public DateTime? UpdatedAt { get; set; }

    public ICollection<ItineraryItem> Items { get; set; }
        = new List<ItineraryItem>();
}