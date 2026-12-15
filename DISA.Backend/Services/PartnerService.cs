using DISA.Backend.Data;
using DISA.Backend.DTOs;
using DISA.Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace DISA.Backend.Services;

public class PartnerService
{
    private readonly AppDbContext _db;

    public PartnerService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<PartnerProfile> RequirePartnerAsync(Guid userId)
    {
        var partner = await _db.PartnerProfiles
            .Include(x => x.User)
            .FirstOrDefaultAsync(x => x.UserId == userId);

        if (partner == null)
        {
            throw new KeyNotFoundException("Không tìm thấy hồ sơ đối tác.");
        }

        return partner;
    }

    // ==========================
    // PLACES
    // ==========================
    public async Task<List<PartnerPlaceResponseDto>> GetMyPlacesAsync(Guid userId)
    {
        var partner = await RequirePartnerAsync(userId);
        var places = await _db.PartnerPlaces
            .AsNoTracking()
            .Where(x => x.PartnerId == partner.Id)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();

        return places.Select(p => MapPlace(p, partner.BusinessName)).ToList();
    }

    public async Task<List<PartnerPlaceResponseDto>> GetPublicApprovedPlacesAsync()
    {
        var places = await _db.PartnerPlaces
            .AsNoTracking()
            .Include(x => x.Partner)
            .Where(x => x.ModerationStatus == "Approved" && x.Partner.ApprovalStatus == "Approved")
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();

        return places.Select(p => MapPlace(p, p.Partner.BusinessName)).ToList();
    }

    public async Task<PartnerPlaceResponseDto> CreatePlaceAsync(Guid userId, UpsertPartnerPlaceDto dto)
    {
        var partner = await RequirePartnerAsync(userId);
        ValidatePlace(dto);

        var place = new PartnerPlace
        {
            Id = Guid.NewGuid(),
            PartnerId = partner.Id,
            Name = dto.Name.Trim(),
            Region = dto.Region.Trim(),
            Address = dto.Address?.Trim(),
            Description = dto.Description?.Trim(),
            Category = string.IsNullOrWhiteSpace(dto.Category) ? "Điểm đến" : dto.Category.Trim(),
            ImageUrl = dto.ImageUrl?.Trim(),
            Latitude = dto.Latitude,
            Longitude = dto.Longitude,
            ModerationStatus = "Draft",
            CreatedAt = DateTime.UtcNow
        };

        _db.PartnerPlaces.Add(place);
        await _db.SaveChangesAsync();

        return MapPlace(place, partner.BusinessName);
    }

