using System.Security.Cryptography;
using DISA.Backend.Data;
using DISA.Backend.DTOs;
using DISA.Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace DISA.Backend.Services;

public class VoucherService
{
    private readonly AppDbContext _db;

    public VoucherService(AppDbContext db)
    {
        _db = db;
    }

    public async Task<List<VoucherResponseDto>> GetAvailableVouchersAsync()
    {
        var now = DateTime.UtcNow;
        var vouchers = await _db.Vouchers
            .AsNoTracking()
            .Include(x => x.Partner)
            .Include(x => x.Place)
            .Where(x =>
                x.IsActive &&
                x.ModerationStatus == "Approved" &&
                x.Partner.ApprovalStatus == "Approved" &&
                x.ValidFrom <= now &&
                x.ValidTo >= now &&
                x.QuantityRedeemed < x.QuantityTotal)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();

        return vouchers.Select(v => PartnerService.MapVoucher(v, v.Partner.BusinessName)).ToList();
    }

    public async Task<UserVoucherResponseDto> RedeemVoucherAsync(
        Guid userId,
        Guid voucherId,
        RedeemVoucherDto? dto)
    {
        var user = await _db.Users.FirstOrDefaultAsync(x => x.Id == userId && x.IsActive)
            ?? throw new UnauthorizedAccessException("Tài khoản không hợp lệ.");

        var voucher = await _db.Vouchers
            .Include(x => x.Partner)
            .Include(x => x.Place)
            .FirstOrDefaultAsync(x => x.Id == voucherId)
            ?? throw new KeyNotFoundException("Không tìm thấy voucher.");

        var now = DateTime.UtcNow;
        if (!voucher.IsActive || voucher.ModerationStatus != "Approved" || voucher.Partner.ApprovalStatus != "Approved")
        {
            throw new InvalidOperationException("Voucher hiện không khả dụng.");
        }

        if (now < voucher.ValidFrom || now > voucher.ValidTo)
        {
            throw new InvalidOperationException("Voucher đã hết hạn hoặc chưa đến thời gian áp dụng.");
        }

        if (voucher.QuantityRedeemed >= voucher.QuantityTotal)
        {
            throw new InvalidOperationException("Voucher đã hết lượt đổi.");
        }

        if (user.RewardPoints < voucher.PointsCost)
        {
            throw new InvalidOperationException(
                $"Bạn không đủ điểm thưởng (cần {voucher.PointsCost}, hiện có {user.RewardPoints}).");
        }

        Itinerary? itinerary = null;
        if (dto?.ItineraryId != null)
        {
            itinerary = await _db.Itineraries
                .FirstOrDefaultAsync(x => x.Id == dto.ItineraryId.Value && x.UserId == userId)
                ?? throw new KeyNotFoundException("Không tìm thấy lịch trình của bạn.");
        }

        user.RewardPoints -= voucher.PointsCost;
        voucher.QuantityRedeemed += 1;

        var userVoucher = new UserVoucher
        {
            Id = Guid.NewGuid(),
            VoucherId = voucher.Id,
            UserId = user.Id,
            ItineraryId = itinerary?.Id,
            RedemptionCode = GenerateRedemptionCode(),
            Status = "Redeemed",
            RedeemedAt = now,
            Voucher = voucher,
            User = user,
            Itinerary = itinerary
        };

        _db.UserVouchers.Add(userVoucher);
        await _db.SaveChangesAsync();

        return MapUserVoucher(userVoucher);
    }

    public async Task<List<UserVoucherResponseDto>> GetMyVouchersAsync(Guid userId)
    {
        var items = await _db.UserVouchers
            .AsNoTracking()
            .Include(x => x.Voucher).ThenInclude(v => v.Partner)
            .Include(x => x.Voucher).ThenInclude(v => v.Place)
            .Include(x => x.User)
            .Include(x => x.Itinerary)
            .Where(x => x.UserId == userId)
            .OrderByDescending(x => x.RedeemedAt)
            .ToListAsync();

        return items.Select(MapUserVoucher).ToList();
    }

    public async Task<UserVoucherResponseDto> AttachToItineraryAsync(
        Guid userId,
        Guid userVoucherId,
        AttachVoucherItineraryDto dto)
    {
        var userVoucher = await _db.UserVouchers
            .Include(x => x.Voucher).ThenInclude(v => v.Partner)
            .Include(x => x.Voucher).ThenInclude(v => v.Place)
            .Include(x => x.User)
            .Include(x => x.Itinerary)
            .FirstOrDefaultAsync(x => x.Id == userVoucherId && x.UserId == userId)
            ?? throw new KeyNotFoundException("Không tìm thấy voucher trong ví của bạn.");

        if (userVoucher.Status != "Redeemed")
        {
            throw new InvalidOperationException("Chỉ có thể gắn/gỡ voucher chưa sử dụng.");
        }

        if (dto.ItineraryId.HasValue)
        {
            var itinerary = await _db.Itineraries
                .FirstOrDefaultAsync(x => x.Id == dto.ItineraryId.Value && x.UserId == userId)
                ?? throw new KeyNotFoundException("Không tìm thấy lịch trình của bạn.");
            userVoucher.ItineraryId = itinerary.Id;
            userVoucher.Itinerary = itinerary;
        }
        else
        {
            userVoucher.ItineraryId = null;
            userVoucher.Itinerary = null;
        }

        await _db.SaveChangesAsync();
        return MapUserVoucher(userVoucher);
    }

    public async Task<List<UserVoucherResponseDto>> GetItineraryVouchersAsync(Guid userId, Guid itineraryId)
    {
        var owns = await _db.Itineraries.AnyAsync(x => x.Id == itineraryId && x.UserId == userId);
        if (!owns)
        {
            throw new KeyNotFoundException("Không tìm thấy lịch trình của bạn.");
        }

        var items = await _db.UserVouchers
            .AsNoTracking()
            .Include(x => x.Voucher).ThenInclude(v => v.Partner)
            .Include(x => x.Voucher).ThenInclude(v => v.Place)
            .Include(x => x.User)
            .Include(x => x.Itinerary)
            .Where(x => x.UserId == userId && x.ItineraryId == itineraryId)
            .OrderByDescending(x => x.RedeemedAt)
            .ToListAsync();

        return items.Select(MapUserVoucher).ToList();
    }

    private static string GenerateRedemptionCode()
    {
        return "DISA-" + Convert.ToHexString(RandomNumberGenerator.GetBytes(4));
    }

    public static UserVoucherResponseDto MapUserVoucher(UserVoucher uv) => new()
    {
        Id = uv.Id,
        VoucherId = uv.VoucherId,
        VoucherCode = uv.Voucher.Code,
        VoucherTitle = uv.Voucher.Title,
        PartnerName = uv.Voucher.Partner.BusinessName,
        PlaceName = uv.Voucher.Place?.Name,
        DiscountType = uv.Voucher.DiscountType,
        DiscountValue = uv.Voucher.DiscountValue,
        PointsCost = uv.Voucher.PointsCost,
        ValidTo = uv.Voucher.ValidTo,
        UserId = uv.UserId,
        TravelerName = uv.User.FullName,
        TravelerEmail = uv.User.Email,
        ItineraryId = uv.ItineraryId,
        ItineraryTitle = uv.Itinerary?.Title,
        RedemptionCode = uv.RedemptionCode,
        Status = uv.Status,
        RedeemedAt = uv.RedeemedAt,
        UsedAt = uv.UsedAt
    };
}
