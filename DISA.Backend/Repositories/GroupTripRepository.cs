using DISA.Backend.Data;
using DISA.Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace DISA.Backend.Repositories;

public class GroupTripRepository
{
    private readonly AppDbContext _context;

    public GroupTripRepository(AppDbContext context)
    {
        _context = context;
    }

    private IQueryable<GroupTrip> GroupQuery()
    {
        return _context.GroupTrips
            .Include(x => x.Leader)
            .Include(x => x.Itinerary)
                .ThenInclude(x => x.Items)
            .Include(x => x.Members)
                .ThenInclude(x => x.User)
            .Include(x => x.Members)
                .ThenInclude(x => x.Location)
            .AsSplitQuery();
    }

    public async Task<GroupTrip?> GetByIdAsync(Guid id)
    {
        return await GroupQuery()
            .FirstOrDefaultAsync(x => x.Id == id);
    }

    public async Task<GroupTrip?> GetByInviteCodeAsync(
        string inviteCode)
    {
        return await GroupQuery()
            .FirstOrDefaultAsync(x =>
                x.InviteCode == inviteCode);
    }

    public async Task<List<GroupTrip>> GetMyGroupsAsync(
        Guid userId)
    {
        return await GroupQuery()
            .AsNoTracking()
            .Where(x => x.Members.Any(m =>
                m.UserId == userId &&
                m.IsActive))
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();
    }

    public async Task<Itinerary?> GetItineraryAsync(
        Guid itineraryId,
        Guid userId)
    {
        return await _context.Itineraries
            .Include(x => x.Items)
            .FirstOrDefaultAsync(x =>
                x.Id == itineraryId &&
                x.UserId == userId);
    }

    public async Task<User?> GetUserAsync(Guid userId)
    {
        return await _context.Users
            .FirstOrDefaultAsync(x =>
                x.Id == userId &&
                x.IsActive);
    }

    public async Task<bool> InviteCodeExistsAsync(
        string code)
    {
        return await _context.GroupTrips
            .AnyAsync(x => x.InviteCode == code);
    }

    public async Task<bool> HasGroupAsync(
        Guid itineraryId)
    {
        return await _context.GroupTrips
            .AnyAsync(x => x.ItineraryId == itineraryId);
    }

    public void Add(GroupTrip group)
    {
        _context.GroupTrips.Add(group);
    }

    public void AddMember(GroupMember member)
    {
        _context.GroupMembers.Add(member);
    }

    public void RemoveLocation(MemberLocation location)
    {
        _context.MemberLocations.Remove(location);
    }

    public async Task SaveAsync()
    {
        await _context.SaveChangesAsync();
    }

    public async Task<T> ExecuteTransactionAsync<T>(
        Func<Task<T>> action)
    {
        await using var transaction =
            await _context.Database.BeginTransactionAsync(
                System.Data.IsolationLevel.Serializable);

        var result = await action();

        await transaction.CommitAsync();

        return result;
    }
}