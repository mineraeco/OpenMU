// <copyright file="OfflineLevelingAllowanceTest.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Tests;

using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.Offline;
using MUnique.OpenMU.GameLogic.Resets;

/// <summary>
/// Tests for <see cref="OfflineLevelingAllowance"/>.
/// </summary>
[TestFixture]
public class OfflineLevelingAllowanceTest
{
    /// <summary>Midnight in São Paulo on 2 December 2026, in UTC.</summary>
    private static readonly DateTime Midnight = new(2026, 12, 2, 3, 0, 0, DateTimeKind.Utc);

    /// <summary>Each plan allows its own hours a day: Free none, Bronze 2, Silver 5, Gold 8.</summary>
    /// <param name="tier">The account's VIP tier.</param>
    /// <param name="hours">The hours the tier allows.</param>
    [TestCase(0, 0)]
    [TestCase(1, 2)]
    [TestCase(2, 5)]
    [TestCase(3, 8)]
    public async Task PlanSetsTheDailyHoursAsync(int tier, int hours)
    {
        var (player, _) = await CreatePlayerAsync(tier).ConfigureAwait(false);

        Assert.That(OfflineLevelingAllowance.DailyLimit(player), Is.EqualTo(TimeSpan.FromHours(hours)));
        Assert.That(OfflineLevelingAllowance.Remaining(player, Midnight.AddHours(1)), Is.EqualTo(TimeSpan.FromHours(hours)));
    }

    /// <summary>A plan without a configured value keeps offline leveling unlimited.</summary>
    [Test]
    public async Task NoValueMeansNoLimitAsync()
    {
        var (player, _) = await CreatePlayerAsync(1, configure: false).ConfigureAwait(false);

        Assert.That(OfflineLevelingAllowance.DailyLimit(player), Is.Null);
        Assert.That(OfflineLevelingAllowance.Remaining(player, Midnight), Is.Null);
    }

    /// <summary>The used time is subtracted, and only the part after midnight counts for the new day.</summary>
    [Test]
    public async Task UsedTimeRenewsAtLocalMidnightAsync()
    {
        var (player, counters) = await CreatePlayerAsync(1).ConfigureAwait(false);

        OfflineLevelingAllowance.Record(player, Midnight.AddHours(-1.5), Midnight.AddMinutes(-30));
        Assert.That(OfflineLevelingAllowance.Remaining(player, Midnight.AddMinutes(-30)), Is.EqualTo(TimeSpan.FromHours(1)));

        OfflineLevelingAllowance.Record(player, Midnight.AddMinutes(-30), Midnight.AddMinutes(45));
        Assert.That(OfflineLevelingAllowance.Remaining(player, Midnight.AddMinutes(45)), Is.EqualTo(TimeSpan.FromMinutes(75)));
        Assert.That(counters[1].Value, Is.EqualTo(45 * 60));

        OfflineLevelingAllowance.Record(player, Midnight.AddMinutes(45), Midnight.AddHours(3));
        Assert.That(OfflineLevelingAllowance.Remaining(player, Midnight.AddHours(3)), Is.EqualTo(TimeSpan.Zero));
    }

    private static async Task<(Player Player, List<StatAttribute> Counters)> CreatePlayerAsync(int tier, bool configure = true)
    {
        var player = await PlayerTestHelper.CreatePlayerAsync().ConfigureAwait(false);
        var counters = new List<StatAttribute>
        {
            new(Stats.OfflineLevelingDay, 0),
            new(Stats.OfflineLevelingSeconds, 0),
        };
        Moq.Mock.Get(player.Account!).Setup(a => a.Attributes).Returns(counters);
        player.Attributes!.AddElement(new ConstantElement(tier), Stats.IsVip);
        double?[] hours = configure ? [0, 2, 5, 8] : [null, null, null, null];
        var configuration = new ResetConfiguration
        {
            RewardTimeZone = "America/Sao_Paulo",
            VipTiers = Enumerable.Range(0, 4).Select(t => new VipResetTier { Tier = t, OfflineLevelingHoursPerDay = hours[t] }).ToList(),
        };
        player.GameContext.FeaturePlugIns.AddPlugIn(new ResetFeaturePlugIn { Configuration = configuration }, true);
        return (player, counters);
    }
}
