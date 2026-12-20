// <copyright file="SummonBehaviourChangedViewPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameServer.RemoteView.Pet;

using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.PlayerActions.Items;
using MUnique.OpenMU.GameLogic.Views;
using MUnique.OpenMU.GameLogic.Views.Pet;
using MUnique.OpenMU.Network.Packets.ClientToServer;
using MUnique.OpenMU.Network.Packets.ServerToClient;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// Tells the game client the behaviour of the summoned monster, with a pet mode packet of <see cref="SummonPet.Type"/>.
/// </summary>
[PlugIn]
[Display(Name = nameof(PlugInResources.SummonBehaviourChangedViewPlugIn_Name), Description = nameof(PlugInResources.SummonBehaviourChangedViewPlugIn_Description), ResourceType = typeof(PlugInResources))]
[Guid("5B0E3D1C-7A64-4F0B-9E1A-3C2D8E6F4A17")]
internal class SummonBehaviourChangedViewPlugIn : ISummonBehaviourChangedViewPlugIn
{
    private readonly RemotePlayer _player;

    /// <summary>
    /// Initializes a new instance of the <see cref="SummonBehaviourChangedViewPlugIn"/> class.
    /// </summary>
    /// <param name="player">The player.</param>
    public SummonBehaviourChangedViewPlugIn(RemotePlayer player)
    {
        this._player = player;
    }

    /// <inheritdoc/>
    public async ValueTask SummonBehaviourChangedAsync(PetBehaviour behaviour, IAttackable? target)
    {
        var mode = behaviour switch
        {
            PetBehaviour.AttackRandom => PetCommandMode.AttackRandom,
            PetBehaviour.AttackWithOwner => PetCommandMode.AttackWithOwner,
            PetBehaviour.AttackTarget => PetCommandMode.AttackTarget,
            _ => PetCommandMode.Normal,
        };
        await this._player.Connection.SendPetModeAsync(mode, target?.GetId(this._player) ?? 0xFFFF, SummonPet.Type).ConfigureAwait(false);
    }
}
