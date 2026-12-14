// <copyright file="IGuildAssignedPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns;

using System.Runtime.InteropServices;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// A plugin interface which is called when the guild server assigned a guild to a player,
/// e.g. when the player entered the game or joined a guild.
/// </summary>
[Guid("3C7D1E95-6A2B-4F08-9E41-B85A0D2C6F73")]
[PlugInPoint("Guild assigned", "Plugins which will be executed when the guild server assigned a guild to a player.")]
public interface IGuildAssignedPlugIn
{
    /// <summary>
    /// Is called after the guild status of the <paramref name="player"/> was set.
    /// </summary>
    /// <param name="player">The player, with its new <see cref="Player.GuildStatus"/>.</param>
    ValueTask GuildAssignedAsync(Player player);
}
