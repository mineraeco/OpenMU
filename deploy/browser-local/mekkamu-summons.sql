-- MekkaMU: the elf's own summons (owner, 15 December 2026, for fun).
-- The Goblin which the elf summons has 1 billion health. It is its own monster (601), a copy of the Goblin (26) with
-- that health: the Goblins of the maps and of the events keep theirs. The MekkaMU summon goblin plugin summons 601;
-- the client draws it black.
-- The Orb of Summoning +7 teaches Summon Splinter Wolf (skill 37, 748 energy), which summons a copy of the Splinter
-- Wolf of Kanturu (602, the MekkaMU summon wolf plugin); the client draws it blue. The orb +7 drops where the Crystal
-- of Multi-Shot drops: from the monsters of level 100 to 111 (its drop level 100, 12 levels of gap).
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

-- The summoned Splinter Wolf (602): the Splinter Wolf (351) as it is, without drops.
WITH changed AS (
 INSERT INTO config."MonsterDefinition" ("Id","GameConfigurationId","Number","Designation","MoveRange","AttackRange","ViewRange",
   "MoveDelay","AttackDelay","RespawnDelay","Attribute","NumberOfMaximumItemDrops","NpcWindow","ObjectKind","IntelligenceTypeName",
   "IntroducedIn","IsActive","DropsNoZen","AttackSkillId")
 SELECT md5('mekkamu/summoned-wolf/'||c.id)::uuid, c.id, 602, 'Splinter Wolf', w."MoveRange", w."AttackRange", w."ViewRange",
   w."MoveDelay", w."AttackDelay", w."RespawnDelay", w."Attribute", 0, w."NpcWindow", w."ObjectKind", w."IntelligenceTypeName",
   w."IntroducedIn", true, true, w."AttackSkillId"
 FROM goblin_config c
 JOIN config."MonsterDefinition" w ON w."GameConfigurationId"=c.id AND w."Number"=351
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

WITH changed AS (
 INSERT INTO config."MonsterAttribute" AS a ("Id","MonsterDefinitionId","AttributeDefinitionId","Value")
 SELECT md5('mekkamu/summoned-wolf/attribute/'||c.id||'/'||wa."AttributeDefinitionId")::uuid,
   md5('mekkamu/summoned-wolf/'||c.id)::uuid, wa."AttributeDefinitionId", wa."Value"
 FROM goblin_config c
 JOIN config."MonsterDefinition" w ON w."GameConfigurationId"=c.id AND w."Number"=351
 JOIN config."MonsterAttribute" wa ON wa."MonsterDefinitionId"=w."Id"
 ON CONFLICT ("Id") DO UPDATE SET "Value"=excluded."Value" WHERE a."Value" IS DISTINCT FROM excluded."Value"
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

-- Summon Splinter Wolf (37): like Summon Soldier (36), for the elves, 748 energy and 400 mana.
WITH changed AS (
 INSERT INTO config."Skill" AS k ("Id","GameConfigurationId","Number","Name","Range","DamageType","SkillType","Target","ImplicitTargetRange",
   "TargetRestriction","MovesToTarget","MovesTarget","AttackDamage","NumberOfHitsPerAttack","SkipElementalModifier")
 SELECT md5('mekkamu/summon-wolf/skill/'||c.id)::uuid, c.id, 37, 'Summon Splinter Wolf||pt=Invocar Splinter Wolf||es=Invocar Splinter Wolf',
   s."Range", s."DamageType", s."SkillType", s."Target", s."ImplicitTargetRange", s."TargetRestriction", s."MovesToTarget", s."MovesTarget",
   s."AttackDamage", s."NumberOfHitsPerAttack", s."SkipElementalModifier"
 FROM goblin_config c
 JOIN config."Skill" s ON s."GameConfigurationId"=c.id AND s."Number"=36
 ON CONFLICT ("Id") DO UPDATE SET "Name"=excluded."Name" WHERE k."Name" IS DISTINCT FROM excluded."Name"
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

WITH changed AS (
 INSERT INTO config."SkillCharacterClass" ("SkillId","CharacterClassId")
 SELECT md5('mekkamu/summon-wolf/skill/'||c.id)::uuid, sc."CharacterClassId"
 FROM goblin_config c
 JOIN config."Skill" s ON s."GameConfigurationId"=c.id AND s."Number"=36
 JOIN config."SkillCharacterClass" sc ON sc."SkillId"=s."Id"
 ON CONFLICT DO NOTHING
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

WITH wanted(name, attribute, value, consumes) AS (
 VALUES ('mana', 'b3299ee6-3815-4e48-b620-95db78f8a142'::uuid, 400, true),     -- current mana, consumed
        ('energy', '12956b45-007c-453a-ae1f-36475b8cebbf'::uuid, 748, false)   -- total energy, required
), changed AS (
 INSERT INTO config."AttributeRequirement" AS r ("Id","AttributeId","SkillId","SkillId1","MinimumValue")
 SELECT md5('mekkamu/summon-wolf/requirement/'||w.name||'/'||c.id)::uuid, w.attribute,
   CASE WHEN w.consumes THEN md5('mekkamu/summon-wolf/skill/'||c.id)::uuid END,
   CASE WHEN w.consumes THEN NULL ELSE md5('mekkamu/summon-wolf/skill/'||c.id)::uuid END, w.value
 FROM goblin_config c, wanted w
 ON CONFLICT ("Id") DO UPDATE SET "MinimumValue"=excluded."MinimumValue" WHERE r."MinimumValue" IS DISTINCT FROM excluded."MinimumValue"
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

-- The Orb of Summoning goes up to +7 (Summon Splinter Wolf).
WITH changed AS (
 UPDATE config."ItemDefinition" i SET "MaximumItemLevel"=7
 FROM goblin_config c
 WHERE i."GameConfigurationId"=c.id AND i."Group"=12 AND i."Number"=11 AND i."MaximumItemLevel"<>7
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

-- The orb +7 drops in 0.1% of the kills of the monsters of level 100 to 111, on every map with the common item drops.
WITH changed AS (
 INSERT INTO config."DropItemGroup" AS g ("Id","GameConfigurationId","Description","Chance","MinimumMonsterLevel","MaximumMonsterLevel","ItemLevel","ItemType")
 SELECT md5('mekkamu/summon-wolf/drop/'||c.id)::uuid, c.id, 'Orb of Summoning +7 (Splinter Wolf)', 0.001, 100, 111, 7, 0
 FROM goblin_config c
 ON CONFLICT ("Id") DO UPDATE SET ("Chance","MinimumMonsterLevel","MaximumMonsterLevel","ItemLevel")=
   (excluded."Chance",excluded."MinimumMonsterLevel",excluded."MaximumMonsterLevel",excluded."ItemLevel")
 WHERE (g."Chance",g."MinimumMonsterLevel",g."MaximumMonsterLevel",g."ItemLevel")
   IS DISTINCT FROM (excluded."Chance",excluded."MinimumMonsterLevel",excluded."MaximumMonsterLevel",excluded."ItemLevel")
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

WITH changed AS (
 INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId","ItemDefinitionId")
 SELECT md5('mekkamu/summon-wolf/drop/'||c.id)::uuid, i."Id"
 FROM goblin_config c
 JOIN config."ItemDefinition" i ON i."GameConfigurationId"=c.id AND i."Group"=12 AND i."Number"=11
 ON CONFLICT DO NOTHING
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

WITH changed AS (
 INSERT INTO config."GameMapDefinitionDropItemGroup" ("GameMapDefinitionId","DropItemGroupId")
 SELECT DISTINCT x."GameMapDefinitionId", md5('mekkamu/summon-wolf/drop/'||c.id)::uuid
 FROM goblin_config c
 JOIN config."DropItemGroup" common ON common."GameConfigurationId"=c.id AND common."ItemType"=3
 JOIN config."GameMapDefinitionDropItemGroup" x ON x."DropItemGroupId"=common."Id"
 ON CONFLICT DO NOTHING
 RETURNING 1
) INSERT INTO goblin_changed SELECT * FROM changed;

SELECT count(*) FROM goblin_changed;
COMMIT;
