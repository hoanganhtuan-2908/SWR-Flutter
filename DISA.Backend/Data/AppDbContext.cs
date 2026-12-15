using DISA.Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace DISA.Backend.Data;

public class AppDbContext : DbContext
{
    public AppDbContext(
        DbContextOptions<AppDbContext> options)
        : base(options)
    {
    }

    public DbSet<User> Users => Set<User>();

    public DbSet<Itinerary> Itineraries => Set<Itinerary>();

    public DbSet<ItineraryItem> ItineraryItems => Set<ItineraryItem>();

    public DbSet<GroupTrip> GroupTrips => Set<GroupTrip>();

    public DbSet<GroupMember> GroupMembers => Set<GroupMember>();

    public DbSet<MemberLocation> MemberLocations => Set<MemberLocation>();

    public DbSet<GroupAlert> GroupAlerts => Set<GroupAlert>();

    public DbSet<RefreshToken> RefreshTokens => Set<RefreshToken>();

    public DbSet<PartnerProfile> PartnerProfiles => Set<PartnerProfile>();

    public DbSet<PartnerPlace> PartnerPlaces => Set<PartnerPlace>();

    public DbSet<Voucher> Vouchers => Set<Voucher>();

    public DbSet<UserVoucher> UserVouchers => Set<UserVoucher>();

    public DbSet<ModerationRequest> ModerationRequests => Set<ModerationRequest>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        base.OnModelCreating(modelBuilder);

        // User
        modelBuilder.Entity<User>()
            .HasIndex(x => x.Email)
            .IsUnique();

        // Itinerary
        modelBuilder.Entity<Itinerary>()
            .Property(x => x.Budget)
            .HasPrecision(18, 2);

        modelBuilder.Entity<Itinerary>()
            .HasOne(x => x.User)
            .WithMany(x => x.Itineraries)
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Restrict);

        // ItineraryItem
        modelBuilder.Entity<ItineraryItem>()
            .Property(x => x.EstimatedCost)
            .HasPrecision(18, 2);

        modelBuilder.Entity<ItineraryItem>()
            .HasOne(x => x.Itinerary)
            .WithMany(x => x.Items)
            .HasForeignKey(x => x.ItineraryId)
            .OnDelete(DeleteBehavior.Cascade);

        // GroupTrip
        modelBuilder.Entity<GroupTrip>()
            .HasIndex(x => x.InviteCode)
            .IsUnique();

        modelBuilder.Entity<GroupTrip>()
            .HasOne(x => x.Leader)
            .WithMany()
            .HasForeignKey(x => x.LeaderId)
            .OnDelete(DeleteBehavior.Restrict);

        modelBuilder.Entity<GroupTrip>()
            .HasOne(x => x.Itinerary)
            .WithMany()
            .HasForeignKey(x => x.ItineraryId)
            .OnDelete(DeleteBehavior.Restrict);

        // GroupMember
        modelBuilder.Entity<GroupMember>()
            .HasIndex(x => new
            {
                x.GroupTripId,
                x.UserId
            })
            .IsUnique();

        modelBuilder.Entity<GroupMember>()
            .HasOne(x => x.GroupTrip)
            .WithMany(x => x.Members)
            .HasForeignKey(x => x.GroupTripId)
            .OnDelete(DeleteBehavior.Restrict);

        modelBuilder.Entity<GroupMember>()
            .HasOne(x => x.User)
            .WithMany(x => x.GroupMembers)
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Restrict);

        // MemberLocation
        modelBuilder.Entity<MemberLocation>()
            .HasOne(x => x.GroupMember)
            .WithOne(x => x.Location)
            .HasForeignKey<MemberLocation>(
                x => x.GroupMemberId)
            .OnDelete(DeleteBehavior.Cascade);

        // GroupAlert
        modelBuilder.Entity<GroupAlert>()
            .HasOne(x => x.GroupTrip)
            .WithMany()
            .HasForeignKey(x => x.GroupTripId)
            .OnDelete(DeleteBehavior.Restrict);

        modelBuilder.Entity<GroupAlert>()
            .HasOne(x => x.GroupMember)
            .WithMany()
            .HasForeignKey(x => x.GroupMemberId)
            .OnDelete(DeleteBehavior.Restrict);

        // RefreshToken
        modelBuilder.Entity<RefreshToken>()
            .HasIndex(x => x.TokenHash)
            .IsUnique();

        modelBuilder.Entity<RefreshToken>()
            .HasOne(x => x.User)
            .WithMany()
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        // PartnerProfile
        modelBuilder.Entity<PartnerProfile>()
            .HasIndex(x => x.UserId)
            .IsUnique();

        modelBuilder.Entity<PartnerProfile>()
            .HasOne(x => x.User)
            .WithOne(x => x.PartnerProfile)
            .HasForeignKey<PartnerProfile>(x => x.UserId)
            .OnDelete(DeleteBehavior.Restrict);

        // PartnerPlace
        modelBuilder.Entity<PartnerPlace>()
            .HasOne(x => x.Partner)
            .WithMany(x => x.Places)
            .HasForeignKey(x => x.PartnerId)
            .OnDelete(DeleteBehavior.Restrict);

        // Voucher
        modelBuilder.Entity<Voucher>()
            .HasIndex(x => x.Code)
            .IsUnique();

        modelBuilder.Entity<Voucher>()
            .Property(x => x.DiscountValue)
            .HasPrecision(18, 2);

        modelBuilder.Entity<Voucher>()
            .HasOne(x => x.Partner)
            .WithMany(x => x.Vouchers)
            .HasForeignKey(x => x.PartnerId)
            .OnDelete(DeleteBehavior.Restrict);

        modelBuilder.Entity<Voucher>()
            .HasOne(x => x.Place)
            .WithMany(x => x.Vouchers)
            .HasForeignKey(x => x.PlaceId)
            .OnDelete(DeleteBehavior.SetNull);

        // UserVoucher
        modelBuilder.Entity<UserVoucher>()
            .HasIndex(x => x.RedemptionCode)
            .IsUnique();

        modelBuilder.Entity<UserVoucher>()
            .HasOne(x => x.Voucher)
            .WithMany(x => x.UserVouchers)
            .HasForeignKey(x => x.VoucherId)
            .OnDelete(DeleteBehavior.Restrict);

        modelBuilder.Entity<UserVoucher>()
            .HasOne(x => x.User)
            .WithMany(x => x.UserVouchers)
            .HasForeignKey(x => x.UserId)
            .OnDelete(DeleteBehavior.Restrict);

        modelBuilder.Entity<UserVoucher>()
            .HasOne(x => x.Itinerary)
            .WithMany()
            .HasForeignKey(x => x.ItineraryId)
            .OnDelete(DeleteBehavior.SetNull);

        // ModerationRequest
        modelBuilder.Entity<ModerationRequest>()
            .HasOne(x => x.Partner)
            .WithMany(x => x.ModerationRequests)
            .HasForeignKey(x => x.PartnerId)
            .OnDelete(DeleteBehavior.Restrict);
    }
}