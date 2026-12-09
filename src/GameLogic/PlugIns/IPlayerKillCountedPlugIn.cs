// <copyright file="IPlayerKillCountedPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns;

using System.Runtime.InteropServices;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// A plugin interface which is called when a kill of a player raised the player kill count of the killer.
/// Kills which are free of a penalty, like duels, self-defense, rival guilds, killing outlaws or
/// the gens battle zone, don't call it.
/// </summary>
[Guid("17098BD2-8805-4154-B6EA-4E7763EEE7EA")]
[PlugInPoint("Player kill counted", "Plugins which will be executed when a player kill raised the player kill count of the killer.")]
public interface IPlayerKillCountedPlugIn
{
    /// <summary>
    /// Is called after the player kill count of the <paramref name="killer"/> was raised.
    /// </summary>
    /// <param name="killer">The killer.</param>
    /// <param name="killed">The killed player.</param>
    ValueTask PlayerKillCountedAsync(Player killer, Player killed);
}
