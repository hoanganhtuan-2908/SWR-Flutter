using System.Data;
using DISA.Backend.Data;
using DISA.Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace DISA.Backend.Repositories;

public class LocationRepository
{
    private readonly AppDbContext _context;

    public LocationRepository(AppDbContext context)
    {
        _context = context;
    }

    public async Task<GroupTrip?> GetGroupAsync(Guid groupId)
    {
        return await _context.GroupTrips
            .Include(x => x.Members)
                .ThenInclude(x => x.User)
            .Include(x => x.Members)
                .ThenInclude(x => x.Location)
            .AsSplitQuery()
            .FirstOrDefaultAsync(x => x.Id == groupId);
    }

    public async Task<List<GroupAlert>> GetAlertsAsync(
        Guid groupId)
    {
        return await _context.GroupAlerts
            .Include(x => x.GroupMember)
                .ThenInclude(x => x.User)
            .Where(x => x.GroupTripId == groupId)
            .OrderByDescending(x => x.CreatedAt)
            .Take(100)
            .ToListAsync();
    }

    public async Task<List<GroupAlert>> GetOpenAlertsAsync(
        Guid groupId)
    {
        return await _context.GroupAlerts
            .Where(x =>
                x.GroupTripId == groupId &&
                !x.IsResolved)
            .ToListAsync();
    }

    public void AddLocation(MemberLocation location)
    {
        _context.MemberLocations.Add(location);
    }

    public void RemoveLocation(MemberLocation location)
    {
        _context.MemberLocations.Remove(location);
    }

    public void AddAlert(GroupAlert alert)
    {
        _context.GroupAlerts.Add(alert);
    }

    public async Task SaveAsync()
    {
        await _context.SaveChangesAsync();
    }

    public async Task<List<string>> GetActiveUserIdsAsync(
        Guid groupId)
    {
        var ids = await _context.GroupMembers
            .Where(x =>
                x.GroupTripId == groupId &&
                x.IsActive &&
                x.User.IsActive &&
                x.GroupTrip.Status == "InProgress")
            .Select(x => x.UserId)
            .ToListAsync();

        return ids.Select(x => x.ToString()).ToList();
    }

    public async Task<T> ExecuteTransactionAsync<T>(
        Func<Task<T>> action)
    {
        await using var transaction =
            await _context.Database.BeginTransactionAsync(
                IsolationLevel.Serializable);

        var result = await action();

        await transaction.CommitAsync();

        return result;
    }
}