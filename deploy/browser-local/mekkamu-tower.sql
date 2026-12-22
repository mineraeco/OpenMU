-- The infinite tower of MekkaMU: its map (82), the NPC at the entrance, the cleared floors and the ranking.
-- The rules (levels, times, rewards) are the configuration of the tower plugin. Apply to both a new and a
-- running installation. Prints the number of changed configuration rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE mekka_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';
CREATE TEMP TABLE changed_tower (n int) ON COMMIT DROP;

-- The ground from 94 on (Dungeon pieces, mekkamu-memo torre-infinita/planta-torre.py, its server-rows.sql): s is the safe
-- entrance, a dot is free, # is blocked. Everything else is blocked. Since 14 December 2026 the map has six rooms: the hall
-- behind the corridor and five more (swamp, maze, traps, cross, swamp with traps), one picked at random for each later floor.
CREATE TEMP TABLE tower_plan (y int, tiles text) ON COMMIT DROP;
INSERT INTO tower_plan VALUES
 (84,'######............................#############################..........#############################............................######'),
 (85,'######............................#############################..........#############################............................######'),
 (86,'######............................#############################..........#############################............................######'),
 (87,'######............................#############################..........#############################............................######'),
 (88,'######............................#############################..........#############################............................######'),
 (89,'######............................#############################..........#############################............................######'),
 (90,'######............................#############################..........#############################.....##.....................######'),
 (91,'######............................#############################..........#############################.....##.....................######'),
 (92,'######............................#############################..........#############################............................######'),
 (93,'######............................####################............................####################............................######'),
 (94,'######............................####################............................####################............................######'),
 (95,'######............................####################............................####################............................######'),
 (96,'######............................####################............................####################........##..................######'),
 (97,'######............................####################............................####################........##..................######'),
 (98,'######............................####################............................####################............................######'),
 (99,'######............................####################............................####################............................######'),
 (100,'######............................####################............................####################.....................##.....######'),
 (101,'######............................####################............................####################.....................##.....######'),
 (102,'######............................####################............................####################.......................##...######'),
 (103,'######............................#############################..........#############################.......................##...######'),
 (104,'######............................#############################..........#############################............................######'),
 (105,'######............................#############################..........#############################............................######'),
 (106,'######............................#############################..........#############################............................######'),
 (107,'######............................#############################..........#############################............................######'),
 (108,'######............................#############################..........#############################............................######'),
 (109,'######............................#############################..........#############################............................######'),
 (110,'######............................#############################..........#############################............................######'),
 (111,'######............................#############################..........#############################............................######'),
 (112,'##################...#############################################...#############################################...###################'),
 (113,'##################...#############################################...#############################################...###################'),
 (114,'##################...#############################################...#############################################...###################'),
 (122,'#########################################################sssssssssssssssssssss##########################################################'),
 (123,'#########################################################sssssssssssssssssssss##########################################################'),
 (124,'#########################################################sssssssssssssssssssss##########################################################'),
 (125,'#########################################################sssssssssssssssssssss##########################################################'),
 (126,'#########################################################sssssssssssssssssssss##########################################################'),
 (127,'#########################################################sssssssssssssssssssss##########################################################'),
 (128,'#########################################################sssssssssssssssssssss##########################################################'),
 (129,'#########################################################sssssssssssssssssssss##########################################################'),
 (130,'#########################################################sssssssssssssssssssss##########################################################'),
 (131,'#########################################################sssssssssssssssssssss##########################################################'),
 (132,'#########################################################sssssssssssssssssssss##########################################################'),
 (133,'#########################################################sssssssssssssssssssss##########################################################'),
 (134,'#########################################################sssssssssssssssssssss##########################################################'),
 (135,'###############################################################.........################################################################'),
 (136,'###############################################################.........################################################################'),
 (137,'###############################################################.........################################################################'),
 (138,'###############################################################.........################################################################'),
 (139,'###############################################################.........################################################################'),
 (140,'###############################################################.........################################################################'),
 (141,'###############################################################.........################################################################'),
 (142,'###############################################################.........################################################################'),
 (143,'###############################################################.........################################################################'),
 (144,'###############################################################.........################################################################'),
 (145,'###############################################################.........################################################################'),
 (146,'###############################################################.........################################################################'),
 (147,'###############################################################.........################################################################'),
 (148,'###############################################################.........################################################################'),
 (149,'###############################################################.........################################################################'),
 (150,'###############################################################.........################################################################'),
 (151,'###############################################################.........################################################################'),
 (152,'######............................####################............................####################...............#............######'),
 (153,'######............................####################............................####################...............#............######'),
 (154,'######............................####################............................####################...............#............######'),
 (155,'######............................####################............................####################...#############.......#....######'),
 (156,'######............................####################............................####################.......#...............#....######'),
 (157,'######............................####################............................####################.......#...............#....######'),
 (158,'######............................####################............................####################.......#...............#....######'),
 (159,'######.................##.........####################............................########################...#########...#...###########'),
 (160,'######................###.........####################............................####################...#...............#........######'),
 (161,'######................##..........####################............................####################...#...............#........######'),
 (162,'######............................####################............................####################...#...............#........######'),
 (163,'######...................##.......####################............................####################...#####.......#####...#....######'),
 (164,'######...................##.......####################............................####################.......#...............#....######'),
 (165,'######............................####################............................####################.......#...............#....######'),
 (166,'######.........##.................####################............................####################.......#...............#....######'),
 (167,'######.........##..........##.....####################............................####################...#...#...#.......#...#....######'),
 (168,'######.................##..##.....####################............................####################...#.......#.......#........######'),
 (169,'######.................##.........####################............................####################...#.......#.......#........######'),
 (170,'######............................####################............................####################...#.......#.......#........######'),
 (171,'######............................####################............................####################...#####...#...#########....######'),
 (172,'######............................####################............................####################.......#.......#.......#....######'),
 (173,'######................##..........####################............................####################.......#.......#.......#....######'),
 (174,'######................##..........####################............................####################.......#.......#.......#....######'),
 (175,'######............................####################............................####################...#...#...#####...#...#....######'),
 (176,'######............................####################............................####################...#...............#........######'),
 (177,'######............................####################............................####################...#...............#........######'),
 (178,'######............................####################............................####################...#...............#........######'),
 (179,'######............................####################............................####################...#...............#........######'),
 (180,'##################...#############################################...#############################################...###################'),
 (181,'##################...#############################################...#############################################...###################'),
 (182,'##################...#############################################...#############################################...###################');

