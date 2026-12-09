// <copyright file="GuildMemberActivity.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Persistence;

using MUnique.OpenMU.Interfaces;

/// <summary>
/// The activity of a guild member: when the account of the character was last seen in the game.
/// </summary>
/// <param name="GuildId">The identifier of the guild.</param>
/// <param name="GuildName">The name of the guild.</param>
/// <param name="CharacterId">The identifier of the character.</param>
/// <param name="CharacterName">The name of the character.</param>
/// <param name="Position">The position of the character in the guild.</param>
/// <param name="LastSeen">The time when the account of the character was last seen in the game.</param>
/// <param name="Resets">The number of resets of the character.</param>
public sealed record GuildMemberActivity(Guid GuildId, string GuildName, Guid CharacterId, string CharacterName, GuildPosition Position, DateTime LastSeen, int Resets = 0)
{
    /// <summary>
    /// Gets the identifier of the attribute definition of the resets (<c>Stats.Resets</c> of the game logic).
    /// </summary>
    public static Guid ResetsAttributeId { get; } = new("89A891A7-F9F9-4AB5-AF36-12056E53A5F7");
}