    public async Task<PartnerPlaceResponseDto> UpdatePlaceAsync(Guid userId, Guid placeId, UpsertPartnerPlaceDto dto)
    {
        var partner = await RequirePartnerAsync(userId);
        ValidatePlace(dto);

        var place = await _db.PartnerPlaces
            .FirstOrDefaultAsync(x => x.Id == placeId && x.PartnerId == partner.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy địa điểm.");

        place.Name = dto.Name.Trim();
        place.Region = dto.Region.Trim();
        place.Address = dto.Address?.Trim();
        place.Description = dto.Description?.Trim();
        place.Category = string.IsNullOrWhiteSpace(dto.Category) ? "Điểm đến" : dto.Category.Trim();
        place.ImageUrl = dto.ImageUrl?.Trim();
        place.Latitude = dto.Latitude;
        place.Longitude = dto.Longitude;
        place.ModerationStatus = "Draft";
        place.ModerationNote = null;
        place.UpdatedAt = DateTime.UtcNow;

        await _db.SaveChangesAsync();
        return MapPlace(place, partner.BusinessName);
    }

    public async Task DeletePlaceAsync(Guid userId, Guid placeId)
    {
        var partner = await RequirePartnerAsync(userId);
        var place = await _db.PartnerPlaces
            .FirstOrDefaultAsync(x => x.Id == placeId && x.PartnerId == partner.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy địa điểm.");

        _db.PartnerPlaces.Remove(place);
        await _db.SaveChangesAsync();
    }

    public async Task<PartnerPlaceResponseDto> SubmitPlaceAsync(Guid userId, Guid placeId)
    {
        var partner = await RequirePartnerAsync(userId);
        var place = await _db.PartnerPlaces
            .FirstOrDefaultAsync(x => x.Id == placeId && x.PartnerId == partner.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy địa điểm.");

        if (place.ModerationStatus == "Pending")
        {
            throw new InvalidOperationException("Địa điểm này đang chờ kiểm duyệt.");
        }

        place.ModerationStatus = "Pending";
        place.ModerationNote = null;
        place.UpdatedAt = DateTime.UtcNow;

        _db.ModerationRequests.Add(new ModerationRequest
        {
            Id = Guid.NewGuid(),
            PartnerId = partner.Id,
            TargetType = "Place",
            TargetId = place.Id,
            Title = $"Kiểm duyệt địa điểm: {place.Name}",
            Content = $"{place.Region} • {place.Address ?? "Chưa có địa chỉ"}\n{place.Description ?? ""}".Trim(),
            Status = "Pending",
            SubmittedAt = DateTime.UtcNow
        });

        await _db.SaveChangesAsync();
        return MapPlace(place, partner.BusinessName);
    }

    // ==========================
    // VOUCHERS
    // ==========================
    public async Task<List<VoucherResponseDto>> GetMyVouchersAsync(Guid userId)
    {
        var partner = await RequirePartnerAsync(userId);
        var vouchers = await _db.Vouchers
            .AsNoTracking()
            .Include(x => x.Place)
            .Where(x => x.PartnerId == partner.Id)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();

        return vouchers.Select(v => MapVoucher(v, partner.BusinessName)).ToList();
    }

    public async Task<VoucherResponseDto> CreateVoucherAsync(Guid userId, UpsertVoucherDto dto)
    {
        var partner = await RequirePartnerAsync(userId);
        var normalizedCode = ValidateVoucher(dto);

        if (await _db.Vouchers.AnyAsync(x => x.Code == normalizedCode))
        {
            throw new InvalidOperationException("Mã voucher đã tồn tại.");
        }

        PartnerPlace? place = null;
        if (dto.PlaceId.HasValue)
        {
            place = await _db.PartnerPlaces
                .FirstOrDefaultAsync(x => x.Id == dto.PlaceId.Value && x.PartnerId == partner.Id)
                ?? throw new ArgumentException("Địa điểm không thuộc đối tác của bạn.");
        }

        var voucher = new Voucher
        {
            Id = Guid.NewGuid(),
            PartnerId = partner.Id,
            PlaceId = place?.Id,
            Code = normalizedCode,
            Title = dto.Title.Trim(),
            Description = dto.Description?.Trim(),
            DiscountType = dto.DiscountType.Trim(),
            DiscountValue = dto.DiscountValue,
            PointsCost = dto.PointsCost,
            QuantityTotal = dto.QuantityTotal,
            QuantityRedeemed = 0,
            ValidFrom = dto.ValidFrom,
            ValidTo = dto.ValidTo,
            ModerationStatus = "Draft",
            IsActive = dto.IsActive,
            CreatedAt = DateTime.UtcNow
        };

        _db.Vouchers.Add(voucher);
        await _db.SaveChangesAsync();
        voucher.Place = place;

        return MapVoucher(voucher, partner.BusinessName);
    }

    public async Task<VoucherResponseDto> UpdateVoucherAsync(Guid userId, Guid voucherId, UpsertVoucherDto dto)
    {
        var partner = await RequirePartnerAsync(userId);
        var normalizedCode = ValidateVoucher(dto);

        var voucher = await _db.Vouchers
            .Include(x => x.Place)
            .FirstOrDefaultAsync(x => x.Id == voucherId && x.PartnerId == partner.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy voucher.");

        if (voucher.Code != normalizedCode && await _db.Vouchers.AnyAsync(x => x.Code == normalizedCode))
        {
            throw new InvalidOperationException("Mã voucher đã tồn tại.");
        }

        if (dto.QuantityTotal < voucher.QuantityRedeemed)
        {
            throw new ArgumentException("Tổng số lượng không được nhỏ hơn số lượng đã đổi.");
        }

        PartnerPlace? place = null;
        if (dto.PlaceId.HasValue)
        {
            place = await _db.PartnerPlaces
                .FirstOrDefaultAsync(x => x.Id == dto.PlaceId.Value && x.PartnerId == partner.Id)
                ?? throw new ArgumentException("Địa điểm không thuộc đối tác của bạn.");
        }

        voucher.PlaceId = place?.Id;
        voucher.Place = place;
        voucher.Code = normalizedCode;
        voucher.Title = dto.Title.Trim();
        voucher.Description = dto.Description?.Trim();
        voucher.DiscountType = dto.DiscountType.Trim();
        voucher.DiscountValue = dto.DiscountValue;
        voucher.PointsCost = dto.PointsCost;
        voucher.QuantityTotal = dto.QuantityTotal;
        voucher.ValidFrom = dto.ValidFrom;
        voucher.ValidTo = dto.ValidTo;
        voucher.IsActive = dto.IsActive;
        voucher.ModerationStatus = "Draft";
        voucher.ModerationNote = null;
        voucher.UpdatedAt = DateTime.UtcNow;

        await _db.SaveChangesAsync();
        return MapVoucher(voucher, partner.BusinessName);
    }

    public async Task DeleteVoucherAsync(Guid userId, Guid voucherId)
    {
        var partner = await RequirePartnerAsync(userId);
        var voucher = await _db.Vouchers
            .FirstOrDefaultAsync(x => x.Id == voucherId && x.PartnerId == partner.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy voucher.");

        if (await _db.UserVouchers.AnyAsync(x => x.VoucherId == voucher.Id))
        {
            throw new InvalidOperationException("Voucher đã có khách đổi, không thể xóa.");
        }

        _db.Vouchers.Remove(voucher);
        await _db.SaveChangesAsync();
    }

    public async Task<VoucherResponseDto> SubmitVoucherAsync(Guid userId, Guid voucherId)
    {
        var partner = await RequirePartnerAsync(userId);
        var voucher = await _db.Vouchers
            .Include(x => x.Place)
            .FirstOrDefaultAsync(x => x.Id == voucherId && x.PartnerId == partner.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy voucher.");

        if (voucher.ModerationStatus == "Pending")
        {
            throw new InvalidOperationException("Voucher này đang chờ kiểm duyệt.");
        }

        voucher.ModerationStatus = "Pending";
        voucher.ModerationNote = null;
        voucher.UpdatedAt = DateTime.UtcNow;

        _db.ModerationRequests.Add(new ModerationRequest
        {
            Id = Guid.NewGuid(),
            PartnerId = partner.Id,
            TargetType = "Voucher",
            TargetId = voucher.Id,
            Title = $"Kiểm duyệt voucher: {voucher.Title} ({voucher.Code})",
            Content = $"Ưu đãi: {voucher.DiscountValue} ({voucher.DiscountType}) • {voucher.PointsCost} điểm • SL: {voucher.QuantityTotal}\n{voucher.Description ?? ""}".Trim(),
            Status = "Pending",
            SubmittedAt = DateTime.UtcNow
        });

        await _db.SaveChangesAsync();
        return MapVoucher(voucher, partner.BusinessName);
    }

    public async Task<UserVoucherResponseDto> ConfirmVoucherUsageAsync(Guid userId, ConfirmVoucherDto dto)
    {
        var partner = await RequirePartnerAsync(userId);
        if (partner.ApprovalStatus != "Approved")
        {
            throw new InvalidOperationException("Tài khoản đối tác chưa được phê duyệt.");
        }

        var code = dto.RedemptionCode.Trim().ToUpperInvariant();
        if (string.IsNullOrWhiteSpace(code))
        {
            throw new ArgumentException("Vui lòng nhập mã sử dụng voucher.");
        }

        var userVoucher = await _db.UserVouchers
            .Include(x => x.Voucher).ThenInclude(v => v.Partner)
            .Include(x => x.Voucher).ThenInclude(v => v.Place)
            .Include(x => x.User)
            .Include(x => x.Itinerary)
            .FirstOrDefaultAsync(x => x.RedemptionCode == code && x.Voucher.PartnerId == partner.Id)
            ?? throw new KeyNotFoundException("Không tìm thấy mã voucher thuộc đối tác của bạn.");

        if (userVoucher.Status == "Used")
        {
            throw new InvalidOperationException("Mã voucher này đã được sử dụng trước đó.");
        }

        if (DateTime.UtcNow > userVoucher.Voucher.ValidTo)
        {
            userVoucher.Status = "Expired";
            await _db.SaveChangesAsync();
            throw new InvalidOperationException("Voucher đã hết hạn sử dụng.");
        }

        userVoucher.Status = "Used";
        userVoucher.UsedAt = DateTime.UtcNow;
        userVoucher.ConfirmedByPartnerId = partner.Id;

        await _db.SaveChangesAsync();
        return VoucherService.MapUserVoucher(userVoucher);
    }

    public async Task<VoucherUsageStatsResponseDto> GetVoucherUsageStatsAsync(Guid userId)
    {
        var partner = await RequirePartnerAsync(userId);
        var vouchers = await _db.Vouchers
            .AsNoTracking()
            .Where(x => x.PartnerId == partner.Id)
            .ToListAsync();

        var usages = await _db.UserVouchers
            .AsNoTracking()
            .Include(x => x.Voucher).ThenInclude(v => v.Partner)
            .Include(x => x.Voucher).ThenInclude(v => v.Place)
            .Include(x => x.User)
            .Include(x => x.Itinerary)
            .Where(x => x.Voucher.PartnerId == partner.Id)
            .OrderByDescending(x => x.UsedAt ?? x.RedeemedAt)
            .ToListAsync();

        return new VoucherUsageStatsResponseDto
        {
            TotalVouchers = vouchers.Count,
            ApprovedVouchers = vouchers.Count(v => v.ModerationStatus == "Approved"),
            TotalRedeemed = usages.Count,
            TotalUsed = usages.Count(u => u.Status == "Used"),
            RecentUsages = usages.Select(VoucherService.MapUserVoucher).ToList()
        };
    }

    // ==========================
    // MODERATION (PARTNER SIDE)
    // ==========================
    public async Task<List<ModerationRequestResponseDto>> GetMyModerationRequestsAsync(Guid userId)
    {
        var partner = await RequirePartnerAsync(userId);
        var requests = await _db.ModerationRequests
            .AsNoTracking()
            .Where(x => x.PartnerId == partner.Id)
            .OrderByDescending(x => x.SubmittedAt)
            .ToListAsync();

        return requests.Select(r => MapModeration(r, partner.BusinessName)).ToList();
    }

    public async Task<ModerationRequestResponseDto> CreateManualModerationRequestAsync(
        Guid userId,
        CreateModerationRequestDto dto)
    {
        var partner = await RequirePartnerAsync(userId);
        var title = dto.Title.Trim();
        var content = dto.Content.Trim();

        if (string.IsNullOrWhiteSpace(title) || string.IsNullOrWhiteSpace(content))
        {
            throw new ArgumentException("Vui lòng nhập tiêu đề và nội dung kiểm duyệt.");
        }

        var request = new ModerationRequest
        {
            Id = Guid.NewGuid(),
            PartnerId = partner.Id,
            TargetType = "General",
            Title = title,
            Content = content,
            Status = "Pending",
            SubmittedAt = DateTime.UtcNow
        };

        _db.ModerationRequests.Add(request);
        await _db.SaveChangesAsync();

        return MapModeration(request, partner.BusinessName);
    }

    private static void ValidatePlace(UpsertPartnerPlaceDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.Name) || string.IsNullOrWhiteSpace(dto.Region))
        {
            throw new ArgumentException("Tên địa điểm và khu vực không được để trống.");
        }
    }

    private static string ValidateVoucher(UpsertVoucherDto dto)
    {
        var code = dto.Code.Trim().ToUpperInvariant();
        if (code.Length < 3 || string.IsNullOrWhiteSpace(dto.Title))
        {
            throw new ArgumentException("Mã voucher (tối thiểu 3 ký tự) và tiêu đề là bắt buộc.");
        }

        if (dto.DiscountType != "Percent" && dto.DiscountType != "FixedAmount")
        {
            throw new ArgumentException("Loại giảm giá phải là Percent hoặc FixedAmount.");
        }

        if (dto.DiscountType == "Percent" && (dto.DiscountValue <= 0 || dto.DiscountValue > 100))
        {
            throw new ArgumentException("Giảm theo phần trăm phải từ 1 đến 100.");
        }

        if (dto.ValidTo <= dto.ValidFrom)
        {
            throw new ArgumentException("Ngày hết hạn phải sau ngày bắt đầu.");
        }

        return code;
    }

    public static PartnerPlaceResponseDto MapPlace(PartnerPlace p, string partnerName) => new()
    {
        Id = p.Id,
        PartnerId = p.PartnerId,
        PartnerName = partnerName,
        Name = p.Name,
        Region = p.Region,
        Address = p.Address,
        Description = p.Description,
        Category = p.Category,
        ImageUrl = p.ImageUrl,
        Latitude = p.Latitude,
        Longitude = p.Longitude,
        ModerationStatus = p.ModerationStatus,
        ModerationNote = p.ModerationNote,
        CreatedAt = p.CreatedAt,
        UpdatedAt = p.UpdatedAt
    };

    public static VoucherResponseDto MapVoucher(Voucher v, string partnerName) => new()
    {
        Id = v.Id,
        PartnerId = v.PartnerId,
        PartnerName = partnerName,
        PlaceId = v.PlaceId,
        PlaceName = v.Place?.Name,
        Code = v.Code,
        Title = v.Title,
        Description = v.Description,
        DiscountType = v.DiscountType,
        DiscountValue = v.DiscountValue,
        PointsCost = v.PointsCost,
        QuantityTotal = v.QuantityTotal,
        QuantityRedeemed = v.QuantityRedeemed,
        QuantityRemaining = Math.Max(0, v.QuantityTotal - v.QuantityRedeemed),
        ValidFrom = v.ValidFrom,
        ValidTo = v.ValidTo,
        ModerationStatus = v.ModerationStatus,
        ModerationNote = v.ModerationNote,
        IsActive = v.IsActive,
        CreatedAt = v.CreatedAt
    };

    public static ModerationRequestResponseDto MapModeration(ModerationRequest r, string partnerName) => new()
    {
        Id = r.Id,
        PartnerId = r.PartnerId,
        PartnerName = partnerName,
        TargetType = r.TargetType,
        TargetId = r.TargetId,
        Title = r.Title,
        Content = r.Content,
        Status = r.Status,
        ReviewerNote = r.ReviewerNote,
        SubmittedAt = r.SubmittedAt,
        ReviewedAt = r.ReviewedAt
    };
}
