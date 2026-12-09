// <copyright file="DoppelgangerCooldown.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.MiniGames.Doppelganger;

using System.Collections.Concurrent;
using System.Threading;

/// <summary>
/// Keeps track of the running doppelganger games and when the last one ended, for the
/// <see cref="DoppelgangerEventDefinition.Cooldown"/>.
/// </summary>
/// <remarks>
/// The games of all game servers of the process count, so the cooldown applies to the whole realm
/// when its game servers run in one process.
/// </remarks>
internal static class DoppelgangerCooldown
{
    private static readonly ConcurrentDictionary<DoppelgangerContext, byte> RunningGames = new();

    private static long _lastEndedTicks;

    /// <summary>
    /// Registers a created game.
    /// </summary>
    /// <param name="game">The game.</param>
    public static void GameCreated(DoppelgangerContext game) => RunningGames.TryAdd(game, 0);

    /// <summary>
    /// Registers a game which ended. Calling it again for the same game changes nothing.
    /// </summary>
    /// <param name="game">The game.</param>
    public static void GameEnded(DoppelgangerContext game)
    {
        if (RunningGames.TryRemove(game, out _))
        {
            Interlocked.Exchange(ref _lastEndedTicks, DateTime.UtcNow.Ticks);
        }
    }

    /// <summary>
    /// Gets the time until another party can start a game.
    /// </summary>
    /// <param name="cooldown">The configured cooldown.</param>
    /// <returns>
    /// <see cref="TimeSpan.Zero"/> when a game can start, <see langword="null"/> while a game runs,
    /// otherwise the remaining time of the cooldown.
    /// </returns>
    public static TimeSpan? GetTimeUntilNextGame(TimeSpan cooldown)
    {
        if (cooldown <= TimeSpan.Zero)
        {
            return TimeSpan.Zero;
        }

        if (!RunningGames.IsEmpty)
        {
            return null;
        }

        var remaining = new DateTime(Interlocked.Read(ref _lastEndedTicks), DateTimeKind.Utc) + cooldown - DateTime.UtcNow;
        return remaining > TimeSpan.Zero ? remaining : TimeSpan.Zero;
    }
}
