// <copyright file="OfflineLevelingTimeLimitPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.Offline;

using System.Runtime.CompilerServices;
using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic.Bots;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.GameLogic.PlugIns.PeriodicTasks;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Counts the time of the offline leveling sessions against the daily allowance of the account's VIP
/// plan (<see cref="OfflineLevelingAllowance"/>) and ends a session when the allowance is used up.
/// </summary>
[PlugIn]
[Display(Name = nameof(PlugInResources.OfflineLevelingTimeLimitPlugIn_Name), Description = nameof(PlugInResources.OfflineLevelingTimeLimitPlugIn_Description), ResourceType = typeof(PlugInResources))]
[Guid("a11a82ca-3f8f-4ada-b442-fd56d938cf2e")]
public sealed class OfflineLevelingTimeLimitPlugIn : IPeriodicTaskPlugIn
{
    /// <summary>
    /// The least time left today for which a session may start; less would end right at the first check.
    /// </summary>
    internal static readonly TimeSpan MinimumTimeToStart = TimeSpan.FromMinutes(1);

    /// <summary>The time between two counts of the running sessions.</summary>
    private static readonly TimeSpan CheckInterval = TimeSpan.FromMinutes(1);

    /// <summary>The end of the time which is already counted, for each running session.</summary>
    private readonly ConditionalWeakTable<OfflinePlayer, StrongBox<DateTime>> _countedUntil = new();

    /// <summary>
    /// The time of the next count, for each game server: the plugin instance is shared by the game servers of a process.
    /// </summary>
    private readonly PerServerSchedule _schedule = new();

    /// <inheritdoc />
    public async ValueTask ExecuteTaskAsync(GameContext gameContext)
    {
        if (!this._schedule.TryStartRun(gameContext, CheckInterval))
        {
            return;
        }

        var now = DateTime.UtcNow;
        foreach (var player in gameContext.OfflinePlayerManager.OfflinePlayers)
        {
            if (player is BotPlayer
                || player.PlayerState.CurrentState != PlayerState.EnteredWorld
                || player.AccountLoginName is not { } loginName)
            {
                continue;
            }

            try
            {
                if (await this.CountAsync(player, now).ConfigureAwait(false))
                {
                    player.Logger.LogInformation("Offline leveling of {Account} ended: the daily time of its plan is used up.", loginName);
                    await gameContext.OfflinePlayerManager.StopAsync(loginName).ConfigureAwait(false);
                }
            }
            catch (Exception ex)
            {
                player.Logger.LogError(ex, "Error when counting the offline leveling time of {Account}.", loginName);
            }
        }
    }

    /// <inheritdoc />
    public void ForceStart()
    {
        this._schedule.ForceStart();
    }

    /// <summary>Counts the time since the last count of the session.</summary>
    /// <param name="player">The offline player.</param>
    /// <param name="now">The current time.</param>
    /// <returns><c>true</c>, if the daily allowance is used up.</returns>
    private async ValueTask<bool> CountAsync(OfflinePlayer player, DateTime now)
    {
        if (OfflineLevelingAllowance.DailyLimit(player) is null)
        {
            return false;
        }

        var countedUntil = this._countedUntil.GetValue(player, p => new StrongBox<DateTime>(p.StartTimestamp));
        var from = countedUntil.Value;
        countedUntil.Value = now;
        await player.RunPersistenceExclusiveAsync(() =>
        {
            OfflineLevelingAllowance.Record(player, from, now);
            return ValueTask.CompletedTask;
        }).ConfigureAwait(false);

        return OfflineLevelingAllowance.Remaining(player, now) <= TimeSpan.Zero;
    }
}
