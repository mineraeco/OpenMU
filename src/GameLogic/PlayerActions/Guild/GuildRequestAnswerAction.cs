// <copyright file="GuildRequestAnswerAction.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.PlayerActions.Guild;

using MUnique.OpenMU.GameLogic.Views.Guild;
using MUnique.OpenMU.Interfaces;

/// <summary>
/// Action for a guild master player to answer the guild membership request.
/// </summary>
public class GuildRequestAnswerAction
{
    /// <summary>
    /// Answers the request.
    /// </summary>
    /// <param name="player">The player.</param>
    /// <param name="accept">If set to <c>true</c>, the membership has been accepted. Otherwise, not.</param>
    /// <param name="requesterId">The sender identified by the client's response.</param>
    public async ValueTask AnswerRequestAsync(Player player, bool accept, ushort? requesterId = null)
    {
        if (player.GameContext is not IGameServerContext context || player.TakeGuildRequest(requesterId) is not { } request)
        {
            return;
        }

        var result = accept ? await JoinAsync(request, context).ConfigureAwait(false) : GuildRequestAnswerResult.Refused;
        await request.Sender.InvokeViewPlugInAsync<IGuildJoinResponsePlugIn>(p => p.ShowGuildJoinResponseAsync(result)).ConfigureAwait(false);
    }

    private static async ValueTask<GuildRequestAnswerResult> JoinAsync(GuildMembershipRequest request, IGameServerContext context)
    {
        if (!request.Member.TryBeginGuildJoin())
        {
            return GuildRequestAnswerResult.GuildMasterOrRequesterIsBusy;
        }

        try
        {
            if (!request.IsCurrent || await GuildRequestAction.IsGuildJoinDeniedAsync(request.Member, request.Master).ConfigureAwait(false))
            {
                return GuildRequestAnswerResult.Refused;
            }

            if (GuildRequestAction.CheckParticipants(request.Master, request.Member) is { } error)
            {
                return error;
            }

            if (!request.IsCurrent || request.Member.SelectedCharacter is not { } character)
            {
                return GuildRequestAnswerResult.Refused;
            }

            await context.GuildServer.CreateGuildMemberAsync(request.GuildId, character.Id, character.Name, GuildPosition.NormalMember, context.Id).ConfigureAwait(false);
            return GuildRequestAnswerResult.Accepted;
        }
        finally
        {
            request.Member.EndGuildJoin();
        }
    }
}
