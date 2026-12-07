// <copyright file="OfflineLevelingAllowance.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.Offline;

using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.Resets;

/// <summary>
/// The daily offline leveling time of an account, as its VIP plan allows it
/// (<see cref="VipResetTier.OfflineLevelingHoursPerDay"/>). The time is counted across the account's
/// characters and starts over at midnight of the reset reward time zone.
/// </summary>
public static class OfflineLevelingAllowance
{
    /// <summary>Gets the time the account's plan allows a day, or null when it sets no limit.</summary>
    /// <param name="player">The player whose account plan is checked.</param>
    /// <returns>The daily allowance; null for no limit.</returns>
    public static TimeSpan? DailyLimit(Player player)
        => VipResetTier.For(player)?.OfflineLevelingHoursPerDay is { } hours
            ? TimeSpan.FromHours(Math.Max(0, hours))
            : null;

    /// <summary>Gets the time the account may still level offline today.</summary>
    /// <param name="player">The player whose account is checked.</param>
    /// <param name="utcNow">The current time.</param>
    /// <returns>The time left today; null when the plan sets no limit.</returns>
    public static TimeSpan? Remaining(Player player, DateTime utcNow)
    {
        if (DailyLimit(player) is not { } limit)
        {
            return null;
        }

        var used = player.Account is { } account ? Used(player, account, utcNow) : TimeSpan.Zero;
        return used >= limit ? TimeSpan.Zero : limit - used;
    }

    /// <summary>
    /// Adds the time between <paramref name="fromUtc"/> and <paramref name="toUtc"/> to the account's
    /// counter. Call it under the player's persistence lock.
    /// </summary>
    /// <param name="player">The offline player.</param>
    /// <param name="fromUtc">The start of the leveled time.</param>
    /// <param name="toUtc">The end of the leveled time.</param>
    public static void Record(Player player, DateTime fromUtc, DateTime toUtc)
    {
        if (toUtc <= fromUtc || player.Account is not { } account)
        {
            return;
        }

        var zone = TimeZone(player);
        var cursor = fromUtc;
        while (cursor < toUtc)
        {
            // Split at midnight, so the time after it counts for the new day.
            var localDay = DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeFromUtc(cursor, zone));
            var nextMidnight = TimeZoneInfo.ConvertTimeToUtc(localDay.AddDays(1).ToDateTime(TimeOnly.MinValue), zone);
            var end = toUtc < nextMidnight ? toUtc : nextMidnight;
            if (GetCounter(player, account, Stats.OfflineLevelingDay) is not { } day
                || GetCounter(player, account, Stats.OfflineLevelingSeconds) is not { } seconds)
            {
                return;
            }

            if ((int)day.Value != localDay.DayNumber)
            {
                day.Value = localDay.DayNumber;
                seconds.Value = 0;
            }

            seconds.Value += (float)(end - cursor).TotalSeconds;
            cursor = end;
        }
    }

    private static TimeSpan Used(Player player, Account account, DateTime utcNow)
    {
        var today = DateOnly.FromDateTime(TimeZoneInfo.ConvertTimeFromUtc(utcNow, TimeZone(player))).DayNumber;
        var day = account.Attributes.FirstOrDefault(stat => stat.Definition?.Id == Stats.OfflineLevelingDay.Id);
        var seconds = account.Attributes.FirstOrDefault(stat => stat.Definition?.Id == Stats.OfflineLevelingSeconds.Id);
        return day is not null && seconds is not null && (int)day.Value == today
            ? TimeSpan.FromSeconds(seconds.Value)
            : TimeSpan.Zero;
    }

    private static TimeZoneInfo TimeZone(Player player)
    {
        var name = player.GameContext.FeaturePlugIns.GetPlugIn<ResetFeaturePlugIn>()?.Configuration?.RewardTimeZone;
        try
        {
            return string.IsNullOrEmpty(name) ? TimeZoneInfo.Utc : TimeZoneInfo.FindSystemTimeZoneById(name);
        }
        catch (TimeZoneNotFoundException)
        {
            return TimeZoneInfo.Utc;
        }
    }

    private static StatAttribute? GetCounter(Player player, Account account, AttributeDefinition definition)
    {
        if (account.Attributes.FirstOrDefault(stat => stat.Definition?.Id == definition.Id) is { } existing)
        {
            return existing;
        }

        if (player.GameContext.Configuration.Attributes.FirstOrDefault(attribute => attribute.Id == definition.Id) is not { } tracked)
        {
            player.Logger.LogWarning("The attribute {Attribute} is missing, so offline leveling time isn't counted.", definition.Designation);
            return null;
        }

        var counter = player.PersistenceContext.CreateNew<StatAttribute>(tracked, 0);
        account.Attributes.Add(counter);
        return counter;
    }
}
