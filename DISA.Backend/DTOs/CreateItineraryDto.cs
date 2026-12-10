using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.DTOs;

public class CreateItineraryDto
{
    [Required]
    [MaxLength(200)]
    public string Title { get; set; } = string.Empty;

    [Required]
    [MaxLength(200)]
    public string Destination { get; set; } = string.Empty;

    public string? Description { get; set; }

    public DateTime StartDate { get; set; }

    public DateTime EndDate { get; set; }

    [Range(0, 1000000000)]
    public decimal Budget { get; set; }

    public string? Preferences { get; set; }

    [RegularExpression("^(Individual|Group)$")]
    public string TravelType { get; set; } = "Individual";

    [Required]
    [MaxLength(200)]
    public List<ItineraryItemDto> Items { get; set; }
        = new();
}