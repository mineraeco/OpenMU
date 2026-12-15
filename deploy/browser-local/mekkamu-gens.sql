-- MekkaMU: the Gens war in Vulcanus and Medusa in the Swamp of Calmness (owner, 14 December 2026).
-- Apply to both a new and a running installation. Prints the number of changed configuration rows;
-- the game server must restart when it is not 0. A second run changes nothing.
BEGIN;
CREATE TEMP TABLE gens_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';
CREATE TEMP TABLE gens_changed (n int) ON COMMIT DROP;

-- Medusa (561): the boss of the Swamp of Calmness, which the Season 6 server data never had. The client has her model
-- and effects. She returns 8 hours after her death and is far too strong for one character with 110 thousand points.
-- Her reward is the MedusaReward plugin (an Excellent socket item), so she drops no Zen.
WITH changed AS (
 INSERT INTO config."MonsterDefinition" AS m ("Id","GameConfigurationId","Number","Designation","MoveRange","AttackRange","ViewRange",
   "MoveDelay","AttackDelay","RespawnDelay","Attribute","NumberOfMaximumItemDrops","NpcWindow","ObjectKind","IntroducedIn","IsActive","DropsNoZen")
 SELECT md5('mekkamu/medusa/'||c.id)::uuid, c.id, 561, 'Medusa', 4, 4, 10,
   interval '700 milliseconds', interval '1500 milliseconds', interval '8 hours', 2, 1, 0, 0, 0, true, true
 FROM gens_config c
 ON CONFLICT ("Id") DO UPDATE SET "RespawnDelay"=excluded."RespawnDelay","AttackDelay"=excluded."AttackDelay",
   "AttackRange"=excluded."AttackRange","ViewRange"=excluded."ViewRange","DropsNoZen"=excluded."DropsNoZen"
 WHERE (m."RespawnDelay",m."AttackDelay",m."AttackRange",m."ViewRange",m."DropsNoZen")
   IS DISTINCT FROM (excluded."RespawnDelay",excluded."AttackDelay",excluded."AttackRange",excluded."ViewRange",excluded."DropsNoZen")
 RETURNING 1
) INSERT INTO gens_changed SELECT * FROM changed;

