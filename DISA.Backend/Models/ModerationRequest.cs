using System.ComponentModel.DataAnnotations;

namespace DISA.Backend.Models;

public class ModerationRequest
{
    public Guid Id { get; set; } = Guid.NewGuid();

    public Guid PartnerId { get; set; }

    [Required]
    [MaxLength(30)]
    public string TargetType { get; set; } = "General";

    public Guid? TargetId { get; set; }

    [Required]
    [MaxLength(200)]
    public string Title { get; set; } = string.Empty;

    public string? Content { get; set; }

    [Required]
    [MaxLength(30)]
    public string Status { get; set; } = "Pending";

    [MaxLength(500)]
    public string? ReviewerNote { get; set; }

    public DateTime SubmittedAt { get; set; } = DateTime.UtcNow;

    public DateTime? ReviewedAt { get; set; }

    public PartnerProfile Partner { get; set; } = null!;
}
