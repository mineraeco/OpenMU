// <copyright file="GuildRequestAction.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.Guild;

using System.ComponentModel;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.GameLogic.Views.Guild;
using MUnique.OpenMU.Interfaces;

/// <summary>
/// Action to request guild membership from a guild master player.
/// </summary>
public class GuildRequestAction
{
    /// <summary>
    /// Requests the guild from the guild master player with the specified id.
    /// </summary>
    /// <param name="player">The player.</param>
    /// <param name="guildMasterId">The guild master identifier.</param>
    public async ValueTask RequestGuildAsync(Player player, ushort guildMasterId)
    {
        if (player.CurrentMap?.GetObject(guildMasterId) is not Player target || target == player)
        {
            return;
        }

        var inviting = player.GuildStatus?.Position == GuildPosition.GuildMaster;
        var master = inviting ? player : target;
        var member = inviting ? target : player;
        var error = CheckParticipants(master, member);
        if (error is not null)
        {
            await player.InvokeViewPlugInAsync<IGuildJoinResponsePlugIn>(p => p.ShowGuildJoinResponseAsync(error.Value)).ConfigureAwait(false);
            return;
        }

        var request = GuildMembershipRequest.Create(player, master, member);
        if (request is null || await IsGuildJoinDeniedAsync(member, master).ConfigureAwait(false) || !request.IsCurrent)
        {
            return;
        }

        if (!target.TrySetGuildRequest(request))
        {
            await player.InvokeViewPlugInAsync<IGuildJoinResponsePlugIn>(p => p.ShowGuildJoinResponseAsync(GuildRequestAnswerResult.GuildMasterOrRequesterIsBusy)).ConfigureAwait(false);
            return;
        }

        await target.InvokeViewPlugInAsync<IShowGuildJoinRequestPlugIn>(p => p.ShowGuildJoinRequestAsync(player)).ConfigureAwait(false);
    }

    /// <summary>Checks the current character roles and interaction state for either request direction.</summary>
    /// <param name="master">The guild master.</param>
    /// <param name="member">The prospective member.</param>
    internal static GuildRequestAnswerResult? CheckParticipants(Player master, Player member)
    {
        if (member.GuildStatus is not null)
        {
            return GuildRequestAnswerResult.AlreadyHaveGuild;
        }

        if (master.GuildStatus?.Position != GuildPosition.GuildMaster)
        {
            return GuildRequestAnswerResult.NotTheGuildMaster;
        }

        if (master.SelectedCharacter is null || member.SelectedCharacter is null || master.CurrentMap is null
            || master.CurrentMap != member.CurrentMap || !master.IsInRange(member, 10)
            || master.PlayerState.CurrentState != PlayerState.EnteredWorld || member.PlayerState.CurrentState != PlayerState.EnteredWorld)
        {
            return GuildRequestAnswerResult.GuildMasterOrRequesterIsBusy;
        }

        return member.Level < 6 ? GuildRequestAnswerResult.MinimumLevel6 : null;
    }

    /// <summary>
    /// Determines whether a <see cref="IGuildJoinRequestingPlugIn"/> denies the request to join the guild.
    /// </summary>
    /// <param name="requester">The player which requests to join the guild.</param>
    /// <param name="guildMaster">The guild master.</param>
    /// <returns><c>true</c>, if the request is denied; otherwise, <c>false</c>.</returns>
    internal static async ValueTask<bool> IsGuildJoinDeniedAsync(Player requester, Player guildMaster)
    {
        if (requester.GameContext.PlugInManager.GetPlugInPoint<IGuildJoinRequestingPlugIn>() is not { } plugInPoint)
        {
            return false;
        }

        var eventArgs = new CancelEventArgs();
        await plugInPoint.GuildJoinRequestingAsync(requester, guildMaster, eventArgs).ConfigureAwait(false);
        return eventArgs.Cancel;
    }
}