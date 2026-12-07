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
-- at the foot of the refinery pillar, beside her and above the stairs the players come up.
WITH placement AS (
 SELECT md5(concat_ws('/', 'mekkamu/refinery-vault', m."Id"))::uuid AS id, m."Id" AS map_id, npc."Id" AS npc_id
 FROM config."GameMapDefinition" m
 JOIN config."MonsterDefinition" npc ON npc."GameConfigurationId"=m."GameConfigurationId" AND npc."Number"=240
 WHERE m."Number"=39 AND m."GameConfigurationId" IN (SELECT id FROM mekka_config)
), changed AS (
 INSERT INTO config."MonsterSpawnArea" AS spawn (
   "Id","GameMapId","MonsterDefinitionId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
 SELECT p.id,p.map_id,p.npc_id,79,175,79,175,3,1,0,0 FROM placement p
 ON CONFLICT ("Id") DO UPDATE SET ("X1","Y1","X2","Y2","Direction")=
   (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 WHERE (spawn."X1",spawn."Y1",spawn."X2",spawn."Y2",spawn."Direction") IS DISTINCT FROM
   (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

-- Party experience: 2% for each class line in the party (up to 10% with five), counting only the
-- members within 10 steps of the killer. The attributes come from the party experience update (version 2).
WITH wanted(attribute_id, value) AS (
 VALUES ('5e8b1c2a-7d44-4f0b-9c3e-2a61d8f0b917'::uuid, 0.02::real),
        ('c3a0f7d9-1b6e-4e28-8f55-6d2b9e4a70c1'::uuid, 10::real)
), changed AS (
 UPDATE config."ConstValueAttribute" a SET "Value"=w.value
 FROM wanted w
 WHERE a."DefinitionId"=w.attribute_id AND a."CharacterClassId" IS NULL
   AND a."GameConfigurationId" IN (SELECT id FROM mekka_config) AND a."Value" IS DISTINCT FROM w.value
 RETURNING 1
) INSERT INTO changed_world SELECT * FROM changed;

SELECT count(*) FROM changed_world;
COMMIT;
