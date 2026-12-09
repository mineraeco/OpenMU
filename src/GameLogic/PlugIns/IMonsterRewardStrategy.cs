// <copyright file="IMonsterRewardStrategy.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns;

using System.Runtime.InteropServices;
using MUnique.OpenMU.PlugIns;

/// <summary>A server-specific reward that replaces, or adds to, the normal drop roll for a monster number.</summary>
[Guid("21C20347-EA7D-45D7-9352-28724D97B533")]
[PlugInPoint("Monster reward strategies", "Select a guaranteed reward for a specific monster.")]
public interface IMonsterRewardStrategy : IStrategyPlugIn<short>
{
    /// <summary>Gets the map on which to replace the drop, or null for all maps.</summary>
    ushort? MapNumber => null;

    /// <summary>Gets a value indicating whether the monster drops its normal drops besides the reward.</summary>
    bool KeepsNormalDrops => false;

    /// <summary>Creates the reward, or returns null to defer to the normal drop tables.</summary>
    /// <param name="configuration">The active game configuration.</param>
    Item? CreateReward(GameConfiguration configuration);
}
