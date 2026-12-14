// <copyright file="IGensContributionChangedPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns;

using System.Runtime.InteropServices;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// A plugin interface which is called when a kill in the gens battle zone changed the contribution points of a gens member.
/// </summary>
[Guid("5B2E8C41-7A9D-4F36-B1E0-93C6D2A84F17")]
[PlugInPoint("Gens contribution changed", "Plugins which will be executed when a kill in the gens battle zone changed the contribution points of a gens member.")]
public interface IGensContributionChangedPlugIn
{
    /// <summary>
    /// Is called after the contribution points of the <paramref name="player"/> changed.
    /// </summary>
    /// <param name="player">The player whose contribution points changed.</param>
    /// <param name="gens">The gens of the player.</param>
    /// <param name="change">The actual change of the contribution points; negative, when the player lost points.</param>
    /// <param name="byMonsterKill"><c>true</c>, when the change comes from killing monsters; <c>false</c>, when it comes from a player kill.</param>
    ValueTask GensContributionChangedAsync(Player player, GensType gens, int change, bool byMonsterKill);
}
