using System.Security.Cryptography;
using DISA.Backend.DTOs;
using DISA.Backend.Models;
using DISA.Backend.Repositories;

namespace DISA.Backend.Services;

public class GroupTripService
{
    private readonly GroupTripRepository _repository;

    public GroupTripService(
        GroupTripRepository repository)
    {
        _repository = repository;
    }

    // CREATE GROUP
    public Task<GroupTripResponseDto> CreateAsync(
        Guid userId,
        CreateGroupTripDto dto)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var user = await _repository.GetUserAsync(userId);

            if (user == null)
                throw new UnauthorizedAccessException(
                    "User is not active.");

            var itinerary = await _repository.GetItineraryAsync(
                dto.ItineraryId, userId);

            if (itinerary == null)
                throw new KeyNotFoundException(
                    "Itinerary not found.");

            if (itinerary.Status != "Draft" &&
                itinerary.Status != "Planned")
                throw new InvalidOperationException(
                    "This itinerary cannot be used.");

            if (await _repository.HasGroupAsync(itinerary.Id))
                throw new InvalidOperationException(
                    "This itinerary already has a group.");

            var group = new GroupTrip
            {
                Id = Guid.NewGuid(),
                Name = dto.Name.Trim(),
                Description = dto.Description,
                LeaderId = userId,
                Leader = user,
                ItineraryId = itinerary.Id,
                Itinerary = itinerary,
                InviteCode = await GenerateInviteCodeAsync(),
                MaxMembers = dto.MaxMembers,
                DistanceLimitMeters = dto.DistanceLimitMeters,
                Status = "Waiting",
                CreatedAt = DateTime.UtcNow
            };

            var leader = new GroupMember
            {
                Id = Guid.NewGuid(),
                GroupTripId = group.Id,
                GroupTrip = group,
                UserId = userId,
                User = user,
                Role = "Leader",
                IsActive = true,
                IsSharingLocation = false,
                JoinedAt = DateTime.UtcNow
            };

            group.Members.Add(leader);

            itinerary.TravelType = "Group";
            itinerary.Status = "Planned";
            itinerary.UpdatedAt = DateTime.UtcNow;

            _repository.Add(group);

            await _repository.SaveAsync();

