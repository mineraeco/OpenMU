// <copyright file="WorldEventSchedule.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns.PeriodicTasks;

using System.Globalization;
using MUnique.OpenMU.GameLogic.CastleSiege;
using MUnique.OpenMU.GameLogic.Crywolf;
using MUnique.OpenMU.GameLogic.LuckyCoins;
using MUnique.OpenMU.GameLogic.MiniGames;
using MUnique.OpenMU.GameLogic.MiniGames.Doppelganger;
using MUnique.OpenMU.GameLogic.MiniGames.ImperialGuardian;
using MUnique.OpenMU.GameLogic.MiniGames.Kanturu;
using MUnique.OpenMU.GameLogic.PlayerActions.Items.ItemRegistration;
using MUnique.OpenMU.GameLogic.PlayerActions.MiniGames;
using MUnique.OpenMU.GameLogic.PlugIns.ItemRegistration;
using MUnique.OpenMU.GameLogic.PlugIns.WanderingMerchants;
using MUnique.OpenMU.GameLogic.Raklion;

/// <summary>Reads the live world events without creating mini-game instances.</summary>
public static class WorldEventSchedule
{
    /// <summary>Gets a snapshot for a player on this channel.</summary>
    /// <param name="context">The channel that owns the event states.</param>
    /// <param name="utcNow">The snapshot time in UTC.</param>
    /// <param name="culture">The culture for plugin display names.</param>
    /// <returns>The channel's enabled activities.</returns>
    public static IReadOnlyList<WorldEventEntry> Get(IGameContext context, DateTime utcNow, CultureInfo culture)
    {
        var result = new List<WorldEventEntry>();
        var games = context.Configuration.MiniGameDefinitions.Where(d => d.IsAvailable()).Select(d => d.Type).ToHashSet();
        foreach (var plugin in context.PlugInManager.GetActivePlugInsOf<IPeriodicTaskPlugIn>())
        {
            if (plugin is IScheduledPlugIn schedule && plugin is not WanderingMerchantsPlugIn)
            {
                var runner = plugin as IPeriodicMiniGameStartPlugIn;
                if (runner is not null && !games.Contains(runner.Key))
                {
                    continue;
                }

                var run = schedule.GetRunState(context);
                var phase = runner is null
                    ? run.State == PeriodicTaskState.Started ? WorldEventPhase.Active : WorldEventPhase.Scheduled
                    : GetGamePhase(context, runner.Key, WorldEventPhase.Scheduled);
                var enabled = schedule.IsScheduledOn(context);
                if (!enabled && phase == WorldEventPhase.Scheduled && run.State != PeriodicTaskState.Prepared)
                {
                    continue;
                }

                var after = utcNow;
                if (runner?.Key == MiniGameType.Kanturu && KanturuTowerWindow.GetOpenUntilUtc(context) is { } until && until > after)
                {
                    // While the refinery is accessible, the normal battle timetable is suspended.
                    after = until;
                }

                // A scheduled or GM-triggered opening may already be counting down its announcement delay.
                var next = run.State == PeriodicTaskState.Prepared
                    ? run.NextRunUtc
                    : enabled ? schedule.GetNextStartUtc(after, context.ServerTimeZone) : null;
                var key = runner?.Key.ToString() ?? plugin.GetType().GUID.ToString("D");
                result.Add(new(key, UpcomingEvents.GetName(plugin.GetType(), culture), phase, next, FixedSchedule: enabled));
            }
            else if (plugin is CastleSiegePlugIn siege && siege.GetContext(context) is { Configuration.Enabled: true } castle)
            {
                var battle = castle.Schedule.GetNextPeriod(CastleSiegeState.Start, utcNow);
                result.Add(new("CastleSiege", string.Empty, castle.IsEventRunning ? WorldEventPhase.Active : WorldEventPhase.Scheduled, battle?.StartUtc, FixedSchedule: battle is not null));
            }
        }

        if (CrywolfPlugIn.GetContext(context) is { } wolf)
        {
            var running = wolf.IsEventServer ? wolf.State is >= CrywolfState.Notify1 and <= CrywolfState.End : wolf.Occupation == CrywolfOccupationState.War;
            var next = NextCrywolfStart(wolf.Definition, utcNow, context.ServerTimeZone);
            result.Add(new("Crywolf", string.Empty, running ? WorldEventPhase.Active : WorldEventPhase.Scheduled, next, wolf.Definition.GameServerId, FixedSchedule: next.HasValue));
        }

        if (RaklionPlugIn.GetContext(context) is { } raklion)
        {
            result.Add(raklion.State is RaklionState.Notify4 or RaklionState.Standby
                ? new("Raklion", string.Empty, WorldEventPhase.Scheduled, utcNow + raklion.RemainingTime)
                : new("Raklion", string.Empty, raklion.IsEventRunning ? WorldEventPhase.Active : WorldEventPhase.Eggs, Eggs: raklion.AvailableEggs));
        }

        if (games.Contains(MiniGameType.Doppelganger) && context.FeaturePlugIns.GetPlugIn<DoppelgangerFeaturePlugIn>() is not null)
        {
            result.Add(GetTicketGameEntry(context, "Doppelganger", MiniGameType.Doppelganger, MiniGameCooldown.Doppelganger, DoppelgangerContext.GetEventDefinition(context).Cooldown, utcNow));
        }

        if (games.Contains(MiniGameType.ImperialGuardian) && context.FeaturePlugIns.GetPlugIn<ImperialGuardianFeaturePlugIn>() is not null)
        {
            result.Add(GetTicketGameEntry(context, "ImperialGuardian", MiniGameType.ImperialGuardian, MiniGameCooldown.ImperialGuardian, ImperialGuardianFeaturePlugIn.GetEventDefinition(context).Cooldown, utcNow));
        }

        if (LuckyCoinFeaturePlugIn.GetActiveConfiguration(context) is { } coins)
        {
            result.Add(new("LuckyCoins", string.Empty, coins.Rewards.Count > 0 ? WorldEventPhase.Available : WorldEventPhase.Registration));
        }

        if (context.FeaturePlugIns.GetPlugIn<ItemRegistrationFeaturePlugIn>()?.Configuration?.Rules.Any(rule => rule.NpcNumber == 236) == true
            && context.PlugInManager.GetActivePlugInsOf<IItemRegistrationStrategy>().OfType<GoldenArcherRegistrationStrategy>().Any())
        {
            result.Add(new("GoldenArcher", string.Empty, WorldEventPhase.Available));
        }

        return result;
    }

