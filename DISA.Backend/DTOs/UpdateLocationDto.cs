using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.DTOs;

public class UpdateLocationDto
{
    [Required]
    [Range(-90, 90)]
    public double? Latitude { get; set; }

    [Required]
    [Range(-180, 180)]
    public double? Longitude { get; set; }

    [Required]
    [Range(0, 100000)]
    public double? Accuracy { get; set; }

    [Range(0, 500)]
    public double? Speed { get; set; }

    [Range(0, 360)]
    public double? Heading { get; set; }
}