WITH terrain AS (
 SELECT '\x000000'::bytea || string_agg(
   CASE coalesce(substr(p.tiles, x-93, 1), '') WHEN '.' THEN '\x00'::bytea WHEN 's' THEN '\x01'::bytea ELSE '\x04'::bytea END,
   ''::bytea ORDER BY y.y, x) AS data
 FROM generate_series(0,255) y(y) CROSS JOIN generate_series(0,255) x LEFT JOIN tower_plan p ON p.y=y.y AND x BETWEEN 94 AND 229
), changed AS (
 INSERT INTO config."GameMapDefinition" AS map ("Id","GameConfigurationId","SafezoneMapId","Number","Name","TerrainData","ExpMultiplier","Discriminator","IntroducedIn","IsActive")
 SELECT md5('mekkamu/tower/map/'||c.id)::uuid, c.id, town."Id", 82, 'Infinite Tower||pt=Torre Infinita||es=Torre Infinita', t.data, 1, 0, 0, true
 FROM mekka_config c CROSS JOIN terrain t
 JOIN config."GameMapDefinition" town ON town."GameConfigurationId"=c.id AND town."Number"=0 AND town."Discriminator"=0
 ON CONFLICT ("Id") DO UPDATE SET "TerrainData"=excluded."TerrainData","Name"=excluded."Name","SafezoneMapId"=excluded."SafezoneMapId"
 WHERE (map."TerrainData",map."Name",map."SafezoneMapId") IS DISTINCT FROM (excluded."TerrainData",excluded."Name",excluded."SafezoneMapId")
 RETURNING 1
) INSERT INTO changed_tower SELECT * FROM changed;

