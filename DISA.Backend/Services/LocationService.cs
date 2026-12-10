using DISA.Backend.DTOs;
using DISA.Backend.Models;
using DISA.Backend.Repositories;

namespace DISA.Backend.Services;

public class LocationService
{
    private readonly LocationRepository _repository;
    private readonly DistanceService _distanceService;

    private const int StaleSeconds = 300;
    private const double MaxAlertAccuracy = 50;

    public LocationService(
        LocationRepository repository,
        DistanceService distanceService)
    {
        _repository = repository;
        _distanceService = distanceService;
    }

    // START SHARING LOCATION
    public Task<bool> StartSharingAsync(
        Guid groupId,
        Guid userId)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var group = await GetAuthorizedGroupAsync(
                groupId, userId);

            EnsureTripInProgress(group);

            var member = GetMember(group, userId);

            member.IsSharingLocation = true;

            await _repository.SaveAsync();

            return true;
        });
    }

    // UPDATE GPS LOCATION
    public Task<MemberLocationResponseDto> UpdateLocationAsync(
        Guid groupId,
        Guid userId,
        UpdateLocationDto dto)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var group = await GetAuthorizedGroupAsync(
                groupId, userId);

            EnsureTripInProgress(group);

            var member = GetMember(group, userId);

            if (!member.IsSharingLocation)
            {
                throw new InvalidOperationException(
                    "Please enable location sharing first.");
            }

            if (!dto.Latitude.HasValue ||
                !dto.Longitude.HasValue ||
                !dto.Accuracy.HasValue ||
                !double.IsFinite(dto.Latitude.Value) ||
                !double.IsFinite(dto.Longitude.Value) ||
                !double.IsFinite(dto.Accuracy.Value) ||
                dto.Latitude.Value < -90 ||
                dto.Latitude.Value > 90 ||
                dto.Longitude.Value < -180 ||
                dto.Longitude.Value > 180 ||
                dto.Accuracy.Value < 0)
            {
                throw new ArgumentException(
                    "Invalid GPS coordinates.");
            }

            var now = DateTime.UtcNow;

            var location = member.Location;

            if (location == null)
            {
                location = new MemberLocation
                {
                    Id = Guid.NewGuid(),
                    GroupMemberId = member.Id,
                    GroupMember = member
                };

                member.Location = location;

                _repository.AddLocation(location);
            }

            location.Latitude = dto.Latitude.Value;
            location.Longitude = dto.Longitude.Value;
            location.Accuracy = dto.Accuracy.Value;
            location.Speed = dto.Speed;
            location.Heading = dto.Heading;
            location.UpdatedAt = now;

            await EvaluateAlertsAsync(group, now);

            await _repository.SaveAsync();

            return MapLocation(
                group, member, member, now);
        });
    }

    // GET ALL MEMBER LOCATIONS
    public Task<List<MemberLocationResponseDto>>
        GetLocationsAsync(Guid groupId, Guid userId)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var group = await GetAuthorizedGroupAsync(
                groupId, userId);

            var currentMember = GetMember(group, userId);

            var now = DateTime.UtcNow;

            return group.Members
                .Where(x => x.IsActive && x.User.IsActive)
                .OrderByDescending(x => x.Role == "Leader")
                .Select(x => MapLocation(
                    group, x, currentMember, now))
                .ToList();
        });
    }

    // STOP SHARING GPS
    public Task<bool> StopSharingAsync(
        Guid groupId,
        Guid userId)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            var group = await GetAuthorizedGroupAsync(
                groupId, userId);

            var member = GetMember(group, userId);

            member.IsSharingLocation = false;

            if (member.Location != null)
            {
                _repository.RemoveLocation(member.Location);
                member.Location = null;
            }

            await EvaluateAlertsAsync(
                group, DateTime.UtcNow);

            await _repository.SaveAsync();

            return true;
        });
    }

    // GET ALERTS
    public Task<List<GroupAlertResponseDto>> GetAlertsAsync(
        Guid groupId,
        Guid userId)
    {
        return _repository.ExecuteTransactionAsync(async () =>
        {
            await GetAuthorizedGroupAsync(groupId, userId);

            var alerts = await _repository
                .GetAlertsAsync(groupId);

            return alerts.Select(x =>
                new GroupAlertResponseDto
                {
                    Id = x.Id,
                    GroupTripId = x.GroupTripId,
                    GroupMemberId = x.GroupMemberId,
                    FullName = x.GroupMember.User.FullName,
                    AlertType = x.AlertType,
                    DistanceMeters = x.DistanceMeters,
                    Message = x.Message,
                    IsResolved = x.IsResolved,
                    CreatedAt = x.CreatedAt,
                    ResolvedAt = x.ResolvedAt
                })
                .ToList();
        });
    }

    // VALIDATE GROUP AND USER
    private async Task<GroupTrip> GetAuthorizedGroupAsync(
        Guid groupId,
        Guid userId)
    {
        var group = await _repository.GetGroupAsync(groupId);

        if (group == null ||
            !group.Members.Any(x =>
                x.UserId == userId &&
                x.IsActive &&
                x.User.IsActive))
        {
            throw new KeyNotFoundException(
                "Group not found.");
        }

        return group;
    }

    private static GroupMember GetMember(
        GroupTrip group,
        Guid userId)
    {
        return group.Members.First(x =>
            x.UserId == userId &&
            x.IsActive &&
            x.User.IsActive);
    }

    private static void EnsureTripInProgress(
        GroupTrip group)
    {
        if (group.Status != "InProgress")
        {
            throw new InvalidOperationException(
                "The group trip has not started or has ended.");
        }
    }

    // CHECK LOCATION FRESHNESS
    private static bool HasFreshLocation(
        GroupMember? member,
        DateTime now)
    {
        return member != null &&
            member.IsActive &&
            member.User.IsActive &&
            member.IsSharingLocation &&
            member.Location != null &&
            member.Location.UpdatedAt >=
                now.AddSeconds(-StaleSeconds);
    }

    private static bool HasReliableLocation(
        GroupMember? member,
        DateTime now)
    {
        return HasFreshLocation(member, now) &&
            member!.Location!.Accuracy <= MaxAlertAccuracy;
    }

    // CALCULATE DISTANCE BETWEEN MEMBERS
    private double? GetDistance(
        GroupMember? first,
        GroupMember? second,
        DateTime now)
    {
        if (!HasReliableLocation(first, now) ||
            !HasReliableLocation(second, now))
        {
            return null;
        }

        return _distanceService.CalculateDistance(
            first!.Location!.Latitude,
            first.Location.Longitude,
            second!.Location!.Latitude,
            second.Location.Longitude);
    }

    // EVALUATE DISTANCE ALERTS
    private async Task EvaluateAlertsAsync(
        GroupTrip group,
        DateTime now)
    {
        var openAlerts = await _repository
            .GetOpenAlertsAsync(group.Id);

        var leader = group.Members.FirstOrDefault(x =>
            x.UserId == group.LeaderId);

        foreach (var member in group.Members)
        {
            if (member.UserId == group.LeaderId)
                continue;

            var distance = group.Status == "InProgress"
                ? GetDistance(leader, member, now)
                : null;

            var existingAlerts = openAlerts
                .Where(x =>
                    x.GroupMemberId == member.Id &&
                    x.AlertType == "DistanceExceeded")
                .ToList();

            if (!distance.HasValue)
            {
                if (group.Status != "InProgress" ||
                    !member.IsActive ||
                    !member.User.IsActive ||
                    !member.IsSharingLocation ||
                    leader == null ||
                    !leader.IsSharingLocation)
                {
                    foreach (var alert in existingAlerts)
                    {
                        alert.IsResolved = true;
                        alert.ResolvedAt = now;
                    }
                }

                continue;
            }

            // Account for GPS measurement uncertainty.
            var lowerBound = Math.Max(
                0,
                distance.Value -
                leader!.Location!.Accuracy -
                member.Location!.Accuracy);

            if (lowerBound > group.DistanceLimitMeters)
            {
                var message =
                    $"{member.User.FullName} is approximately " +
                    $"{distance.Value:F0} meters from the group leader.";

                if (existingAlerts.Count == 0)
                {
                    _repository.AddAlert(new GroupAlert
                    {
                        Id = Guid.NewGuid(),
                        GroupTripId = group.Id,
                        GroupMemberId = member.Id,
                        AlertType = "DistanceExceeded",
                        DistanceMeters = distance.Value,
                        Message = message,
                        IsResolved = false,
                        CreatedAt = now
                    });
                }
                else
                {
                    foreach (var alert in existingAlerts)
                    {
                        alert.DistanceMeters = distance.Value;
                        alert.Message = message;
                    }
                }
            }
            else if (distance.Value +
                leader!.Location!.Accuracy +
                member.Location!.Accuracy
                <= group.DistanceLimitMeters)
            {
                foreach (var alert in existingAlerts)
                {
                    alert.IsResolved = true;
                    alert.ResolvedAt = now;
                }
            }
        }
    }

    // MAP RESPONSE
    private MemberLocationResponseDto MapLocation(
        GroupTrip group,
        GroupMember member,
        GroupMember currentMember,
        DateTime now)
    {
        var sharing = group.Status == "InProgress" &&
            member.IsSharingLocation &&
            member.IsActive &&
            member.User.IsActive;

        var location = sharing
            ? member.Location
            : null;

        var leader = group.Members.FirstOrDefault(x =>
            x.UserId == group.LeaderId);

        var distanceFromLeader = sharing
            ? GetDistance(leader, member, now)
            : null;

        var distanceFromMe = sharing
            ? GetDistance(currentMember, member, now)
            : null;

        var isStale = location != null &&
            location.UpdatedAt <
                now.AddSeconds(-StaleSeconds);

        var isOutOfRange =
            distanceFromLeader.HasValue &&
            leader?.Location != null &&
            location != null &&
            distanceFromLeader.Value -
                leader.Location.Accuracy -
                location.Accuracy >
                    group.DistanceLimitMeters;

        var status = !sharing
            ? "NotSharing"
            : location == null
                ? "WaitingForGPS"
                : isStale
                    ? "Stale"
                    : location.Accuracy > MaxAlertAccuracy
                        ? "LowAccuracy"
                        : isOutOfRange
                            ? "OutOfRange"
                            : "Sharing";

        return new MemberLocationResponseDto
        {
            GroupMemberId = member.Id,
            UserId = member.UserId,
            FullName = member.User.FullName,
            AvatarUrl = member.User.AvatarUrl,
            Role = member.Role,

            IsSharingLocation = sharing,

            Latitude = location?.Latitude,
            Longitude = location?.Longitude,
            Accuracy = location?.Accuracy,
            UpdatedAt = location?.UpdatedAt,

            DistanceFromLeader =
                distanceFromLeader.HasValue
                    ? Math.Round(distanceFromLeader.Value, 2)
                    : null,

            DistanceFromMe =
                distanceFromMe.HasValue
                    ? Math.Round(distanceFromMe.Value, 2)
                    : null,

            IsOutOfRange = isOutOfRange,
            IsStale = isStale,
            LocationStatus = status
        };
    }
}