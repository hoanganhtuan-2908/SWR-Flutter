using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.DTOs;

public class JoinGroupTripDto
{
    [Required]
    [StringLength(12, MinimumLength = 6)]
    public string InviteCode { get; set; } = string.Empty;
}