-- The keys retain the identity of the two original browser spawns when their placement changes.
WITH locations(map_number, spawn_key, x, y, facing) AS (
    VALUES (3, '171/92', 171, 92, 4),  -- Noria, SouthEast (toward increasing X)
           (0, '149/144', 150, 144, 2) -- Lorencia, SouthWest
), placements AS (
    SELECT md5(concat_ws('/', 'browser/lahap', m."Id", l.spawn_key))::uuid AS id,
           m."Id" AS map_id, npc."Id" AS npc_id, l.x, l.y, l.facing
    FROM locations l
    JOIN config."GameMapDefinition" m ON m."Number" = l.map_number
    JOIN config."MonsterDefinition" npc ON npc."GameConfigurationId" = m."GameConfigurationId"
                                       AND npc."Number" = 256
    WHERE m."GameConfigurationId" IN (SELECT "GameConfigurationId" FROM config."GameServerDefinition")
), changed AS (
    INSERT INTO config."MonsterSpawnArea" AS spawn (
        "Id", "GameMapId", "MonsterDefinitionId", "X1", "Y1", "X2", "Y2",
        "Direction", "Quantity", "SpawnTrigger", "WaveNumber"
    )
    SELECT p.id, p.map_id, p.npc_id, p.x, p.y, p.x, p.y, p.facing, 1, 0, 0
    FROM placements p
    WHERE NOT EXISTS (
        SELECT 1 FROM config."MonsterSpawnArea" s
        WHERE s."Id" <> p.id AND s."GameMapId" = p.map_id AND s."MonsterDefinitionId" = p.npc_id
          AND s."X1" = p.x AND s."X2" = p.x AND s."Y1" = p.y AND s."Y2" = p.y
          AND s."SpawnTrigger" = 0 AND s."Quantity" > 0
    )
    ON CONFLICT ("Id") DO UPDATE SET
        ("X1", "Y1", "X2", "Y2", "Direction") =
        (excluded."X1", excluded."Y1", excluded."X2", excluded."Y2", excluded."Direction")
    WHERE (spawn."X1", spawn."Y1", spawn."X2", spawn."Y2", spawn."Direction") IS DISTINCT FROM
          (excluded."X1", excluded."Y1", excluded."X2", excluded."Y2", excluded."Direction")
    RETURNING 1
)
SELECT count(*) FROM changed;
