// <copyright file="GensGuildRules.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.Gens;

using MUnique.OpenMU.Interfaces;

/// <summary>
/// The rules for servers on which the guild master chooses the gens of the whole guild
/// (<see cref="GensConfiguration.GuildMasterChoosesGens"/>).
/// </summary>
public static class GensGuildRules
{
    /// <summary>
    /// Determines whether the player is in a guild, but not its master, so its gens follows the guild master.
    /// </summary>
    /// <param name="player">The player.</param>
    /// <returns><c>true</c>, if the gens of the player follows its guild master.</returns>
    public static bool FollowsGuildMaster(Player player)
    {
        return player.GuildStatus is { Position: not GuildPosition.GuildMaster };
    }

    /// <summary>
    /// Gets the gens of the master of the guild of the player.
    /// </summary>
    /// <param name="player">The player.</param>
    /// <returns>The gens of the guild master; <c>null</c>, if it couldn't be determined.</returns>
    public static async ValueTask<GensType?> GetGuildMasterGensAsync(Player player)
    {
        if (player.GuildStatus is not { } status
            || player.GameContext is not IGameServerContext context
            || await context.GuildServer.GetGuildAsync(status.GuildId).ConfigureAwait(false) is not DataModel.Entities.Guild guild
            || guild.Members.ToList().FirstOrDefault(m => m.Status == GuildPosition.GuildMaster) is not { } master)
        {
            return null;
        }

        // A separate context, so that the gens membership of the master isn't tracked by the context of the player.
        using var persistenceContext = context.PersistenceContextProvider.CreateNewPlayerContext(context.Configuration);
        return (await persistenceContext.GetGensMemberAsync(master.Id).ConfigureAwait(false))?.Gens ?? GensType.None;
    }

    /// <summary>
    /// Puts the player into the gens, or out of its gens, when it's <see cref="GensType.None"/>.
    /// A player which changes its gens starts over with its contribution.
    /// </summary>
    /// <param name="player">The player.</param>
    /// <param name="gens">The gens.</param>
    /// <param name="configuration">The gens configuration.</param>
    /// <returns><c>true</c>, if the gens of the player changed.</returns>
    public static async ValueTask<bool> FollowGensAsync(Player player, GensType gens, GensConfiguration configuration)
    {
        if (player.SelectedCharacter is not { } character)
        {
            return false;
        }

        var changed = await player.RunPersistenceExclusiveAsync(async () =>
        {
            var member = await player.GetGensMemberAsync().ConfigureAwait(false);
            if ((member?.Gens ?? GensType.None) == gens)
            {
                return false;
            }

            if (gens == GensType.None)
            {
                member!.Gens = GensType.None;
                member.Contribution = 0;
                member.Rank = 0;
                member.RankingPosition = 0;
                member.LeftAt = DateTime.UtcNow;
            }
            else
            {
                if (member is null)
                {
                    member = player.PersistenceContext.CreateNew<GensMember>();
                    member.CharacterId = character.Id;
                    player.GensMember = member;
                }

                member.Gens = gens;
                member.Contribution = configuration.StartingContribution;
                member.Rank = configuration.StartingRank;
                member.RankingPosition = 0;
                member.JoinedAt = DateTime.UtcNow;
            }

            await player.SaveProgressAsync().ConfigureAwait(false);
            return true;
        }).ConfigureAwait(false);

        if (changed)
        {
            player.Logger.LogInformation("Player {player} follows its guild master into the gens {gens}.", player, gens);
            await player.ShowChangedGensAsync().ConfigureAwait(false);
        }

        return changed;
    }

    /// <summary>
    /// Puts the online members of the guild of the master into the gens of the master.
    /// Members which are offline follow when they enter the game.
    /// </summary>
    /// <param name="master">The guild master.</param>
    /// <param name="gens">The new gens of the guild master.</param>
    /// <param name="configuration">The gens configuration.</param>
    /// <returns>The task.</returns>
    public static async ValueTask MoveGuildAsync(Player master, GensType gens, GensConfiguration configuration)
    {
        if (master.GuildStatus is not { Position: GuildPosition.GuildMaster } status)
        {
            return;
        }

        var members = new List<Player>();
        await master.GameContext.ForEachPlayerAsync(player =>
        {
            if (player != master && player.GuildStatus?.GuildId == status.GuildId)
            {
                members.Add(player);
            }

            return Task.CompletedTask;
        }).ConfigureAwait(false);

        foreach (var member in members)
        {
            await FollowGensAsync(member, gens, configuration).ConfigureAwait(false);
        }
    }
}
