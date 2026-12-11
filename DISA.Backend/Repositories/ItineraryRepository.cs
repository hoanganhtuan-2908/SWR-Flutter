using DISA.Backend.Data;
using DISA.Backend.Models;
using Microsoft.EntityFrameworkCore;

namespace DISA.Backend.Repositories;

public class ItineraryRepository
{
    private readonly AppDbContext _context;

    public ItineraryRepository(AppDbContext context)
    {
        _context = context;
    }

    public async Task<List<Itinerary>> GetAllAsync(
        Guid userId)
    {
        return await _context.Itineraries
            .AsNoTracking()
            .Include(x => x.Items)
            .Where(x => x.UserId == userId)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();
    }

    public async Task<Itinerary?> GetByIdAsync(
        Guid id, Guid userId)
    {
        return await _context.Itineraries
            .Include(x => x.Items)
            .FirstOrDefaultAsync(x =>
                x.Id == id &&
                x.UserId == userId);
    }

    public async Task<List<Itinerary>> GetHistoryAsync(
        Guid userId)
    {
        return await _context.Itineraries
            .AsNoTracking()
            .Include(x => x.Items)
            .Where(x =>
                x.UserId == userId &&
                x.Status == "Completed")
            .OrderByDescending(x => x.UpdatedAt)
            .ToListAsync();
    }

    public async Task<bool> HasGroupAsync(Guid itineraryId)
    {
        return await _context.GroupTrips
            .AnyAsync(x => x.ItineraryId == itineraryId);
    }

    public async Task AddAsync(Itinerary itinerary)
    {
        await _context.Itineraries.AddAsync(itinerary);

        await _context.SaveChangesAsync();
    }

    public void RemoveItems(IEnumerable<ItineraryItem> items)
    {
        _context.ItineraryItems.RemoveRange(items);
    }

    public void AddItems(IEnumerable<ItineraryItem> items)
    {
        _context.ItineraryItems.AddRange(items);
    }

    public async Task SaveAsync()
    {
        await _context.SaveChangesAsync();
    }

    public async Task DeleteAsync(Itinerary itinerary)
    {
        _context.Itineraries.Remove(itinerary);

        await _context.SaveChangesAsync();
    }
}
