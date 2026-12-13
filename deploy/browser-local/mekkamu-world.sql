-- NPC placements and party rules of MekkaMU. Apply to both a new and a running installation.
-- Prints the number of changed rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE mekka_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';
CREATE TEMP TABLE changed_world (n int) ON COMMIT DROP;

-- Leo, the MU Helper NPC (371), stands at 130,127 in Lorencia, one step south of the default 130,126.
WITH changed AS (
 UPDATE config."MonsterSpawnArea" s SET "X1"=130,"X2"=130,"Y1"=127,"Y2"=127
 FROM config."MonsterDefinition" npc, config."GameMapDefinition" m
 WHERE npc."Id"=s."MonsterDefinitionId" AND m."Id"=s."GameMapId"
   AND npc."GameConfigurationId" IN (SELECT id FROM mekka_config) AND npc."Number"=371 AND m."Number"=0
   AND s."X1"=130 AND s."Y1"=126 AND s."X2"=130 AND s."Y2"=126
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

-- A vault keeper (Safety Guardian, 240) in the Kanturu refinery, next to Elpis (77,177 on map 39),
-- right of the refinery pillar at 81,180, where the owner asked for it (placed at 79,175, then 81,177).
WITH placement AS (
 SELECT md5(concat_ws('/', 'mekkamu/refinery-vault', m."Id"))::uuid AS id, m."Id" AS map_id, npc."Id" AS npc_id
 FROM config."GameMapDefinition" m
 JOIN config."MonsterDefinition" npc ON npc."GameConfigurationId"=m."GameConfigurationId" AND npc."Number"=240
 WHERE m."Number"=39 AND m."GameConfigurationId" IN (SELECT id FROM mekka_config)
), changed AS (
 INSERT INTO config."MonsterSpawnArea" AS spawn (
   "Id","GameMapId","MonsterDefinitionId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
 SELECT p.id,p.map_id,p.npc_id,81,180,81,180,3,1,0,0 FROM placement p
 ON CONFLICT ("Id") DO UPDATE SET ("X1","Y1","X2","Y2","Direction")=
   (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 WHERE (spawn."X1",spawn."Y1",spawn."X2",spawn."Y2",spawn."Direction") IS DISTINCT FROM
   (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

-- Party experience: 10% for each class line in the party (up to 50% with five), counting only the
-- members within 10 steps of the killer. The attributes come from the party experience update (version 2).
WITH wanted(attribute_id, value) AS (
 VALUES ('5e8b1c2a-7d44-4f0b-9c3e-2a61d8f0b917'::uuid, 0.10::real),
        ('c3a0f7d9-1b6e-4e28-8f55-6d2b9e4a70c1'::uuid, 10::real)
), changed AS (
 UPDATE config."ConstValueAttribute" a SET "Value"=w.value
 FROM wanted w
 WHERE a."DefinitionId"=w.attribute_id AND a."CharacterClassId" IS NULL
   AND a."GameConfigurationId" IN (SELECT id FROM mekka_config) AND a."Value" IS DISTINCT FROM w.value
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

-- Elpis' Gemstone Refinery (crafting 33): 80% as before, and a fee of 1,000,000 zen per Gemstone (the
-- official guide asks 50,000; the owner raised it). The client shows the same numbers (ELPIS_REFINERY in economy.ts).
WITH changed AS (
 UPDATE config."SimpleCraftingSettings" s SET "SuccessPercent"=80,"Money"=1000000
 FROM config."ItemCrafting" c, config."MonsterDefinition" npc
 WHERE c."SimpleCraftingSettingsId"=s."Id" AND npc."Id"=c."MonsterDefinitionId" AND c."Number"=33
   AND npc."Number"=368 AND npc."GameConfigurationId" IN (SELECT id FROM mekka_config)
   AND (s."SuccessPercent",s."Money") IS DISTINCT FROM (80,1000000)
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

-- Lumen the Barmaid (255) also sells a Gemstone (slot 80) and a Jewel of Guardian (slot 81), free cells
-- of her store's eleventh row, so the refinery and the harmony items are easy to test.
WITH wanted(slot, item_group, item_number) AS (VALUES (80, 14, 41), (81, 14, 31)
), changed AS (
 INSERT INTO data."Item" ("Id","ItemStorageId","DefinitionId","ItemSlot","Durability","Level","HasSkill","SocketCount")
 SELECT md5(concat_ws('/', 'mekkamu/lumen-store', npc."Id", w.slot))::uuid, npc."MerchantStoreId", d."Id", w.slot, 1, 0, false, 0
 FROM wanted w
 JOIN config."MonsterDefinition" npc ON npc."Number"=255 AND npc."GameConfigurationId" IN (SELECT id FROM mekka_config)
 JOIN config."ItemDefinition" d ON d."GameConfigurationId"=npc."GameConfigurationId" AND d."Group"=w.item_group AND d."Number"=w.item_number
 WHERE npc."MerchantStoreId" IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM data."Item" i WHERE i."ItemStorageId"=npc."MerchantStoreId" AND i."ItemSlot"=w.slot)
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

-- Kalima 7 (map 36) drops the Jewel of Guardian like Land of Trials (map 31): the same group, 0.1%.
WITH changed AS (
 INSERT INTO config."GameMapDefinitionDropItemGroup" ("GameMapDefinitionId","DropItemGroupId")
 SELECT kalima."Id", l."DropItemGroupId"
 FROM config."GameMapDefinition" trials
 JOIN config."GameMapDefinitionDropItemGroup" l ON l."GameMapDefinitionId"=trials."Id"
 JOIN config."DropItemGroupItemDefinition" x ON x."DropItemGroupId"=l."DropItemGroupId"
 JOIN config."ItemDefinition" d ON d."Id"=x."ItemDefinitionId" AND d."Group"=14 AND d."Number"=31
 JOIN config."GameMapDefinition" kalima ON kalima."GameConfigurationId"=trials."GameConfigurationId" AND kalima."Number"=36
 WHERE trials."Number"=31 AND trials."GameConfigurationId" IN (SELECT id FROM mekka_config)
 ON CONFLICT DO NOTHING
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

-- /move loren: Valley of Loren at the spot where you arrive walking in from Lorencia (the exit gate
-- 29,37-30,42 on map 30), from level 10 like that gate, for 5,000 zen. The index is outside the
-- client's MoveReq table, so the warp window keeps its own list and only the command reaches it.
WITH gate AS (
 SELECT g."Id" AS gate, c.id AS cfg
 FROM config."ExitGate" g JOIN config."GameMapDefinition" m ON m."Id"=g."MapId"
 JOIN mekka_config c ON c.id=m."GameConfigurationId"
 WHERE m."Number"=30 AND (g."X1",g."Y1",g."X2",g."Y2")=(29,37,30,42)
), changed AS (
 INSERT INTO config."WarpInfo" ("Id","Index","Name","Costs","LevelRequirement","IsWarpable","GateId","GameConfigurationId")
 SELECT md5('mekka/warp/loren')::uuid, 60, 'Loren', 5000, 10, true, gate, cfg FROM gate
 ON CONFLICT ("Id") DO UPDATE SET "Index"=excluded."Index","Name"=excluded."Name","Costs"=excluded."Costs",
   "LevelRequirement"=excluded."LevelRequirement","IsWarpable"=excluded."IsWarpable","GateId"=excluded."GateId"
 WHERE (config."WarpInfo"."Index",config."WarpInfo"."Name",config."WarpInfo"."Costs",config."WarpInfo"."LevelRequirement",
        config."WarpInfo"."IsWarpable",config."WarpInfo"."GateId")
   IS DISTINCT FROM (excluded."Index",excluded."Name",excluded."Costs",excluded."LevelRequirement",excluded."IsWarpable",excluded."GateId")
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

-- /move raklion2: Raklion (map 57) at 80,115, from level 280 like Raklion, for 15,000 zen. The client adds
-- the row to its Move window under Raklion (index 49 is free).
WITH changed AS (
 INSERT INTO config."ExitGate" ("Id","MapId","X1","Y1","X2","Y2","Direction","IsSpawnGate")
 SELECT md5('mekka/gate/raklion2/'||c.id)::uuid, m."Id", 80, 115, 80, 115, 0, false
 FROM mekka_config c JOIN config."GameMapDefinition" m ON m."GameConfigurationId"=c.id AND m."Number"=57
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;
WITH changed AS (
 INSERT INTO config."WarpInfo" ("Id","Index","Name","Costs","LevelRequirement","IsWarpable","GateId","GameConfigurationId")
 SELECT md5('mekka/warp/raklion2')::uuid, 49, 'Raklion2', 15000, 280, true, md5('mekka/gate/raklion2/'||c.id)::uuid, c.id FROM mekka_config c
 ON CONFLICT ("Id") DO UPDATE SET "Index"=excluded."Index","Name"=excluded."Name","Costs"=excluded."Costs",
   "LevelRequirement"=excluded."LevelRequirement","IsWarpable"=excluded."IsWarpable","GateId"=excluded."GateId"
 WHERE (config."WarpInfo"."Index",config."WarpInfo"."Name",config."WarpInfo"."Costs",config."WarpInfo"."LevelRequirement",
        config."WarpInfo"."IsWarpable",config."WarpInfo"."GateId")
   IS DISTINCT FROM (excluded."Index",excluded."Name",excluded."Costs",excluded."LevelRequirement",excluded."IsWarpable",excluded."GateId")
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

SELECT count(*) FROM changed_world;
COMMIT;
