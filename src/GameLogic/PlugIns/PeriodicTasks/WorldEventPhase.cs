// <copyright file="WorldEventPhase.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns.PeriodicTasks;

/// <summary>Event states reported to players in the world schedule.</summary>
public enum WorldEventPhase
{
    /// <summary>Waiting for the next scheduled start.</summary>
    Scheduled,

    /// <summary>A live entrance is open.</summary>
    Open,

    /// <summary>The event is underway.</summary>
    Active,

    /// <summary>A new instance can be started by presenting a ticket.</summary>
    Ticket,

    /// <summary>The hatchery is waiting for players to destroy the eggs.</summary>
    Eggs,

    /// <summary>A permanent NPC activity is available.</summary>
    Available,

    /// <summary>Registration is available but exchange rewards are not configured.</summary>
    Registration,
}
