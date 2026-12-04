// <copyright file="Program.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

using System.Text.Json;
using System.Text.Json.Nodes;
using MekkaMU.CombatPower;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using MUnique.OpenMU.DataModel.Configuration;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.NPC;
using MUnique.OpenMU.GameLogic.PlugIns;
using MUnique.OpenMU.Interfaces;
using MUnique.OpenMU.Persistence.EntityFramework;
using MUnique.OpenMU.Persistence.EntityFramework.Json;
using MUnique.OpenMU.Persistence.InMemory;
using MUnique.OpenMU.PlugIns;
using Npgsql;

var connection = new NpgsqlConnectionStringBuilder
{
    Host = Environment.GetEnvironmentVariable("DB_HOST") ?? "database",
    Port = int.Parse(Environment.GetEnvironmentVariable("PGPORT") ?? "5432"),
    Database = "openmu",
    Username = "mekkamu_cp",
    Password = Environment.GetEnvironmentVariable("CP_DB_PASSWORD"),
    ApplicationName = "Combat power",
};
ConnectionConfigurator.Initialize(new ConfigurationConnection(connection.ConnectionString));
JsonConverterRegistry.RegisterConverter(new LocalizedStringJsonConverter());
JsonConverterRegistry.RegisterConverter(new BinaryAsHexJsonConverter());
var log = NullLoggerFactory.Instance;
var provider = new PersistenceContextProvider(log, null);
using var configuration = provider.CreateNewConfigurationContext();
var id = await configuration.GetDefaultGameConfigurationIdAsync(default) ?? throw new InvalidOperationException("Game configuration unavailable.");
var config = await configuration.GetByIdAsync<GameConfiguration>(id) ?? throw new InvalidOperationException("Missing game configuration.");
var world = new GameContext(config, new InMemoryPersistenceContextProvider(), new MapInitializer(config, NullLogger<MapInitializer>.Instance,
    NullDropGenerator.Instance, null), log, new PlugInManager(null, log, null, null), NullDropGenerator.Instance, new ConfigurationChangeMediator());
var factory = new ActorFactory(world);
var spawn = config.Maps.SelectMany(map => map.MonsterSpawns.Select(s => (map, s))).First(x => x.s.MonsterDefinition?.Number == 351);
var wolf = new Monster(spawn.s, spawn.s.MonsterDefinition!, new GameMap(spawn.map, TimeSpan.FromMinutes(1), 8),
    NullDropGenerator.Instance, new NullMonsterIntelligence(), world.PlugInManager, world.PathFinderPool);