    /// <summary>Finds the next real instant in the weekly Crywolf schedule, including a start next week.</summary>
    /// <param name="definition">The active Crywolf schedule.</param>
    /// <param name="utcNow">The current UTC time.</param>
    /// <param name="zone">The server's configured time zone.</param>
    /// <returns>The next start or null for an empty schedule.</returns>
    internal static DateTime? NextCrywolfStart(CrywolfEventDefinition definition, DateTime utcNow, TimeZoneInfo zone)
    {
        var today = TimeZoneInfo.ConvertTimeFromUtc(utcNow, zone).Date;
        for (var day = 0; day <= 7; day++)
        {
            var date = today.AddDays(day);
            if (!definition.StartDays.Contains(date.DayOfWeek))
            {
                continue;
            }

            var next = definition.StartTimes.Select(time => DateTime.SpecifyKind(date + time.ToTimeSpan(), DateTimeKind.Unspecified))
                .Where(time => !zone.IsInvalidTime(time))
                .Select(time => TimeZoneInfo.ConvertTimeToUtc(time, zone))
                .Where(time => time > utcNow)
                .Min(time => (DateTime?)time);
            if (next.HasValue)
            {
                return next;
            }
        }

        return null;
    }

    /// <summary>
    /// Gets the entry of a game which a party starts with a ticket. During its cooldown it's scheduled
    /// for the end of the cooldown, so that it can be favorited for a reminder.
    /// </summary>
    private static WorldEventEntry GetTicketGameEntry(IGameContext context, string key, MiniGameType type, MiniGameCooldown cooldown, TimeSpan duration, DateTime utcNow)
    {
        var phase = GetGamePhase(context, type, WorldEventPhase.Ticket);
        if (phase == WorldEventPhase.Ticket && cooldown.GetTimeUntilNextGame(duration) is { } remaining && remaining > TimeSpan.Zero)
        {
            return new(key, string.Empty, WorldEventPhase.Scheduled, utcNow + remaining);
        }

        return new(key, string.Empty, phase);
    }

    private static WorldEventPhase GetGamePhase(IGameContext context, MiniGameType type, WorldEventPhase idle)
    {
        var instances = context.MiniGames.GetRunningMiniGames(type).Where(game => game is not KanturuContext { TowerMode: true });
        if (instances.Any(game => game.State == MiniGameState.Open))
        {
            return WorldEventPhase.Open;
        }

        return instances.Any(game => game.State is MiniGameState.Closed or MiniGameState.Playing) ? WorldEventPhase.Active : idle;
    }
}
