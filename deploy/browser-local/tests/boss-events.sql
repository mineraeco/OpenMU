-- Verify the MekkaMU Season Six configuration after applying mekkamu-hunting.sql.
DO $test$
DECLARE
    game uuid;
    waits interval[];
    egg_count integer;
    bundles integer[];
BEGIN
    SELECT "GameConfigurationId" INTO STRICT game FROM config."AttributeDefinition"
    WHERE "Id" = '195474d6-59a2-4033-9c30-8628ecc0097e';

    SELECT array_agg(m."RespawnDelay" ORDER BY map."Number") INTO waits FROM config."MonsterSpawnArea" a
    JOIN config."GameMapDefinition" map ON map."Id" = a."GameMapId"
    JOIN config."MonsterDefinition" m ON m."Id" = a."MonsterDefinitionId"
    WHERE map."GameConfigurationId" = game AND (map."Number",m."Number") IN
        ((24,161),(25,181),(26,189),(27,197),(28,267),(29,338),(31,295),(36,275));
    IF waits IS DISTINCT FROM ARRAY['1h','1h','1h','1h','1h','90 minutes','2h','2h']::interval[] THEN
        RAISE EXCEPTION 'Unexpected Kalima and Erohim respawns: %', waits;
    END IF;

    IF NOT EXISTS (
        SELECT FROM config."PlugInConfiguration" p WHERE p."GameConfigurationId" = game
          AND p."TypeId" = '06d18a9e-2919-4c17-9dbc-6e4f7756495c' AND p."IsActive"
          AND coalesce(p."CustomConfiguration"::jsonb #> '{Timetable,$values}', p."CustomConfiguration"::jsonb->'Timetable')
            = (SELECT jsonb_agg(to_char(make_time(h,0,0), 'HH24:MI:SS') ORDER BY h) FROM generate_series(0,22,2) h)
    ) THEN RAISE EXCEPTION 'Unexpected Golden Invasion timetable';
    END IF;

    SELECT sum(a."Quantity") INTO egg_count FROM config."MonsterSpawnArea" a
    JOIN config."GameMapDefinition" map ON map."Id" = a."GameMapId"
    JOIN config."MonsterDefinition" m ON m."Id" = a."MonsterDefinitionId"
    WHERE map."GameConfigurationId" = game AND map."Number" = 58
        AND m."Number" BETWEEN 460 AND 462 AND a."WaveNumber" = 1;
    IF egg_count IS DISTINCT FROM 15 OR EXISTS (
        SELECT * FROM (VALUES
          ('c5a1e7d3-8b24-4f69-9e0a-6d3b2f7c4e18'::uuid, '{"HatcheryOpenDelay":"06:00:00"}'::jsonb),
          ('b57d7832-a072-4d83-a45d-8ee6ab42babe', '{"ExcellentPercent":100,"ExcellentOptions":1,"SecondExcellentOptionPercent":50,"LuckPercent":50}')
        ) expected(id, rule) WHERE NOT EXISTS (
            SELECT FROM config."PlugInConfiguration" p WHERE p."GameConfigurationId" = game
                AND p."TypeId" = expected.id AND p."IsActive" AND p."CustomConfiguration"::jsonb @> expected.rule
        )
    ) THEN RAISE EXCEPTION 'Unexpected boss configuration or egg count (%)', egg_count;
    END IF;

    SELECT array_agg(i."Number"::int ORDER BY i."Number") INTO bundles FROM config."MonsterDefinition" m
    JOIN config."DropItemGroup" g ON g."MonsterId" = m."Id"
    JOIN config."DropItemGroupItemDefinition" link ON link."DropItemGroupId" = g."Id"
    JOIN config."ItemDefinition" i ON i."Id" = link."ItemDefinitionId"
    WHERE m."GameConfigurationId" = game AND m."Number" = 135 AND m."NumberOfMaximumItemDrops" = 1
        AND g."Chance" = 1 AND g."ItemLevel" = 0 AND i."Group" = 12 AND i."IsActive";
    IF bundles IS DISTINCT FROM ARRAY[30,31,136,137,138,140,141] THEN
        RAISE EXCEPTION 'Unexpected White Wizard rewards: %', bundles;
    END IF;
END
$test$;