var settings = config.PlugInConfigurations.Single(p => p.TypeId == typeof(SpeedHackDetectPlugIn).GUID);
var speedJson = JsonNode.Parse(settings.CustomConfiguration!)!.AsObject();
if (speedJson["AttackSpeedProfiles"] is JsonObject wrapper) speedJson["AttackSpeedProfiles"] = wrapper["$values"]!.DeepClone();
var speed = speedJson.Deserialize<SpeedHackDetectConfiguration>()!;
var json = new JsonSerializerOptions(JsonSerializerDefaults.Web);
var delays = JsonSerializer.Deserialize<Dictionary<int, int>>(File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "skill-delays.json")))!;
var seeds = File.ReadAllText(Path.Combine(AppContext.BaseDirectory, "references.json"));
await using var db = new NpgsqlConnection(connection.ConnectionString);
await db.OpenAsync();
await using (var initialize = await db.BeginTransactionAsync())
await using (var seed = new NpgsqlCommand("""
    SELECT pg_advisory_xact_lock(20421,60);
    WITH seeded AS (
      INSERT INTO mu_plugins.cp_reference(profiles) SELECT @seeds::jsonb
      WHERE (SELECT jsonb_array_length(profiles) FROM mu_plugins.cp_reference ORDER BY revision DESC LIMIT 1)
        IS DISTINCT FROM 7 RETURNING revision
    ) INSERT INTO mu_plugins.cp_dirty(actor) SELECT id FROM mu_plugins.cp_eligible,seeded ORDER BY id
      ON CONFLICT(actor) DO UPDATE SET ticket=EXCLUDED.ticket
    """, db, initialize))
{
    seed.Parameters.AddWithValue("seeds", seeds);
    await seed.ExecuteNonQueryAsync();
    await initialize.CommitAsync();
}
Player[] references = [];
CombatCalculator? calculator = null;
long revision = 0;
var once = args.Contains("--once");
while (true)
{
    // Serialize consumers. A new ticket written during the calculation survives acknowledgement.
    await using var transaction = await db.BeginTransactionAsync();
    await using var claim = new NpgsqlCommand("SELECT pg_advisory_xact_lock(20421,60)", db, transaction);
    await claim.ExecuteNonQueryAsync();
    await using var current = new NpgsqlCommand("SELECT revision FROM mu_plugins.cp_reference ORDER BY revision DESC LIMIT 1", db, transaction);
    var latest = (long)(await current.ExecuteScalarAsync())!;
    if (latest != revision)
    {
        await using var read = new NpgsqlCommand("SELECT profiles::text FROM mu_plugins.cp_reference WHERE revision=@v", db, transaction);
        read.Parameters.AddWithValue("v", latest);
        var builds = JsonSerializer.Deserialize<Loadout[]>((string)(await read.ExecuteScalarAsync())!, json)!;
        foreach (var old in references) await old.DisposeAsync();
        references = builds.Select(factory.Create).ToArray();
        calculator = new CombatCalculator(references, wolf, speed, delays);
        revision = latest;
    }
    await using var expired = new NpgsqlCommand("""
        INSERT INTO mu_plugins.cp_dirty(actor)
          SELECT s.actor FROM mu_plugins.cp_score s JOIN mu_plugins.cp_eligible e ON e.id=s.actor
          WHERE s.revision=@v AND s.expires_at<=now() ORDER BY s.actor ON CONFLICT DO NOTHING
        """, db, transaction);
    expired.Parameters.AddWithValue("v", revision);
    await expired.ExecuteNonQueryAsync();
    var jobs = new List<(Guid Id, long Ticket, Loadout? Build)>();
    await using (var read = new NpgsqlCommand("""
        SELECT d.actor,d.ticket,CASE WHEN e.id IS NOT NULL THEN mu_plugins.cp_loadout(e.id)::text END
        FROM mu_plugins.cp_dirty d LEFT JOIN mu_plugins.cp_eligible e ON e.id=d.actor ORDER BY d.ticket LIMIT 32
        """, db, transaction))
    await using (var reader = await read.ExecuteReaderAsync())
        while (await reader.ReadAsync()) jobs.Add((reader.GetGuid(0), reader.GetInt64(1), reader.IsDBNull(2) ? null : JsonSerializer.Deserialize<Loadout>(reader.GetString(2), json)));
    foreach (var job in jobs)
    {
        if (job.Build is { } build)
        {
            await using var player = factory.Create(build);
            var score = calculator!.Evaluate(player);
            await using var save = new NpgsqlCommand("""
                INSERT INTO mu_plugins.cp_score(revision,actor,pvp,pvm,expires_at)
                SELECT @v,id,@pvp,@pvm,@expiry FROM mu_plugins.cp_eligible WHERE id=@id
                ON CONFLICT(revision,actor) DO UPDATE SET pvp=EXCLUDED.pvp,pvm=EXCLUDED.pvm,expires_at=EXCLUDED.expires_at
                """, db, transaction);
            save.Parameters.AddWithValue("v", revision);
            save.Parameters.AddWithValue("id", job.Id);
            save.Parameters.AddWithValue("pvp", score.Pvp);
            save.Parameters.AddWithValue("pvm", score.Pvm);
            save.Parameters.AddWithValue("expiry", NpgsqlTypes.NpgsqlDbType.TimestampTz, (object?)build.ExpiresAt?.UtcDateTime ?? DBNull.Value);
            await save.ExecuteNonQueryAsync();
        }
        await using var done = new NpgsqlCommand("DELETE FROM mu_plugins.cp_dirty WHERE actor=@id AND ticket=@ticket", db, transaction);
        done.Parameters.AddWithValue("id", job.Id);
        done.Parameters.AddWithValue("ticket", job.Ticket);
        await done.ExecuteNonQueryAsync();
    }

    // Publish a whole generation together; keep serving the previous generation during recalibration.
    if (jobs.Count < 32)
    {
        await using var publish = new NpgsqlCommand("""
            SELECT mu_plugins.cp_publish(@v);
            DELETE FROM mu_plugins.cp_score s USING mu_plugins.cp_reference r WHERE r.active AND s.revision<r.revision;
            """, db, transaction);
        publish.Parameters.AddWithValue("v", revision);
        await publish.ExecuteNonQueryAsync();
    }
    await transaction.CommitAsync();
    if (jobs.Count > 0) Console.WriteLine($"Updated {jobs.Count} queued characters for CP revision {revision}.");
    if (jobs.Count < 32)
    {
        if (once) break;
        await Task.Delay(TimeSpan.FromSeconds(10));
    }
}

internal sealed class ConfigurationConnection(string connection) : IDatabaseConnectionSettingProvider
{
    public Task? Initialization => null;
    public Task InitializeAsync(CancellationToken cancellationToken) => Task.CompletedTask;
    public ConnectionSetting GetConnectionSetting<T>() where T : DbContext => GetConnectionSetting(typeof(T));
    public ConnectionSetting GetConnectionSetting(Type type) => new() { ContextTypeName = type.FullName, ConnectionString = connection, DatabaseEngine = DatabaseEngine.Npgsql };
}
