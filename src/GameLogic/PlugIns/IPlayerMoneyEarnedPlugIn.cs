// <copyright file="IPlayerMoneyEarnedPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns;

using System.Runtime.InteropServices;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// A plugin interface which is called when a player earned money from the game itself: money of killed
/// monsters (picked up or added directly, also as a party share), an item sold to a merchant npc, or the
/// zen reward of an item registration (e.g. the Golden Archer).
/// Money which only changes hands between players or storages (trade, personal store, vault) doesn't call it.
/// </summary>
[Guid("5B0E8C3A-6F2D-4E71-9A34-2C8D7F1B6E05")]
[PlugInPoint("Player money earned", "Plugins which will be executed when a player earned money from monsters, merchants or item registrations.")]
public interface IPlayerMoneyEarnedPlugIn
{
    /// <summary>
    /// Is called after the money was added to the inventory of the player.
    /// </summary>
    /// <param name="player">The player.</param>
    /// <param name="amount">The amount which was added.</param>
    void MoneyEarned(Player player, int amount);
}
