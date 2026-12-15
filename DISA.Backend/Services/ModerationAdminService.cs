using DISA.Backend.Data;
using DISA.Backend.DTOs;
using Microsoft.EntityFrameworkCore;

namespace DISA.Backend.Services;

public class ModerationAdminService
{
    private readonly AppDbContext _db;

    public ModerationAdminService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<List<ModerationRequestResponseDto>> GetAllModerationRequestsAsync()
    {
        var list = await _db.ModerationRequests
            .AsNoTracking()
            .Include(x => x.Partner)
            .OrderByDescending(x => x.SubmittedAt)
            .ToListAsync();

        return list.Select(r => PartnerService.MapModeration(r, r.Partner.BusinessName)).ToList();
    }

    public async Task<ModerationRequestResponseDto> ReviewRequestAsync(Guid requestId, ReviewModerationDto dto)
    {
        var req = await _db.ModerationRequests
            .Include(x => x.Partner)
            .FirstOrDefaultAsync(x => x.Id == requestId)
            ?? throw new KeyNotFoundException("Không tìm thấy yêu cầu kiểm duyệt.");

        var status = dto.Approved ? "Approved" : "Rejected";
        var note = dto.ReviewerNote?.Trim();
        var now = DateTime.UtcNow;

        req.Status = status;
        req.ReviewerNote = note;
        req.ReviewedAt = now;

        if (req.TargetType == "Place" && req.TargetId.HasValue)
        {
            var place = await _db.PartnerPlaces.FirstOrDefaultAsync(x => x.Id == req.TargetId.Value);
            if (place != null)
            {
                place.ModerationStatus = status;
                place.ModerationNote = note;
                place.UpdatedAt = now;
            }
        }
        else if (req.TargetType == "Voucher" && req.TargetId.HasValue)
        {
            var voucher = await _db.Vouchers.FirstOrDefaultAsync(x => x.Id == req.TargetId.Value);
            if (voucher != null)
            {
                voucher.ModerationStatus = status;
                voucher.ModerationNote = note;
                voucher.UpdatedAt = now;
            }
        }
        else if (req.TargetType == "PartnerProfile")
        {
            req.Partner.ApprovalStatus = status;
            req.Partner.ReviewNote = note;
            req.Partner.ReviewedAt = now;
        }

        await _db.SaveChangesAsync();
        return PartnerService.MapModeration(req, req.Partner.BusinessName);
    }

    public async Task<List<PartnerSummaryResponseDto>> GetPartnersAsync()
    {
        var partners = await _db.PartnerProfiles
            .AsNoTracking()
            .Include(x => x.User)
            .Include(x => x.Places)
            .Include(x => x.Vouchers)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();

        return partners.Select(MapPartnerSummary).ToList();
    }

    public async Task<PartnerSummaryResponseDto> ReviewPartnerAsync(Guid partnerId, ReviewModerationDto dto)
    {
        var partner = await _db.PartnerProfiles
            .Include(x => x.User)
            .Include(x => x.Places)
            .Include(x => x.Vouchers)
            .FirstOrDefaultAsync(x => x.Id == partnerId)
            ?? throw new KeyNotFoundException("Không tìm thấy đối tác.");

        var status = dto.Approved ? "Approved" : "Rejected";
        var note = dto.ReviewerNote?.Trim();
        var now = DateTime.UtcNow;

        partner.ApprovalStatus = status;
        partner.ReviewNote = note;
        partner.ReviewedAt = now;

        var pendingProfileReqs = await _db.ModerationRequests
            .Where(x => x.PartnerId == partner.Id && x.TargetType == "PartnerProfile" && x.Status == "Pending")
            .ToListAsync();

        foreach (var req in pendingProfileReqs)
        {
            req.Status = status;
            req.ReviewerNote = note;
            req.ReviewedAt = now;
        }

        await _db.SaveChangesAsync();
        return MapPartnerSummary(partner);
    }

    private static PartnerSummaryResponseDto MapPartnerSummary(Models.PartnerProfile p) => new()
    {
        Id = p.Id,
        UserId = p.UserId,
        OwnerName = p.User.FullName,
        Email = p.User.Email,
        BusinessName = p.BusinessName,
        Description = p.Description,
        Address = p.Address,
        ContactPhone = p.ContactPhone,
        ApprovalStatus = p.ApprovalStatus,
        ReviewNote = p.ReviewNote,
        PlaceCount = p.Places.Count,
        VoucherCount = p.Vouchers.Count,
        CreatedAt = p.CreatedAt,
        ReviewedAt = p.ReviewedAt
    };
}
