// <copyright file="MiniGameCooldown.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.MiniGames;

using System.Collections.Concurrent;
using System.Threading;

/// <summary>
/// Keeps track of the running games of a mini game type and when the last one was completed, for a cooldown
/// after which another party can start a new game, e.g. the <see cref="Doppelganger.DoppelgangerEventDefinition.Cooldown"/>.
/// A game which was lost only blocks new games for <see cref="LostGameCooldown"/>, so the map of the lost game
/// is surely closed before the next party enters.
/// </summary>
/// <remarks>
/// The games of all game servers of the process count, so the cooldown applies to the whole realm
/// when its game servers run in one process.
/// </remarks>
internal sealed class MiniGameCooldown
{
    private readonly ConcurrentDictionary<MiniGameContext, byte> _runningGames = new();

    private long _lastEndedTicks;

    private long _lastLostTicks;

    /// <summary>
    /// Gets the time after a lost game until another party can start a game.
    /// </summary>
    public static TimeSpan LostGameCooldown { get; } = TimeSpan.FromMinutes(5);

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
    /// Registers a game which ended. Only the first call for a game counts.
    /// </summary>
    /// <param name="game">The game.</param>
    /// <param name="completed">If set to <c>true</c>, the game was completed and the cooldown starts, otherwise the <see cref="LostGameCooldown"/>.</param>
    public void GameEnded(MiniGameContext game, bool completed)
    {
        if (!this._runningGames.TryRemove(game, out _))
        {
            return;
        }

        if (completed)
        {
            Interlocked.Exchange(ref this._lastEndedTicks, DateTime.UtcNow.Ticks);
        }
        else
        {
            Interlocked.Exchange(ref this._lastLostTicks, DateTime.UtcNow.Ticks);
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

        var now = DateTime.UtcNow;
        var afterCompleted = new DateTime(Interlocked.Read(ref this._lastEndedTicks), DateTimeKind.Utc) + cooldown - now;
        var afterLost = new DateTime(Interlocked.Read(ref this._lastLostTicks), DateTimeKind.Utc) + LostGameCooldown - now;
        var remaining = afterCompleted > afterLost ? afterCompleted : afterLost;
        return remaining > TimeSpan.Zero ? remaining : TimeSpan.Zero;
    }
}