            return Map(group);
        });
    }

    // JOIN GROUP
    public Task<GroupTripResponseDto> JoinAsync(
        Guid userId,
        JoinGroupTripDto dto)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var user = await _repository.GetUserAsync(userId);

            if (user == null)
                throw new UnauthorizedAccessException(
                    "User is not active.");

            var code = dto.InviteCode.Trim().ToUpperInvariant();

            var group =
                await _repository.GetByInviteCodeAsync(code);

            if (group == null)
                throw new KeyNotFoundException(
                    "Invalid invitation code.");

            if (group.Status != "Waiting" &&
                group.Status != "InProgress")
                throw new InvalidOperationException(
                    "This group is closed.");

            var existingMember = group.Members
                .FirstOrDefault(x => x.UserId == userId);

            if (existingMember != null &&
                existingMember.IsActive)
            {
                return Map(group);
            }

            var count = group.Members
                .Count(x => x.IsActive);

            if (count >= group.MaxMembers)
                throw new InvalidOperationException(
                    "The group is full.");

            if (existingMember != null)
            {
                existingMember.IsActive = true;
                existingMember.IsSharingLocation = false;
                existingMember.JoinedAt = DateTime.UtcNow;
                existingMember.LeftAt = null;

                ClearLocation(existingMember);
            }
            else
            {
                var member = new GroupMember
                {
                    Id = Guid.NewGuid(),
                    GroupTripId = group.Id,
                    GroupTrip = group,
                    UserId = userId,
                    User = user,
                    Role = "Member",
                    IsActive = true,
                    IsSharingLocation = false,
                    JoinedAt = DateTime.UtcNow
                };

                _repository.AddMember(member);
            }

            await _repository.SaveAsync();

            return Map(group);
        });
    }

    // GET MY GROUPS
    public async Task<List<GroupTripResponseDto>>
        GetMyGroupsAsync(Guid userId)
    {
        await EnsureActiveUserAsync(userId);

        var groups =
            await _repository.GetMyGroupsAsync(userId);

        return groups.Select(Map).ToList();
    }

    // GET GROUP DETAILS
    public async Task<GroupTripResponseDto> GetByIdAsync(
        Guid groupId,
        Guid userId)
    {
        var group = await GetAuthorizedGroupAsync(
            groupId, userId);

        return Map(group);
    }

    // GET MEMBERS
    public async Task<List<GroupMemberResponseDto>>
        GetMembersAsync(Guid groupId, Guid userId)
    {
        var group = await GetAuthorizedGroupAsync(
            groupId, userId);

        return Map(group).Members;
    }

    // START GROUP TRIP
    public Task<GroupTripResponseDto> StartAsync(
        Guid groupId,
        Guid userId)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var group = await GetAuthorizedGroupAsync(
                groupId, userId);

            EnsureLeader(group, userId);

            if (group.Status != "Waiting")
                throw new InvalidOperationException(
                    "The group cannot be started.");

            if (group.Members.Count(x => x.IsActive) < 2)
                throw new InvalidOperationException(
                    "At least two members are required.");

            group.Status = "InProgress";
            group.StartedAt = DateTime.UtcNow;

            group.Itinerary.Status = "InProgress";
            group.Itinerary.UpdatedAt = DateTime.UtcNow;

            await _repository.SaveAsync();

            return Map(group);
        });
    }

    // END GROUP TRIP
    public Task<GroupTripResponseDto> EndAsync(
        Guid groupId,
        Guid userId)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var group = await GetAuthorizedGroupAsync(
                groupId, userId);

            EnsureLeader(group, userId);

            if (group.Status != "InProgress")
                throw new InvalidOperationException(
                    "The trip is not in progress.");

            group.Status = "Completed";
            group.EndedAt = DateTime.UtcNow;

            group.Itinerary.Status = "Completed";
            group.Itinerary.UpdatedAt = DateTime.UtcNow;

            foreach (var member in group.Members)
            {
                ClearLocation(member);
            }

            await _repository.SaveAsync();

            return Map(group);
        });
    }

    // LEAVE GROUP
    public Task<bool> LeaveAsync(
        Guid groupId,
        Guid userId)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var group = await GetAuthorizedGroupAsync(
                groupId, userId);

            if (group.LeaderId == userId)
                throw new InvalidOperationException(
                    "The leader cannot leave the group.");

            if (group.Status == "Completed" ||
                group.Status == "Cancelled")
                throw new InvalidOperationException(
                    "The group is closed.");

            var member = group.Members.First(x =>
                x.UserId == userId && x.IsActive);

            member.IsActive = false;
            member.LeftAt = DateTime.UtcNow;

            ClearLocation(member);

            await _repository.SaveAsync();

            return true;
        });
    }

    // UPDATE GROUP SETTINGS
    public Task<GroupTripResponseDto> UpdateSettingsAsync(
        Guid groupId,
        Guid userId,
        UpdateGroupSettingsDto dto)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var group = await GetAuthorizedGroupAsync(
                groupId, userId);

            EnsureLeader(group, userId);

            if (group.Status != "Waiting" &&
                group.Status != "InProgress")
                throw new InvalidOperationException(
                    "The group is closed.");

            var memberCount = group.Members
                .Count(x => x.IsActive);

            if (dto.MaxMembers < memberCount)
                throw new ArgumentException(
                    "Max members cannot be lower than current members.");

            group.Name = dto.Name.Trim();
            group.Description = dto.Description;
            group.MaxMembers = dto.MaxMembers;
            group.DistanceLimitMeters = dto.DistanceLimitMeters;

            await _repository.SaveAsync();

            return Map(group);
        });
    }

    // VALIDATE ACTIVE USER
    private async Task EnsureActiveUserAsync(Guid userId)
    {
        if (await _repository.GetUserAsync(userId) == null)
            throw new UnauthorizedAccessException(
                "User is not active.");
    }

    // VALIDATE GROUP MEMBERSHIP
    private async Task<GroupTrip> GetAuthorizedGroupAsync(
        Guid groupId,
        Guid userId)
    {
        await EnsureActiveUserAsync(userId);

        var group =
            await _repository.GetByIdAsync(groupId);

        if (group == null ||
            !group.Members.Any(x =>
                x.UserId == userId && x.IsActive))
        {
            throw new KeyNotFoundException(
                "Group not found.");
        }

        return group;
    }

    // VALIDATE LEADER
    private static void EnsureLeader(
        GroupTrip group,
        Guid userId)
    {
        if (group.LeaderId != userId)
            throw new UnauthorizedAccessException(
                "Only the group leader can perform this action.");
    }

    // REMOVE GPS LOCATION
    private void ClearLocation(GroupMember member)
    {
        member.IsSharingLocation = false;

        if (member.Location != null)
        {
            _repository.RemoveLocation(member.Location);
            member.Location = null;
        }
    }

    // GENERATE INVITE CODE
    private async Task<string> GenerateInviteCodeAsync()
    {
        string code;

        do
        {
            code = Convert.ToHexString(
                RandomNumberGenerator.GetBytes(6));
        }
        while (await _repository.InviteCodeExistsAsync(code));

        return code;
    }

    // MAP RESPONSE
    private static GroupTripResponseDto Map(GroupTrip group)
    {
        var members = group.Members
            .Where(x => x.IsActive)
            .OrderByDescending(x => x.Role == "Leader")
            .ThenBy(x => x.JoinedAt)
            .Select(x => new GroupMemberResponseDto
            {
                Id = x.Id,
                UserId = x.UserId,
                FullName = x.User.FullName,
                AvatarUrl = x.User.AvatarUrl,
                Role = x.Role,
                IsSharingLocation = x.IsSharingLocation,
                JoinedAt = x.JoinedAt
            })
            .ToList();

        return new GroupTripResponseDto
        {
            Id = group.Id,
            ItineraryId = group.ItineraryId,
            LeaderId = group.LeaderId,
            LeaderName = group.Leader.FullName,
            Name = group.Name,
            Description = group.Description,
            Destination = group.Itinerary.Destination,
            InviteCode = group.InviteCode,
            Status = group.Status,
            MaxMembers = group.MaxMembers,
            MemberCount = members.Count,
            DistanceLimitMeters = group.DistanceLimitMeters,
            CreatedAt = group.CreatedAt,
            StartedAt = group.StartedAt,
            EndedAt = group.EndedAt,
            Members = members,

            Items = group.Itinerary.Items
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
                })
                .ToList()
        };
    }
}