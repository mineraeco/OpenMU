// <copyright file="SummonPet.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameServer.RemoteView.Pet;

using MUnique.OpenMU.Network.Packets.ClientToServer;

/// <summary>
/// The pet type with which the pet command and pet mode packets address the player's summoned monster.
/// </summary>
/// <remarks>
/// The original client knows only the Dark Raven (0) and the Dark Horse (1). The MekkaMU client commands the
/// elf's summon with the same packets and this value.
/// </remarks>
internal static class SummonPet
{
    /// <summary>
    /// The pet type of the summoned monster.
    /// </summary>
    public const PetType Type = (PetType)2;
}
