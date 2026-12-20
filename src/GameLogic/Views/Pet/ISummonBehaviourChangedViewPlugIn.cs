// <copyright file="ISummonBehaviourChangedViewPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.Views.Pet;

using MUnique.OpenMU.GameLogic.PlayerActions.Items;

/// <summary>
/// Interface of a view whose implementation informs about the behaviour change of the player's summoned monster.
/// </summary>
public interface ISummonBehaviourChangedViewPlugIn : IViewPlugIn
{
    /// <summary>
    /// Informs about the behaviour change of the summoned monster.
    /// </summary>
    /// <param name="behaviour">The behaviour.</param>
    /// <param name="target">The target, when the summon attacks a commanded target.</param>
    ValueTask SummonBehaviourChangedAsync(PetBehaviour behaviour, IAttackable? target);
}
