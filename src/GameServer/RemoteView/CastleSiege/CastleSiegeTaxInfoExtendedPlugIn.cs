// <copyright file="CastleSiegeTaxInfoExtendedPlugIn.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameServer.RemoteView.CastleSiege;

using System.Runtime.InteropServices;
using MUnique.OpenMU.GameLogic.Views.CastleSiege;
using MUnique.OpenMU.Network.Packets.ServerToClient;
using MUnique.OpenMU.Network.PlugIns;
using MUnique.OpenMU.PlugIns;

/// <summary>
/// The extended implementation of the <see cref="ICastleSiegeTaxInfoPlugIn"/>, which also sends
/// the Land of Trials entrance fee and whether the Land of Trials is open to everyone.
/// </summary>
/// <remarks>
/// MekkaMU: rated at Season 6 Episode 3, because the MekkaMU web client identifies itself as that
/// client (version 10404). The extra fields follow the original 15 bytes, so a client which only
/// knows <see cref="CastleSiegeTaxInfoResponse"/> still reads its fields at the same offsets.
/// </remarks>
[PlugIn]
[Display(Name = nameof(PlugInResources.CastleSiegeTaxInfoExtendedPlugIn_Name), Description = nameof(PlugInResources.CastleSiegeTaxInfoExtendedPlugIn_Description), ResourceType = typeof(PlugInResources))]
[Guid("77DB9842-ECB6-44BA-B2E4-675430B79EE5")]
[MinimumClient(6, 3, ClientLanguage.Invariant)]
public class CastleSiegeTaxInfoExtendedPlugIn : ICastleSiegeTaxInfoPlugIn
{
    private readonly RemotePlayer _player;

    /// <summary>
    /// Initializes a new instance of the <see cref="CastleSiegeTaxInfoExtendedPlugIn"/> class.
    /// </summary>
    /// <param name="player">The player.</param>
    public CastleSiegeTaxInfoExtendedPlugIn(RemotePlayer player) => this._player = player;

    /// <inheritdoc />
    public ValueTask ShowTaxInfoAsync(
        CastleSiegeRequestResult result,
        byte chaosTax,
        byte storeTax,
        long tributeMoney,
        int huntZoneFee,
        bool isHuntZonePublic)
        => this._player.Connection?.SendCastleSiegeTaxInfoExtendedResponseAsync(
            (byte)result,
            chaosTax,
            storeTax,
            checked((ulong)tributeMoney),
            checked((uint)huntZoneFee),
            isHuntZonePublic) ?? default;
}
