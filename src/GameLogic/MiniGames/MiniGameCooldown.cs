// <copyright file="MiniGameCooldown.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.MiniGames;

using System.Collections.Concurrent;
using System.Threading;

/// <summary>
/// Keeps track of the running games of a mini game type and when the last one ended, for a cooldown
/// after which another party can start a new game, e.g. the <see cref="Doppelganger.DoppelgangerEventDefinition.Cooldown"/>.
/// </summary>
/// <remarks>
/// The games of all game servers of the process count, so the cooldown applies to the whole realm
/// when its game servers run in one process.
/// </remarks>
internal sealed class MiniGameCooldown
{
    private readonly ConcurrentDictionary<MiniGameContext, byte> _runningGames = new();

    private long _lastEndedTicks;

    /// <summary>
    /// Gets the cooldown of the doppelganger games.
    /// </summary>
    public static MiniGameCooldown Doppelganger { get; } = new();

    /// <summary>
    /// Gets the cooldown of the imperial guardian games.
    /// </summary>
    public static MiniGameCooldown ImperialGuardian { get; } = new();

    /// <summary>
    /// Registers a created game.
    /// </summary>
    /// <param name="game">The game.</param>
    public void GameCreated(MiniGameContext game) => this._runningGames.TryAdd(game, 0);

    /// <summary>
    /// Registers a game which ended. The cooldown starts with the first call; calling it again for the same game changes nothing.
    /// </summary>
    /// <param name="game">The game.</param>
    public void GameEnded(MiniGameContext game)
    {
        if (this._runningGames.TryRemove(game, out _))
        {
            Interlocked.Exchange(ref this._lastEndedTicks, DateTime.UtcNow.Ticks);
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
    public TimeSpan? GetTimeUntilNextGame(TimeSpan cooldown)
    {
        if (cooldown <= TimeSpan.Zero)
        {
            return TimeSpan.Zero;
        }

        if (!this._runningGames.IsEmpty)
        {
            return null;
        }

        var remaining = new DateTime(Interlocked.Read(ref this._lastEndedTicks), DateTimeKind.Utc) + cooldown - DateTime.UtcNow;
        return remaining > TimeSpan.Zero ? remaining : TimeSpan.Zero;
    }
}