-- Her attributes start from the Sapi Queen of the same swamp (resistances and the rest); these replace the strength.
CREATE TEMP TABLE medusa_stats ON COMMIT DROP AS
SELECT md5('mekkamu/medusa/'||c.id)::uuid AS monster, a."AttributeDefinitionId" AS attribute, coalesce(s.value, a."Value") AS value
FROM gens_config c
JOIN config."MonsterDefinition" queen ON queen."GameConfigurationId"=c.id AND queen."Number"=557
JOIN config."MonsterAttribute" a ON a."MonsterDefinitionId"=queen."Id"
LEFT JOIN (VALUES
  ('560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid, 170::real),          -- level
  ('a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid, 2000000000::real),   -- health: about the highest the game counts
  ('eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid, 25000::real),        -- defense
  ('3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid, 90000::real),        -- minimum damage
  ('8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid, 120000::real),       -- maximum damage
  ('1129442a-e1c7-4240-8866-b781c2838c25'::uuid, 40000::real),        -- attack rate
  ('c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid, 9000::real)          -- defense rate
) AS s(attribute, value) ON s.attribute=a."AttributeDefinitionId";

WITH changed AS (
 INSERT INTO config."MonsterAttribute" AS a ("Id","MonsterDefinitionId","AttributeDefinitionId","Value")
 SELECT md5('mekkamu/medusa/attribute/'||monster||'/'||attribute)::uuid, monster, attribute, value FROM medusa_stats
 ON CONFLICT ("Id") DO UPDATE SET "Value"=excluded."Value" WHERE a."Value" IS DISTINCT FROM excluded."Value"
 RETURNING 1
) INSERT INTO gens_changed SELECT * FROM changed;

-- One Medusa in the north-east of the swamp (214,46), in the open ground next to the Shadow Pawns, away from the arrival.
WITH changed AS (
 INSERT INTO config."MonsterSpawnArea" AS s ("Id","MonsterDefinitionId","GameMapId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
 SELECT md5('mekkamu/medusa/spawn/'||c.id)::uuid, md5('mekkamu/medusa/'||c.id)::uuid, map."Id", 214, 46, 214, 46, 0, 1, 0, 0
 FROM gens_config c JOIN config."GameMapDefinition" map ON map."GameConfigurationId"=c.id AND map."Number"=56 AND map."Discriminator"=0
 ON CONFLICT ("Id") DO UPDATE SET "X1"=excluded."X1","Y1"=excluded."Y1","X2"=excluded."X2","Y2"=excluded."Y2"
 WHERE (s."X1",s."Y1",s."X2",s."Y2") IS DISTINCT FROM (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2")
 RETURNING 1
) INSERT INTO gens_changed SELECT * FROM changed;

-- Vulcanus (63): the same monsters, 60 levels higher (owner), so they give endgame experience. The levels are
-- written out, so a second run doesn't raise them again. The strongest monster elsewhere is level 148.
WITH wanted(number, level) AS (
 VALUES (480,150),(481,180),(482,153),(483,181),(484,160),(485,182),(486,167),(487,169),(488,183),(489,171),(490,173),(491,184)
), changed AS (
 UPDATE config."MonsterAttribute" a SET "Value"=w.level
 FROM wanted w, gens_config c, config."MonsterDefinition" m
 WHERE m."GameConfigurationId"=c.id AND m."Number"=w.number AND a."MonsterDefinitionId"=m."Id"
   AND a."AttributeDefinitionId"='560931ad-0901-4342-b7f4-fd2e2fcc0563' AND a."Value" IS DISTINCT FROM w.level::real
 RETURNING 1
) INSERT INTO gens_changed SELECT * FROM changed;

-- The monthly Gens cases (Shining 141 for ranks 1-2, Elegant 142 for 3-4, Steel 143 for 5-6, Old 144 for 7-8):
-- each opening gives one of a jewel bundle of 30, 20 or 10, one loose jewel, or the case's Zen, with less Zen
-- and more bundles in the better cases. Bundles and jewels are the Lahap ones (Bless, Soul, Life, Creation,
-- Guardian, Harmony, Chaos), picked at random.
CREATE TEMP TABLE gens_case_prizes ON COMMIT DROP AS
SELECT md5('mekkamu/gens-case/'||p.number||'/'||p.key||'/'||c.id)::uuid AS bag, box."Id" AS box, p.number, p.key, p.label, p.lvl, p.chance, p.money
FROM gens_config c
JOIN (VALUES
  (141,'bundle30','Gens case - jewel bundle (30)',2,0.10,0),(141,'bundle20','Gens case - jewel bundle (20)',1,0.25,0),
  (141,'bundle10','Gens case - jewel bundle (10)',0,0.35,0),(141,'jewel','Gens case - jewel',0,0.20,0),(141,'zen','Gens case - Zen',0,0.10,90000),
  (142,'bundle30','Gens case - jewel bundle (30)',2,0.05,0),(142,'bundle20','Gens case - jewel bundle (20)',1,0.15,0),
  (142,'bundle10','Gens case - jewel bundle (10)',0,0.35,0),(142,'jewel','Gens case - jewel',0,0.30,0),(142,'zen','Gens case - Zen',0,0.15,90000),
  (143,'bundle30','Gens case - jewel bundle (30)',2,0.02,0),(143,'bundle20','Gens case - jewel bundle (20)',1,0.08,0),
  (143,'bundle10','Gens case - jewel bundle (10)',0,0.30,0),(143,'jewel','Gens case - jewel',0,0.40,0),(143,'zen','Gens case - Zen',0,0.20,60000),
  (144,'bundle20','Gens case - jewel bundle (20)',1,0.05,0),
  (144,'bundle10','Gens case - jewel bundle (10)',0,0.25,0),(144,'jewel','Gens case - jewel',0,0.45,0),(144,'zen','Gens case - Zen',0,0.25,60000)
) AS p(number, key, label, lvl, chance, money) ON true
JOIN config."ItemDefinition" box ON box."GameConfigurationId"=c.id AND box."Group"=14 AND box."Number"=p.number;

CREATE TEMP TABLE gens_case_items ON COMMIT DROP AS
SELECT p.bag, j.item
FROM gens_case_prizes p, gens_config c
CROSS JOIN LATERAL (
 SELECT CASE WHEN p.key LIKE 'bundle%' THEN m."MixedJewelId" ELSE m."SingleJewelId" END AS item
 FROM config."JewelMix" m WHERE m."GameConfigurationId"=c.id AND m."Number" IN (0,1,2,3,4,6,7)) j
WHERE p.key <> 'zen';

WITH removed AS (
 DELETE FROM config."ItemDropItemGroup" g WHERE g."ItemDefinitionId" IN (SELECT box FROM gens_case_prizes)
   AND g."Id" NOT IN (SELECT bag FROM gens_case_prizes) RETURNING 1
) INSERT INTO gens_changed SELECT * FROM removed;

WITH changed AS (
 INSERT INTO config."ItemDropItemGroup" AS g ("Id","ItemDefinitionId","Description","Chance","ItemType","SourceItemLevel","MoneyAmount",
   "MinimumLevel","MaximumLevel","RequiredCharacterLevel","DropEffect")
 SELECT bag, box, label, chance, CASE key WHEN 'zen' THEN 5 ELSE 3 END, 0, money, lvl, lvl, 0, 0 FROM gens_case_prizes
 ON CONFLICT ("Id") DO UPDATE SET "Chance"=excluded."Chance","MoneyAmount"=excluded."MoneyAmount","MinimumLevel"=excluded."MinimumLevel",
   "MaximumLevel"=excluded."MaximumLevel","Description"=excluded."Description","ItemType"=excluded."ItemType"
 WHERE (g."Chance",g."MoneyAmount",g."MinimumLevel",g."MaximumLevel",g."Description",g."ItemType")
   IS DISTINCT FROM (excluded."Chance",excluded."MoneyAmount",excluded."MinimumLevel",excluded."MaximumLevel",excluded."Description",excluded."ItemType")
 RETURNING 1
) INSERT INTO gens_changed SELECT * FROM changed;

WITH removed AS (
 DELETE FROM config."ItemDropItemGroupItemDefinition" l WHERE l."ItemDropItemGroupId" IN (SELECT bag FROM gens_case_prizes)
   AND NOT EXISTS (SELECT FROM gens_case_items i WHERE (i.bag, i.item) = (l."ItemDropItemGroupId", l."ItemDefinitionId")) RETURNING 1
) INSERT INTO gens_changed SELECT * FROM removed;

WITH added AS (
 INSERT INTO config."ItemDropItemGroupItemDefinition" ("ItemDropItemGroupId","ItemDefinitionId")
 SELECT bag, item FROM gens_case_items ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO gens_changed SELECT * FROM added;

-- The saved configurations of the boss board and of the achievements go back to their defaults when they don't
-- know Medusa yet: the game saves the new defaults (Medusa's points and her achievement) when it starts.
WITH changed AS (
 UPDATE config."PlugInConfiguration" p SET "CustomConfiguration"=NULL FROM gens_config c
 WHERE p."GameConfigurationId"=c.id AND p."CustomConfiguration" IS NOT NULL
   AND ((p."TypeId"='9bf63036-fe8e-4641-9ab4-8c4edf9f2d37' AND p."CustomConfiguration" !~ '"Monster": 561\M')
     OR (p."TypeId"='c4a7e2d9-1b3f-4e86-a5c0-7d2e9f4b1a63' AND p."CustomConfiguration" !~ '"Id": "medusa"'))
 RETURNING 1
) INSERT INTO gens_changed SELECT * FROM changed;

-- The weekly war of the two gens. Each contribution point a member wins in Vulcanus (player and monster kills) counts
-- for its gens in the week from Monday 00:00 (São Paulo). Lost points don't count. The gens with more points wins the
-- week; its members get the winner's bonus during the next week.
CREATE TABLE IF NOT EXISTS mu_plugins.gens_war_point (
 week date NOT NULL,
 character_id uuid NOT NULL REFERENCES data."Character"("Id") ON DELETE CASCADE,
 gens smallint NOT NULL CHECK (gens IN (1,2)),
 points integer NOT NULL CHECK (points >= 0),
 PRIMARY KEY (week, character_id, gens));

CREATE OR REPLACE FUNCTION mu_plugins.gens_war_week(at_time timestamptz)
RETURNS date LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $$
SELECT date_trunc('week', at_time AT TIME ZONE 'America/Sao_Paulo')::date;
$$;

CREATE OR REPLACE FUNCTION mu_plugins.gens_war_add(actor uuid, member_gens smallint, amount integer)
RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS $$
INSERT INTO mu_plugins.gens_war_point (week, character_id, gens, points)
SELECT mu_plugins.gens_war_week(now()), actor, member_gens, amount WHERE amount > 0 AND member_gens IN (1,2)
ON CONFLICT (week, character_id, gens) DO UPDATE SET points = mu_plugins.gens_war_point.points + excluded.points;
$$;

-- The winner of the last finished week: 1 Duprian, 2 Vanert, 0 for none (a tie or no points).
CREATE OR REPLACE FUNCTION mu_plugins.gens_war_winner()
RETURNS smallint LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
SELECT CASE WHEN coalesce(d,0) > coalesce(v,0) THEN 1 WHEN coalesce(v,0) > coalesce(d,0) THEN 2 ELSE 0 END::smallint
FROM (SELECT sum(points) FILTER (WHERE gens=1) AS d, sum(points) FILTER (WHERE gens=2) AS v
      FROM mu_plugins.gens_war_point WHERE week = mu_plugins.gens_war_week(now()) - 7) w;
$$;

-- What the Gens window shows: the points of this and the last week, the winner, the actor's membership and the
-- top members of each gens by contribution (the ranking of the gens), with their points of this week.
CREATE OR REPLACE FUNCTION mu_plugins.gens_war_board(actor uuid, top integer)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
WITH this_week AS (SELECT mu_plugins.gens_war_week(now()) AS week),
weekly AS (
 SELECT p.week, p.gens, p.character_id, p.points FROM mu_plugins.gens_war_point p, this_week t WHERE p.week IN (t.week, t.week - 7)),
members AS (
 SELECT g."CharacterId" AS id, c."Name" AS name, g."Gens" AS gens, g."Contribution" AS contribution, g."Rank" AS rank,
   g."RankingPosition" AS position,
   row_number() OVER (PARTITION BY g."Gens" ORDER BY g."Contribution" DESC, g."JoinedAt", g."Id") AS place
 FROM data."GensMember" g JOIN data."Character" c ON c."Id"=g."CharacterId" WHERE g."Gens" IN (1,2))
SELECT jsonb_build_object(
 'weekEnds', (SELECT ((week + 7)::timestamp AT TIME ZONE 'America/Sao_Paulo') FROM this_week),
 'week', jsonb_build_object(
   'duprian', (SELECT coalesce(sum(points),0) FROM weekly w, this_week t WHERE w.week=t.week AND w.gens=1),
   'vanert', (SELECT coalesce(sum(points),0) FROM weekly w, this_week t WHERE w.week=t.week AND w.gens=2)),
 'lastWeek', jsonb_build_object(
   'duprian', (SELECT coalesce(sum(points),0) FROM weekly w, this_week t WHERE w.week=t.week-7 AND w.gens=1),
   'vanert', (SELECT coalesce(sum(points),0) FROM weekly w, this_week t WHERE w.week=t.week-7 AND w.gens=2)),
 'winner', mu_plugins.gens_war_winner(),
 'members', jsonb_build_object(
   'duprian', (SELECT count(*) FROM members WHERE gens=1), 'vanert', (SELECT count(*) FROM members WHERE gens=2)),
 'me', (SELECT jsonb_build_object('gens', m.gens, 'contribution', m.contribution, 'rank', m.rank, 'place', m.place,
          'week', (SELECT coalesce(sum(points),0) FROM weekly w, this_week t WHERE w.week=t.week AND w.character_id=m.id AND w.gens=m.gens))
        FROM members m WHERE m.id=actor),
 'ranking', jsonb_build_object(
   'duprian', coalesce((SELECT jsonb_agg(jsonb_build_object('name', m.name, 'contribution', m.contribution, 'rank', m.rank, 'place', m.place,
       'week', (SELECT coalesce(sum(points),0) FROM weekly w, this_week t WHERE w.week=t.week AND w.character_id=m.id AND w.gens=1)) ORDER BY m.place)
     FROM members m WHERE m.gens=1 AND m.place <= top), '[]'::jsonb),
   'vanert', coalesce((SELECT jsonb_agg(jsonb_build_object('name', m.name, 'contribution', m.contribution, 'rank', m.rank, 'place', m.place,
       'week', (SELECT coalesce(sum(points),0) FROM weekly w, this_week t WHERE w.week=t.week AND w.character_id=m.id AND w.gens=2)) ORDER BY m.place)
     FROM members m WHERE m.gens=2 AND m.place <= top), '[]'::jsonb)));
$$;

REVOKE ALL ON FUNCTION mu_plugins.gens_war_add(uuid,smallint,integer), mu_plugins.gens_war_winner(),
 mu_plugins.gens_war_board(uuid,integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.gens_war_add(uuid,smallint,integer), mu_plugins.gens_war_winner(),
 mu_plugins.gens_war_board(uuid,integer) TO guild;

-- The goals of the Spots monsters were lowered (owner, 14 December 2026, night): a saved achievement configuration
-- with the old goals of the advanced tier (15000) goes back to its defaults, which the game saves when it starts.
WITH changed AS (
 UPDATE config."PlugInConfiguration" SET "CustomConfiguration"=NULL
 WHERE "TypeId"='c4a7e2d9-1b3f-4e86-a5c0-7d2e9f4b1a63'
   AND "CustomConfiguration" ~ '"Goals": \[\s*15000\s*,\s*50000'
 RETURNING 1
) INSERT INTO gens_changed SELECT * FROM changed;

-- The guild master chooses the gens of the whole guild, and only guilds of the same gens form an alliance.
WITH changed AS (
  UPDATE config."PlugInConfiguration"
     SET "CustomConfiguration" = regexp_replace(
           regexp_replace(regexp_replace("CustomConfiguration", '"GuildMasterChoosesGens":\s*false', '"GuildMasterChoosesGens": true'),
             '"AllianceRequiresSameGens":\s*false', '"AllianceRequiresSameGens": true'),
           '"AllianceRequiresSameGens": true(\s*)}\s*$', '"AllianceRequiresSameGens": true,\1"GuildMasterChoosesGens": true\1}')
   WHERE "TypeId" = '3c2b9d57-6e1a-4f84-9b0d-7a5e2c8f1d46'
     AND "CustomConfiguration" NOT LIKE '%"GuildMasterChoosesGens": true%'
  RETURNING 1
) INSERT INTO gens_changed SELECT * FROM changed;

SELECT count(*) FROM gens_changed;
COMMIT;
