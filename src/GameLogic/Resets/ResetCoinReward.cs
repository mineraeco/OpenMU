// <copyright file="ResetCoinReward.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.Resets;

using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.GameLogic.Attributes;

/// <summary>Credits the account and its daily allowance in the same progress save as the reset.</summary>
internal static class ResetCoinReward
{
    /// <summary>Applies the remaining daily allowance to the account of the resetting player.</summary>
    /// <param name="player">The logged-in player, under the packet handler's persistence lock.</param>
    /// <param name="config">The active reset policy.</param>
    /// <param name="utcNow">Time of the reset.</param>
    internal static void Apply(Player player, ResetConfiguration config, DateTime utcNow)
    {
        var tier = config.TierFor((int)(player.Attributes?[Stats.IsVip] ?? 0));
        var perReset = tier?.CoinsPerReset ?? config.CoinsPerReset;
        var dailyLimit = tier?.DailyCoinLimit ?? config.DailyCoinLimit;
        if (perReset <= 0 || dailyLimit <= 0 || player.Account is not { } account)
        {
            return;
        }

        var localTime = TimeZoneInfo.ConvertTimeFromUtc(utcNow, TimeZoneInfo.FindSystemTimeZoneById(config.RewardTimeZone));
        var today = DateOnly.FromDateTime(localTime).DayNumber;
        var day = GetCounter(player, account, Stats.ResetRewardDay);
        var coins = GetCounter(player, account, Stats.ResetRewardCoins);
        var earned = day.Value == today ? (int)coins.Value : 0;
        var reward = Math.Min(Math.Min(perReset, Math.Max(0, dailyLimit - earned)), int.MaxValue - account.WCoinC);
        day.Value = today;
        coins.Value = earned + reward;
        account.WCoinC += reward;
    }

    private static StatAttribute GetCounter(Player player, Account account, AttributeDefinition definition)
    {
        if (account.Attributes.FirstOrDefault(stat => stat.Definition?.Id == definition.Id) is { } existing)
        {
            return existing;
        }

        var tracked = player.GameContext.Configuration.Attributes.First(attribute => attribute.Id == definition.Id);
        var counter = player.PersistenceContext.CreateNew<StatAttribute>(tracked, 0);
        account.Attributes.Add(counter);
        return counter;
    }
}
