// <copyright file="WorldEventEntry.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns.PeriodicTasks;

/// <summary>A player-facing event on the current channel.</summary>
/// <param name="Key">Stable event identifier, independent of the player's language.</param>
/// <param name="Name">Localized fallback name for a scheduled plugin.</param>
/// <param name="Phase">The live phase or the activity's entry method.</param>
/// <param name="NextStartUtc">The next eligible start, when known.</param>
/// <param name="Channel">The hosting channel for a restricted event.</param>
/// <param name="FixedSchedule">Whether the activity follows this channel's timetable.</param>
/// <param name="Eggs">Number of live hatchery eggs during the egg phase.</param>
public sealed record WorldEventEntry(string Key, string Name, WorldEventPhase Phase, DateTime? NextStartUtc = null, int? Channel = null, bool FixedSchedule = false, int? Eggs = null);
