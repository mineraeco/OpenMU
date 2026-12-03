// <copyright file="GuildMembershipRequest.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.Guild;

using MUnique.OpenMU.Interfaces;

/// <summary>
/// A pending invitation or application bound to the two characters and the master's guild.
/// </summary>
/// <param name="Sender">The player who opened the dialog.</param>
/// <param name="Master">The guild master.</param>
/// <param name="Member">The prospective member.</param>
/// <param name="MasterId">The master's character when the dialog opened.</param>
/// <param name="MemberId">The recruit's character when the dialog opened.</param>
/// <param name="GuildId">The guild receiving the member.</param>
/// <param name="Expires">The UTC deadline for the recipient's answer.</param>
internal sealed record GuildMembershipRequest(Player Sender, Player Master, Player Member, Guid MasterId, Guid MemberId, uint GuildId, DateTime Expires)
{
    /// <summary>Gets a value indicating whether the request still belongs to these characters and guild.</summary>
    internal bool IsCurrent => DateTime.UtcNow < this.Expires && this.Master.SelectedCharacter?.Id == this.MasterId
        && this.Member.SelectedCharacter?.Id == this.MemberId && this.Master.GuildStatus?.GuildId == this.GuildId;

    /// <summary>Captures the identities for this dialog before any asynchronous validation.</summary>
    /// <param name="sender">The player initiating the request.</param>
    /// <param name="master">The current guild master.</param>
    /// <param name="member">The prospective member.</param>
    internal static GuildMembershipRequest? Create(Player sender, Player master, Player member)
        => master.SelectedCharacter is { } leader && member.SelectedCharacter is { } recruit && master.GuildStatus is { Position: GuildPosition.GuildMaster } guild
            ? new GuildMembershipRequest(sender, master, member, leader.Id, recruit.Id, guild.GuildId, DateTime.UtcNow.AddMinutes(1))
            : null;
}
