// <copyright file="ServerController.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Web.AdminPanel.API
{
    using System.Globalization;
    using System.Text.Json;
    using Microsoft.AspNetCore.Authorization;
    using Microsoft.AspNetCore.Mvc;
    using MUnique.OpenMU.GameLogic;
    using MUnique.OpenMU.GameLogic.Bots;
    using MUnique.OpenMU.GameLogic.NPC;
    using MUnique.OpenMU.GameLogic.Offline;
    using MUnique.OpenMU.GameLogic.PlugIns.PeriodicTasks;
    using MUnique.OpenMU.GameLogic.Raklion;
    using MUnique.OpenMU.GameServer;
    using MUnique.OpenMU.GameServer.RemoteView;
    using MUnique.OpenMU.Interfaces;
    using MUnique.OpenMU.Pathfinding;
    using MUnique.OpenMU.Persistence;
    using MUnique.OpenMU.Web.AdminPanel.Auth;
    using MUnique.OpenMU.Web.AdminPanel.Operations;

    /// <summary>
    /// Server API controller.
    /// </summary>
    /// <remarks>
    /// This is the public API of the server, meant to be used by external applications like a
    /// game launcher or a website. Unlike the rest of the admin panel, it accepts an API key in
    /// addition to the authentication cookie, because such an application can't go through an
    /// interactive login with a second factor.
    /// </remarks>
    [Route("api/")]
    [Authorize(AuthenticationSchemes = ApiKeyAuthenticationDefaults.ApiSchemes, Policy = AdminPolicies.Viewer)]
    public class ServerController : Controller
    {
        private readonly IDictionary<int, IGameServer> _gameServers;
        private readonly ServerWriteOperations _operations;

        /// <summary>
        /// Initializes a new instance of the <see cref="ServerController"/> class.
        /// </summary>
        /// <param name="gameServers">The game servers.</param>
        /// <param name="operations">The audited server operations.</param>
        public ServerController(IDictionary<int, IGameServer> gameServers, ServerWriteOperations operations)
        {
            this._gameServers = gameServers;
            this._operations = operations;
        }

        /// <summary>
        /// Sends a global message to the specified server.
        /// </summary>
        /// <param name="id">The server id.</param>
        /// <param name="msg">The message.</param>
        /// <remarks>
        /// This is the only endpoint of the API which does something instead of reporting
        /// something, so it requires the operator role and not just the viewer role.
        /// </remarks>
        [HttpPost]
        [Route("send/{id=0}")]
        [Authorize(AuthenticationSchemes = ApiKeyAuthenticationDefaults.ApiSchemes, Policy = AdminPolicies.AuthenticatedOperator)]
        public async Task<IActionResult> SendGlobalMessageAsync(int id, [FromQuery(Name = "msg")] string msg)
        {
            await this._operations.SendMessageAsync(id, msg, MessageType.GoldenCenter, this.HttpContext.RequestAborted).ConfigureAwait(false);
            return this.Ok("Done");
        }

        /// <summary>
        /// Gets a flag, if the specified account is currently online.
        /// </summary>
        /// <param name="accountName">Name of the account.</param>
        /// <returns>True, when online.</returns>
        [HttpGet]
        [Route("is-online/{accountName=0}")]
        public async Task<bool> GetIsOnlineAsync(string accountName)
        {
            var isOnline = false;

            foreach (var server in this._gameServers.Values.OfType<GameServer>())
            {
                var players = await server.Context.GetPlayersAsync().ConfigureAwait(false);
                if (players.Any(p => p.Account?.LoginName == accountName))
                {
                    isOnline = true;
                    break;
                }
            }

            return isOnline;
        }

        /// <summary>Returns the public population across game channels.</summary>
        [AllowAnonymous]
        [HttpGet("population")]
        public async Task<IActionResult> PopulationAsync()
        {
            var onlinePlayers = 0;
            foreach (var server in this._gameServers.Values.OfType<GameServer>())
            {
                var players = await server.Context.GetPlayersAsync().ConfigureAwait(false);
                onlinePlayers += players.Count(IsPlaying);
            }

            return this.Ok(new { state = "Online", onlinePlayers });
        }

        /// <summary>
        /// Returns the public event phases and Season 6 boss availability for a running channel.
        /// </summary>
        /// <param name="id">The game channel identifier.</param>
        /// <returns>A read-only snapshot of the channel.</returns>
        [AllowAnonymous]
        [HttpGet("world-activities/{id:int}")]
        public async Task<IActionResult> WorldActivitiesAsync(int id)
        {
            if (!this._gameServers.TryGetValue(id, out var instance)
                || instance is not GameServer { ServerState: ServerState.Started } server)
            {
                return this.NotFound();
            }

            // The Season 6 map and monster identifiers for the six illusions and Kundun.
            (ushort Map, short Monster)[] kalimaBosses = [(24, 161), (25, 181), (26, 189), (27, 197), (28, 267), (29, 338), (36, 275)];
            var kalima = new bool?[kalimaBosses.Length];
            for (var i = 0; i < kalimaBosses.Length; i++)
            {
                var (map, monster) = kalimaBosses[i];
                kalima[i] = await IsBossAliveAsync(server.Context, map, monster).ConfigureAwait(false);
            }

            const ushort hatcheryMapNumber = 58;
            const short selupanMonsterNumber = 459;
            var raklion = RaklionPlugIn.GetContext(server.Context);
            var selupan = raklion is null
                ? (bool?)null
                : await IsBossAliveAsync(server.Context, hatcheryMapNumber, selupanMonsterNumber).ConfigureAwait(false);
            var now = DateTime.UtcNow;
            var raklionState = raklion?.State;
            var raklionNextUtc = raklionState is RaklionState.Notify4 or RaklionState.Standby && raklion is not null
                ? now + raklion.RemainingTime
                : (DateTime?)null;
            var events = WorldEventSchedule.Get(server.Context, now, CultureInfo.InvariantCulture)
                .Select(entry => new { entry.Key, Phase = entry.Phase.ToString(), entry.NextStartUtc });
            return this.Ok(new { kalima, selupan, raklionState = raklionState?.ToString(), raklionNextUtc, raklionEggs = raklion?.AvailableEggs, events });
        }

        /// <summary>
        /// Gets the server state.
        /// </summary>
        [HttpGet]
        [Route("status")]
        public async Task<IActionResult> ServerStateAsync()
        {
            var list = new List<string>();
            var sum = 0;
            var onlinePlayers = 0;
            foreach (var server in this._gameServers.Values.OfType<GameServer>())
            {
                var players = await server.Context.GetPlayersAsync().ConfigureAwait(false);
                list.AddRange(players.Select(player => player.GetName()));
                sum += server.Context.PlayerCount;
                onlinePlayers += players.Count(IsPlaying);
            }

            var item = new
            {
                state = "Online",
                players = sum,
                onlinePlayers,
                playersList = list,
            };

            return this.Ok(JsonSerializer.Serialize(item));
        }

        private static async ValueTask<bool?> IsBossAliveAsync(IGameContext context, ushort mapNumber, short monsterNumber)
        {
            var map = await context.GetMapAsync(mapNumber, createIfNotExists: false).ConfigureAwait(false);
            return map?.GetAttackablesInRange(new Point(127, 127), 256)
                .OfType<AttackableNpcBase>()
                .Any(monster => monster.Definition.Number == monsterNumber && monster.IsAlive);
        }

        /// <summary>
        /// Counts the connected players and the characters which level offline (<c>/offlevel</c>), as
        /// their owners keep playing them; bots aren't players.
        /// </summary>
        private static bool IsPlaying(Player player)
            => player switch
            {
                BotPlayer => false,
                OfflinePlayer { SelectedCharacter: not null } => player.PlayerState.CurrentState.IsLoggedIn(),
                RemotePlayer { HasActiveConnection: true, SelectedCharacter: not null } => player.PlayerState.CurrentState.IsLoggedIn(),
                _ => false,
            };
    }
}
