-- MekkaMU: the Goblin which the elf summons has 1 billion health (owner, 15 December 2026, for fun).
-- It is its own monster (601), a copy of the Goblin (26) with that health: the Goblins of the maps and of the
-- events keep theirs. The MekkaMU summon goblin plugin summons 601; the client draws it black with red eyes.
-- Apply to both a new and a running installation. Prints the number of changed configuration rows;
-- the game server must restart when it is not 0. A second run changes nothing.
BEGIN;
CREATE TEMP TABLE goblin_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';
CREATE TEMP TABLE goblin_changed (n int) ON COMMIT DROP;

WITH changed AS (
 INSERT INTO config."MonsterDefinition" ("Id","GameConfigurationId","Number","Designation","MoveRange","AttackRange","ViewRange",
   "MoveDelay","AttackDelay","RespawnDelay","Attribute","NumberOfMaximumItemDrops","NpcWindow","ObjectKind","IntelligenceTypeName",
   "IntroducedIn","IsActive","DropsNoZen","AttackSkillId")
 SELECT md5('mekkamu/summoned-goblin/'||c.id)::uuid, c.id, 601, 'Goblin', g."MoveRange", g."AttackRange", g."ViewRange",
   g."MoveDelay", g."AttackDelay", g."RespawnDelay", g."Attribute", 0, g."NpcWindow", g."ObjectKind", g."IntelligenceTypeName",
   g."IntroducedIn", true, true, g."AttackSkillId"
 FROM goblin_config c
 JOIN config."MonsterDefinition" g ON g."GameConfigurationId"=c.id AND g."Number"=26
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

-- The Goblin's attributes, with the health replaced.
WITH changed AS (
 INSERT INTO config."MonsterAttribute" AS a ("Id","MonsterDefinitionId","AttributeDefinitionId","Value")
 SELECT md5('mekkamu/summoned-goblin/attribute/'||c.id||'/'||ga."AttributeDefinitionId")::uuid,
   md5('mekkamu/summoned-goblin/'||c.id)::uuid, ga."AttributeDefinitionId",
   CASE WHEN ga."AttributeDefinitionId"='a6c39a5c-295f-415e-a314-5e9f9a748d27' THEN 1000000000 ELSE ga."Value" END
 FROM goblin_config c
 JOIN config."MonsterDefinition" g ON g."GameConfigurationId"=c.id AND g."Number"=26
 JOIN config."MonsterAttribute" ga ON ga."MonsterDefinitionId"=g."Id"
 ON CONFLICT ("Id") DO UPDATE SET "Value"=excluded."Value" WHERE a."Value" IS DISTINCT FROM excluded."Value"
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

SELECT count(*) FROM goblin_changed;
COMMIT;