WITH changed AS (
 INSERT INTO config."ExitGate" ("Id","MapId","X1","Y1","X2","Y2","Direction","IsSpawnGate")
 SELECT md5('mekkamu/tower/entrance/'||c.id)::uuid, md5('mekkamu/tower/map/'||c.id)::uuid, 160, 125, 162, 127, 5, false FROM mekka_config c
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO changed_tower SELECT * FROM changed;

-- The event entry lets the plugin find the entrance, and makes the login move a character out of the tower map.
-- It stays inactive: the usual event entrances must not offer it.
WITH changed AS (
 INSERT INTO config."MiniGameDefinition" ("Id","EntranceId","GameConfigurationId","Type","Name","Description","GameLevel","MapCreationPolicy",
   "EnterDuration","GameDuration","ExitDuration","MaximumPlayerCount","SaveRankingStatistics","RequiresMasterClass","MinimumCharacterLevel","MaximumCharacterLevel",
   "MinimumSpecialCharacterLevel","MaximumSpecialCharacterLevel","TicketItemLevel","AllowParty","ArePlayerKillersAllowedToEnter","EntranceFee","IntroducedIn","IsActive","MinimumPlayerCount")
 SELECT md5('mekkamu/tower/game/'||c.id)::uuid, md5('mekkamu/tower/entrance/'||c.id)::uuid, c.id, 0, 'Infinite Tower||pt=Torre Infinita||es=Torre Infinita', '', 1, 0,
   interval '0', interval '5 minutes', interval '0', 1, false, false, 1, 400, 1, 400, 0, false, true, 0, 0, false, 1
 FROM mekka_config c
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO changed_tower SELECT * FROM changed;

-- The party tower takes a whole party (since 14 December 2026); the plugin keeps the solo tower to one character.
WITH changed AS (
 UPDATE config."MiniGameDefinition" SET "MaximumPlayerCount"=5, "AllowParty"=true
 WHERE "Id" IN (SELECT md5('mekkamu/tower/game/'||id)::uuid FROM mekka_config) AND ("MaximumPlayerCount","AllowParty") IS DISTINCT FROM (5,true)
 RETURNING 1
) INSERT INTO changed_tower SELECT * FROM changed;

-- The Tower Keeper in Lorencia, next to the arrival area.
WITH changed AS (
 INSERT INTO config."MonsterDefinition" ("Id","GameConfigurationId","Number","Designation","MoveRange","AttackRange","ViewRange","MoveDelay","AttackDelay","RespawnDelay",
   "Attribute","NumberOfMaximumItemDrops","NpcWindow","ObjectKind","IntroducedIn","IsActive","DropsNoZen")
 SELECT md5('mekkamu/tower/keeper/'||c.id)::uuid, c.id, 600, 'Tower Keeper||pt=Guardião da Torre||es=Guardián de la Torre', 0, 0, 0, interval '0', interval '0', interval '0', 0, 0, 0,
   (SELECT "ObjectKind" FROM config."MonsterDefinition" WHERE "GameConfigurationId"=c.id AND "Number"=371), 0, true, false
 FROM mekka_config c
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO changed_tower SELECT * FROM changed;
WITH changed AS (
 INSERT INTO config."MonsterSpawnArea" AS spawn ("Id","GameMapId","MonsterDefinitionId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
 SELECT md5('mekkamu/tower/keeper-spawn/'||c.id)::uuid, town."Id", md5('mekkamu/tower/keeper/'||c.id)::uuid, 140, 140, 140, 140, 2, 1, 0, 0
 FROM mekka_config c
 JOIN config."GameMapDefinition" town ON town."GameConfigurationId"=c.id AND town."Number"=0 AND town."Discriminator"=0
 ON CONFLICT ("Id") DO UPDATE SET ("X1","Y1","X2","Y2","Direction")=(excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 WHERE (spawn."X1",spawn."Y1",spawn."X2",spawn."Y2",spawn."Direction") IS DISTINCT FROM (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 RETURNING 1
) INSERT INTO changed_tower SELECT * FROM changed;

-- Potion Girl Amy in the entrance of the tower, against its north wall.
WITH changed AS (
 INSERT INTO config."MonsterSpawnArea" AS spawn ("Id","GameMapId","MonsterDefinitionId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
 SELECT md5('mekkamu/tower/potion-spawn/'||c.id)::uuid, md5('mekkamu/tower/map/'||c.id)::uuid, amy."Id", 154, 133, 154, 133, 2, 1, 0, 0
 FROM mekka_config c
 JOIN config."MonsterDefinition" amy ON amy."GameConfigurationId"=c.id AND amy."Number"=253
 ON CONFLICT ("Id") DO UPDATE SET ("X1","Y1","X2","Y2","Direction")=(excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 WHERE (spawn."X1",spawn."Y1",spawn."X2",spawn."Y2",spawn."Direction") IS DISTINCT FROM (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 RETURNING 1
) INSERT INTO changed_tower SELECT * FROM changed;

-- One row for each floor a character cleared, with what it got, apart for the solo and the party tower (party, since
-- 14 December 2026). The next floor of a tower is its highest one plus 1.
CREATE TABLE IF NOT EXISTS mu_plugins.tower_clear (
 character_id uuid NOT NULL REFERENCES data."Character"("Id") ON DELETE CASCADE, floor integer NOT NULL CHECK (floor>0),
 cleared_at timestamptz NOT NULL DEFAULT now(), wcoin integer NOT NULL, items jsonb NOT NULL, PRIMARY KEY (character_id, floor));
ALTER TABLE mu_plugins.tower_clear ADD COLUMN IF NOT EXISTS party boolean NOT NULL DEFAULT false;
DO $$ BEGIN
    IF NOT EXISTS (SELECT FROM pg_constraint WHERE conname='tower_clear_pkey' AND pg_get_constraintdef(oid) LIKE '%party%') THEN
        ALTER TABLE mu_plugins.tower_clear DROP CONSTRAINT IF EXISTS tower_clear_pkey;
        ALTER TABLE mu_plugins.tower_clear ADD CONSTRAINT tower_clear_pkey PRIMARY KEY (character_id, party, floor);
    END IF;
END $$;

CREATE OR REPLACE FUNCTION mu_plugins.tower_best(actor uuid, in_party boolean)
RETURNS integer LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
SELECT coalesce(max(floor),0) FROM mu_plugins.tower_clear WHERE character_id=actor AND party=in_party;
$$;

-- The WCoin of a floor is paid once for each account and tower. The grant is the record, so it also counts after the character was deleted.
CREATE OR REPLACE FUNCTION mu_plugins.tower_paid(actor uuid, tower_floor integer, in_party boolean)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
SELECT EXISTS (SELECT FROM data."CashShopCoinGrant" g JOIN data."Character" c ON c."AccountId"=g."AccountId"
 WHERE c."Id"=actor AND g."Reference"=CASE WHEN in_party THEN 'tower-party/' ELSE 'tower/' END||g."AccountId"||'/'||tower_floor);
$$;

-- Saves a clear with its reward in one transaction. Returns the paid WCoin and the waiting items, or no row when it is not the next floor.
CREATE OR REPLACE FUNCTION mu_plugins.tower_clear_floor(actor uuid, cleared integer, coins integer, rewards jsonb, in_party boolean)
RETURNS TABLE (paid integer, queued uuid[]) LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE award record; waiting uuid; item uuid; owner_id uuid; config_id uuid; definition uuid; pieces integer; first boolean;
BEGIN
 SELECT c."AccountId",k."GameConfigurationId" INTO STRICT owner_id,config_id
 FROM data."Character" c JOIN config."CharacterClass" k ON k."Id"=c."CharacterClassId" WHERE c."Id"=actor;
 PERFORM pg_advisory_xact_lock(hashtextextended(owner_id::text,82));
 IF cleared IS DISTINCT FROM mu_plugins.tower_best(actor,in_party)+1 THEN RETURN; END IF;
 queued:='{}';
 -- The prize of a floor, WCoin and items, is given once for each account and tower (owner, 22 December 2026);
 -- another character of the account still climbs, without the prize.
 first:=NOT mu_plugins.tower_paid(actor,cleared,in_party) AND NOT EXISTS (SELECT FROM mu_plugins.tower_clear t
   JOIN data."Character" c ON c."Id"=t.character_id WHERE c."AccountId"=owner_id AND t.party=in_party AND t.floor=cleared);
 paid:=CASE WHEN first THEN coins ELSE 0 END;
 INSERT INTO mu_plugins.tower_clear (character_id,party,floor,wcoin,items) VALUES (actor,in_party,cleared,paid,CASE WHEN first THEN rewards ELSE '[]'::jsonb END);
 IF NOT first THEN RETURN NEXT; RETURN; END IF;
 IF paid>0 THEN
   INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
   VALUES (gen_random_uuid(),owner_id,0,paid,now(),CASE WHEN in_party THEN 'Infinite tower (party), floor ' ELSE 'Infinite tower, floor ' END||cleared,
     CASE WHEN in_party THEN 'tower-party/' ELSE 'tower/' END||owner_id||'/'||cleared);
 END IF;
 FOR award IN SELECT * FROM jsonb_to_recordset(rewards) r("group" smallint, "number" smallint, "level" smallint) LOOP
   SELECT "Id","Durability" INTO STRICT definition,pieces FROM config."ItemDefinition"
   WHERE "GameConfigurationId"=config_id AND "IsActive" AND ("Group","Number")=(award."group",award."number");
   item:=gen_random_uuid(); waiting:=gen_random_uuid();
   INSERT INTO data."Item" ("Id","DefinitionId","ItemSlot","Durability","Level","HasSkill","SocketCount")
   VALUES (item,definition,0,greatest(1,pieces),award."level",false,0);
   INSERT INTO data."WaitingItem" ("Id","ItemId","CharacterId","Reason","AddedAt") VALUES (waiting,item,actor,0,now());
   INSERT INTO mu_plugins.reward_delivery VALUES (waiting);
   queued:=queued||waiting;
 END LOOP;
 RETURN NEXT;
END $$;

-- The highest floor first; between equal floors the character which got there first. Same characters as the other boards.
CREATE OR REPLACE FUNCTION mu_plugins.tower_leaderboard(actor uuid, in_party boolean)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
WITH best AS (
    SELECT DISTINCT ON (character_id) character_id AS id, floor, cleared_at FROM mu_plugins.tower_clear WHERE party=in_party ORDER BY character_id, floor DESC
), ranked AS (
    SELECT b.*, c."Name" AS name, k."Number" AS class_num, row_number() OVER (ORDER BY b.floor DESC, b.cleared_at, c."Name") AS position
    FROM best b
    JOIN data."Character" c ON c."Id"=b.id
    JOIN data."Account" a ON a."Id"=c."AccountId"
    JOIN config."CharacterClass" k ON k."Id"=c."CharacterClassId"
    WHERE NOT a."IsBot" AND NOT a."IsTemplate" AND a."State" NOT IN (1,2,3) AND c."CharacterStatus"=0
)
SELECT jsonb_build_object(
    'ranking', coalesce((SELECT jsonb_agg(jsonb_build_object('name',name,'classNumber',class_num,'score',floor,'kills',0,'position',position) ORDER BY position)
        FROM ranked WHERE position<=25), '[]'::jsonb),
    'own', (SELECT jsonb_build_object('overall',position,'score',floor,'kills',0) FROM ranked WHERE id=actor)
);
$$;

-- The solo tower under the names of before 14 December 2026, for a game server which still runs the older plugin.
CREATE OR REPLACE FUNCTION mu_plugins.tower_best(actor uuid)
RETURNS integer LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$ SELECT mu_plugins.tower_best(actor,false); $$;
CREATE OR REPLACE FUNCTION mu_plugins.tower_paid(actor uuid, tower_floor integer)
RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$ SELECT mu_plugins.tower_paid(actor,tower_floor,false); $$;
CREATE OR REPLACE FUNCTION mu_plugins.tower_clear_floor(actor uuid, cleared integer, coins integer, rewards jsonb)
RETURNS TABLE (paid integer, queued uuid[]) LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS $$ SELECT * FROM mu_plugins.tower_clear_floor(actor,cleared,coins,rewards,false); $$;
CREATE OR REPLACE FUNCTION mu_plugins.tower_leaderboard(actor uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$ SELECT mu_plugins.tower_leaderboard(actor,false); $$;
REVOKE ALL ON FUNCTION mu_plugins.tower_best(uuid), mu_plugins.tower_paid(uuid,integer), mu_plugins.tower_clear_floor(uuid,integer,integer,jsonb), mu_plugins.tower_leaderboard(uuid),
  mu_plugins.tower_best(uuid,boolean), mu_plugins.tower_paid(uuid,integer,boolean), mu_plugins.tower_clear_floor(uuid,integer,integer,jsonb,boolean), mu_plugins.tower_leaderboard(uuid,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.tower_best(uuid), mu_plugins.tower_paid(uuid,integer), mu_plugins.tower_clear_floor(uuid,integer,integer,jsonb), mu_plugins.tower_leaderboard(uuid),
  mu_plugins.tower_best(uuid,boolean), mu_plugins.tower_paid(uuid,integer,boolean), mu_plugins.tower_clear_floor(uuid,integer,integer,jsonb,boolean), mu_plugins.tower_leaderboard(uuid,boolean) TO guild;

-- The rules on the stored plugin settings: 20 monsters, bosses at level 3 x floor. Prizes since 14 December 2026
-- (owner): common floors 30% 25 WCoin, else Bless or Soul; up to floor 30 one jewel (70%); 31-60 one (65%) or a
-- bundle of 10 (5%); 61-90 one (50%), 10 (15%) or 20 (5%); 91 on one (40%), 10 (15%), 20 (10%) or 30 (5%).
-- Bosses give floor x 10 WCoin up to 30, x 15 up to 60, x 20 up to 90 and x 25 above.
WITH rules(v) AS (SELECT '{"MonsterCount": 20, "BossLevelsPerFloor": 3, "FloorWCoin": 25, "RewardTiers": {"$id": "", "$values": [{"$id": "", "UpToFloor": 30, "BossWCoinPerFloor": 10, "JewelAmounts": {"$id": "", "$values": [{"$id": "", "Amount": 1, "Weight": 70}]}}, {"$id": "", "UpToFloor": 60, "BossWCoinPerFloor": 15, "JewelAmounts": {"$id": "", "$values": [{"$id": "", "Amount": 1, "Weight": 65}, {"$id": "", "Amount": 10, "Weight": 5}]}}, {"$id": "", "UpToFloor": 90, "BossWCoinPerFloor": 20, "JewelAmounts": {"$id": "", "$values": [{"$id": "", "Amount": 1, "Weight": 50}, {"$id": "", "Amount": 10, "Weight": 15}, {"$id": "", "Amount": 20, "Weight": 5}]}}, {"$id": "", "UpToFloor": 0, "BossWCoinPerFloor": 25, "JewelAmounts": {"$id": "", "$values": [{"$id": "", "Amount": 1, "Weight": 40}, {"$id": "", "Amount": 10, "Weight": 15}, {"$id": "", "Amount": 20, "Weight": 10}, {"$id": "", "Amount": 30, "Weight": 5}]}}]}, "Jewels": {"$id": "", "$values": [{"$id": "", "Group": 14, "Number": 13, "Packed": 30}, {"$id": "", "Group": 14, "Number": 14, "Packed": 31}]}}'::jsonb),
changed AS (
 UPDATE config."PlugInConfiguration" c
 SET "CustomConfiguration"=((c."CustomConfiguration"::jsonb - 'BossWCoinPerFloor' - 'JewelPercent' - 'JewelAmounts') || rules.v)::text
 FROM rules
 WHERE c."TypeId"='6d1f2c58-3f0b-4b7e-8a55-91d3c7e0b482' AND c."CustomConfiguration" IS NOT NULL
   AND ((c."CustomConfiguration"::jsonb - 'BossWCoinPerFloor' - 'JewelPercent' - 'JewelAmounts') || rules.v) <> c."CustomConfiguration"::jsonb
 RETURNING 1
) INSERT INTO changed_tower SELECT * FROM changed;

-- The portal reads the same board (since 14 December 2026).
DO $$ BEGIN
    IF EXISTS (SELECT FROM pg_roles WHERE rolname = 'mekka_portal') THEN
        GRANT USAGE ON SCHEMA mu_plugins TO mekka_portal;
        GRANT EXECUTE ON FUNCTION mu_plugins.tower_leaderboard(uuid), mu_plugins.tower_leaderboard(uuid,boolean) TO mekka_portal;
    END IF;
END $$;
SELECT count(*) FROM changed_tower;
COMMIT;
