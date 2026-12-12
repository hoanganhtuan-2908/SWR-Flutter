using DISA.Backend.DTOs;
using DISA.Backend.Models;
using DISA.Backend.Repositories;

namespace DISA.Backend.Services;

public class ItineraryService
{
    private readonly ItineraryRepository _repository;

    public ItineraryService(
        ItineraryRepository repository)
    {
        _repository = repository;
    }

    // CREATE
    public async Task<ItineraryResponseDto> CreateAsync(
        Guid userId,
        CreateItineraryDto dto)
    {
        Validate(dto);

        var itinerary = new Itinerary
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            Status = "Draft",
            CreatedAt = DateTime.UtcNow
        };

        ApplyData(itinerary, dto);

        await _repository.AddAsync(itinerary);

        return Map(itinerary);
    }

    // GET ALL
    public async Task<List<ItineraryResponseDto>>
        GetAllAsync(Guid userId)
    {
        var data = await _repository.GetAllAsync(userId);

        return data.Select(Map).ToList();
    }

    // GET BY ID
    public async Task<ItineraryResponseDto?> GetByIdAsync(
        Guid id,
        Guid userId)
    {
        var data = await _repository
            .GetByIdAsync(id, userId);

        return data == null ? null : Map(data);
    }

    // UPDATE
    public async Task<ItineraryResponseDto?> UpdateAsync(
        Guid id,
        Guid userId,
        UpdateItineraryDto dto)
    {
        Validate(dto);

        var itinerary = await _repository
            .GetByIdAsync(id, userId);

        if (itinerary == null)
            return null;

        if (itinerary.Status != "Draft")
            throw new InvalidOperationException(
                "Only draft itineraries can be edited.");

        if (await _repository.HasGroupAsync(id))
            throw new InvalidOperationException(
                "This itinerary is linked to a group trip.");

        _repository.RemoveItems(itinerary.Items.ToList());

        itinerary.Items.Clear();

        ApplyData(itinerary, dto);

        _repository.AddItems(itinerary.Items);

        itinerary.UpdatedAt = DateTime.UtcNow;

        await _repository.SaveAsync();

        return Map(itinerary);
    }

    // DELETE
    public async Task<bool> DeleteAsync(
        Guid id,
        Guid userId)
    {
        var itinerary = await _repository
            .GetByIdAsync(id, userId);

        if (itinerary == null)
            return false;

        if (itinerary.Status != "Draft")
            throw new InvalidOperationException(
                "Only draft itineraries can be deleted.");

        if (await _repository.HasGroupAsync(id))
            throw new InvalidOperationException(
                "This itinerary is linked to a group trip.");

        await _repository.DeleteAsync(itinerary);

        return true;
    }

    // START INDIVIDUAL TRIP
    public async Task<ItineraryResponseDto?> StartAsync(
        Guid id,
        Guid userId)
    {
        var itinerary = await _repository
            .GetByIdAsync(id, userId);

        if (itinerary == null)
            return null;

        if (itinerary.TravelType != "Individual")
            throw new InvalidOperationException(
                "Please start this trip from Group Trip.");

        if (itinerary.Status != "Draft" &&
            itinerary.Status != "Planned")
            throw new InvalidOperationException(
                "This itinerary cannot be started.");

        itinerary.Status = "InProgress";
        itinerary.UpdatedAt = DateTime.UtcNow;

        await _repository.SaveAsync();

        return Map(itinerary);
    }

    // COMPLETE INDIVIDUAL TRIP
    public async Task<ItineraryResponseDto?> CompleteAsync(
        Guid id,
        Guid userId)
    {
        var itinerary = await _repository
            .GetByIdAsync(id, userId);

        if (itinerary == null)
            return null;

        if (itinerary.TravelType != "Individual" ||
            itinerary.Status != "InProgress")
            throw new InvalidOperationException(
                "This itinerary cannot be completed.");

        itinerary.Status = "Completed";
        itinerary.UpdatedAt = DateTime.UtcNow;

        await _repository.SaveAsync();

        return Map(itinerary);
    }

    // HISTORY
    public async Task<List<ItineraryResponseDto>>
        GetHistoryAsync(Guid userId)
    {
        var data = await _repository
            .GetHistoryAsync(userId);

        return data.Select(Map).ToList();
    }

    // VALIDATION
    private static void Validate(CreateItineraryDto dto)
    {
        if (string.IsNullOrWhiteSpace(dto.Title) ||
            string.IsNullOrWhiteSpace(dto.Destination))
            throw new ArgumentException(
                "Title and destination are required.");

        if (dto.StartDate == default ||
            dto.EndDate == default ||
            dto.EndDate.Date < dto.StartDate.Date)
            throw new ArgumentException(
                "Invalid travel dates.");

        var totalDays =
            (dto.EndDate.Date - dto.StartDate.Date).Days + 1;

        if (totalDays > 365)
            throw new ArgumentException(
                "Trip must not exceed 365 days.");

        foreach (var item in dto.Items)
        {
            if (item.DayNumber > totalDays)
                throw new ArgumentException(
                    "Invalid itinerary day number.");

            if (item.StartTime.HasValue &&
                item.EndTime.HasValue &&
                item.EndTime < item.StartTime)
                throw new ArgumentException(
                    "Invalid visit time.");
        }
    }

    // APPLY DATA
    private static void ApplyData(
        Itinerary itinerary,
        CreateItineraryDto dto)
    {
        itinerary.Title = dto.Title.Trim();
        itinerary.Destination = dto.Destination.Trim();
        itinerary.Description = dto.Description;
        itinerary.StartDate = dto.StartDate;
        itinerary.EndDate = dto.EndDate;
        itinerary.Budget = dto.Budget;
        itinerary.Preferences = dto.Preferences;
        itinerary.TravelType = dto.TravelType;

        foreach (var item in dto.Items)
        {
            itinerary.Items.Add(new ItineraryItem
            {
                Id = Guid.NewGuid(),
                ItineraryId = itinerary.Id,
                PlaceName = item.PlaceName,
                Address = item.Address,
                Description = item.Description,
                ImageUrl = item.ImageUrl,
                Latitude = item.Latitude,
                Longitude = item.Longitude,
                DayNumber = item.DayNumber,
                SortOrder = item.SortOrder,
                StartTime = item.StartTime,
                EndTime = item.EndTime,
                EstimatedCost = item.EstimatedCost
            });
        }
    }

    // MAP RESPONSE
    private static ItineraryResponseDto Map(
        Itinerary data)
    {
        return new ItineraryResponseDto
        {
            Id = data.Id,
            UserId = data.UserId,
            Title = data.Title,
            Destination = data.Destination,
            Description = data.Description,
            StartDate = data.StartDate,
            EndDate = data.EndDate,
            Budget = data.Budget,
            Preferences = data.Preferences,
            TravelType = data.TravelType,
            Status = data.Status,
            CreatedAt = data.CreatedAt,

            Items = data.Items
                .OrderBy(x => x.DayNumber)
                .ThenBy(x => x.SortOrder)
                .Select(x => new ItineraryItemDto
                {
                    PlaceName = x.PlaceName,
                    Address = x.Address,
                    Description = x.Description,
                    ImageUrl = x.ImageUrl,
                    Latitude = x.Latitude,
                    Longitude = x.Longitude,
                    DayNumber = x.DayNumber,
                    SortOrder = x.SortOrder,
                    StartTime = x.StartTime,
                    EndTime = x.EndTime,
                    EstimatedCost = x.EstimatedCost
                }).ToList()
        };
    }
}
