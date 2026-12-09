// <copyright file="IMonsterDropOwnerPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlugIns;

using System.Runtime.InteropServices;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// A plugin interface which can choose another player than the killer to own the drop of a killed monster,
/// e.g. the player which dealt the most damage to a boss.
/// </summary>
[Guid("47F3C6B7-DE3A-4693-B9EA-D61DEC2B8464")]
[PlugInPoint("Monster drop owner", "Plugins which can choose the player who owns the drop of a killed monster.")]
public interface IMonsterDropOwnerPlugIn
{
    /// <summary>
    /// Chooses the player who owns the drop of the killed monster, together with the party of that player.
    /// It's called before <see cref="IAttackableGotKilledPlugIn"/>.
    /// </summary>
    /// <param name="killed">The killed monster.</param>
    /// <param name="args">The killer and the owner, which starts as the killer.</param>
    void ChooseDropOwner(IAttackable killed, MonsterDropOwnerArgs args);
}

/// <summary>
/// The arguments of <see cref="IMonsterDropOwnerPlugIn.ChooseDropOwner"/>.
/// </summary>
public sealed class MonsterDropOwnerArgs
{
    /// <summary>
    /// Initializes a new instance of the <see cref="MonsterDropOwnerArgs"/> class.
    /// </summary>
    /// <param name="killer">The player who killed the monster.</param>
    public MonsterDropOwnerArgs(Player killer)
    {
        this.Killer = killer;
        this.Owner = killer;
    }

    /// <summary>
    /// Gets the player who killed the monster.
    /// </summary>
    public Player Killer { get; }

    /// <summary>
    /// Gets or sets the player who owns the drop.
    /// </summary>
    public Player Owner { get; set; }
}
