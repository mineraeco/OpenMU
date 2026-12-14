-- The Coliseum of MekkaMU: its round map (83), the fights, the bets of the spectators and the ranking.
-- Players open and take challenges in a window of the client, there is no NPC.
-- The rules (rounds, time, stakes) are the configuration of the coliseum plugin. Apply to both a new and a
-- running installation. Prints the number of changed configuration rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE mekka_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';
CREATE TEMP TABLE changed_coliseum (n int) ON COMMIT DROP;

-- The ground from 112,112 on (Arena pieces, mekkamu-memo coliseu/planta-coliseu.py): a dot is free, # is blocked. Everything else is blocked.
CREATE TEMP TABLE coliseum_plan (y int, tiles text) ON COMMIT DROP;
INSERT INTO coliseum_plan VALUES
(112,'#################################'),
 (113,'################.################'),
 (114,'###########...........###########'),
 (115,'#########...............#########'),
 (116,'#######...................#######'),
 (117,'######........#####........######'),
 (118,'#####......###########......#####'),
 (119,'####......#############......####'),
 (120,'####.....#####.....#####.....####'),
 (121,'###.....####.........####.....###'),
 (122,'###....###.............###....###'),
 (123,'##....####.............####....##'),
 (124,'##....###...............###....##'),
 (125,'##....###...............###....##'),
 (126,'##...###.................###...##'),
 (127,'##...###.................###...##'),
 (128,'#....###.................###....#'),
 (129,'##...###.................###...##'),
 (130,'##...###.................###...##'),
 (131,'##....###...............###....##'),
 (132,'##....###...............###....##'),
 (133,'##....####.............####....##'),
 (134,'###....###.............###....###'),
 (135,'###.....####.........####.....###'),
 (136,'####.....#####.....#####.....####'),
 (137,'####......#############......####'),
 (138,'#####......###########......#####'),
 (139,'######........#####........######'),
 (140,'#######...................#######'),
 (141,'#########...............#########'),
 (142,'###########...........###########'),
 (143,'################.################'),
 (144,'#################################');

WITH terrain AS (
 SELECT '\x000000'::bytea || string_agg(
   CASE coalesce(substr(p.tiles, x-111, 1), '') WHEN '.' THEN '\x00'::bytea ELSE '\x04'::bytea END,
   ''::bytea ORDER BY y.y, x) AS data
 FROM generate_series(0,255) y(y) CROSS JOIN generate_series(0,255) x LEFT JOIN coliseum_plan p ON p.y=y.y AND x BETWEEN 112 AND 144
), changed AS (
 INSERT INTO config."GameMapDefinition" AS map ("Id","GameConfigurationId","SafezoneMapId","Number","Name","TerrainData","ExpMultiplier","Discriminator","IntroducedIn","IsActive")
 SELECT md5('mekkamu/coliseum/map/'||c.id)::uuid, c.id, town."Id", 83, 'Coliseum||pt=Coliseu||es=Coliseo', t.data, 1, 0, 0, true
 FROM mekka_config c CROSS JOIN terrain t
 JOIN config."GameMapDefinition" town ON town."GameConfigurationId"=c.id AND town."Number"=0 AND town."Discriminator"=0
 ON CONFLICT ("Id") DO UPDATE SET "TerrainData"=excluded."TerrainData","Name"=excluded."Name","SafezoneMapId"=excluded."SafezoneMapId"
 WHERE (map."TerrainData",map."Name",map."SafezoneMapId") IS DISTINCT FROM (excluded."TerrainData",excluded."Name",excluded."SafezoneMapId")
 RETURNING 1
) INSERT INTO changed_coliseum SELECT * FROM changed;

WITH changed AS (
 INSERT INTO config."ExitGate" AS g ("Id","MapId","X1","Y1","X2","Y2","Direction","IsSpawnGate")
 SELECT md5('mekkamu/coliseum/entrance/'||c.id)::uuid, md5('mekkamu/coliseum/map/'||c.id)::uuid, 121, 128, 121, 128, 5, false FROM mekka_config c
 ON CONFLICT ("Id") DO UPDATE SET "X1"=excluded."X1","Y1"=excluded."Y1","X2"=excluded."X2","Y2"=excluded."Y2"
 WHERE (g."X1",g."Y1",g."X2",g."Y2") IS DISTINCT FROM (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2")
 RETURNING 1
) INSERT INTO changed_coliseum SELECT * FROM changed;

-- The event entry lets the plugin find the map, and holds the two fighters and 40 spectators, and makes the login move a character out of it.
-- It stays inactive: the usual event entrances must not offer it.
WITH changed AS (
 INSERT INTO config."MiniGameDefinition" ("Id","EntranceId","GameConfigurationId","Type","Name","Description","GameLevel","MapCreationPolicy",
   "EnterDuration","GameDuration","ExitDuration","MaximumPlayerCount","SaveRankingStatistics","RequiresMasterClass","MinimumCharacterLevel","MaximumCharacterLevel",
   "MinimumSpecialCharacterLevel","MaximumSpecialCharacterLevel","TicketItemLevel","AllowParty","ArePlayerKillersAllowedToEnter","EntranceFee","IntroducedIn","IsActive","MinimumPlayerCount")
 SELECT md5('mekkamu/coliseum/game/'||c.id)::uuid, md5('mekkamu/coliseum/entrance/'||c.id)::uuid, c.id, 0, 'Coliseum||pt=Coliseu||es=Coliseo', '', 1, 0,
   interval '0', interval '5 minutes', interval '0', 42, false, false, 1, 400, 1, 400, 0, false, true, 0, 0, false, 1
 FROM mekka_config c
 ON CONFLICT ("Id") DO UPDATE SET "MaximumPlayerCount"=excluded."MaximumPlayerCount"
 WHERE config."MiniGameDefinition"."MaximumPlayerCount" IS DISTINCT FROM excluded."MaximumPlayerCount"
 RETURNING 1
) INSERT INTO changed_coliseum SELECT * FROM changed;

-- The Coliseum Master of the first version is gone: the client has a window for the Coliseum now.
WITH changed AS (
 DELETE FROM config."MonsterSpawnArea" WHERE "Id" IN (SELECT md5('mekkamu/coliseum/master-spawn/'||id)::uuid FROM mekka_config)
 RETURNING 1
) INSERT INTO changed_coliseum SELECT * FROM changed;
WITH changed AS (
 DELETE FROM config."MonsterDefinition" WHERE "Id" IN (SELECT md5('mekkamu/coliseum/master/'||id)::uuid FROM mekka_config)
 RETURNING 1
) INSERT INTO changed_coliseum SELECT * FROM changed;

-- One row for each fight. result: 1 the first won, 2 the second, 0 a draw, -1 void (the server stopped during the fight).
CREATE TABLE IF NOT EXISTS mu_plugins.coliseum_fight (
 id uuid PRIMARY KEY,
 first_id uuid REFERENCES data."Character"("Id") ON DELETE SET NULL,
 second_id uuid REFERENCES data."Character"("Id") ON DELETE SET NULL,
 stake integer NOT NULL CHECK (stake>=0),
 started_at timestamptz NOT NULL DEFAULT now(),
 ended_at timestamptz,
 first_wins smallint,
 second_wins smallint,
 result smallint CHECK (result IN (-1,0,1,2)));
CREATE INDEX IF NOT EXISTS coliseum_fight_started ON mu_plugins.coliseum_fight (started_at);
-- The address both fighters played from, when it was the same one (see coliseum_refusal).
ALTER TABLE mu_plugins.coliseum_fight ADD COLUMN IF NOT EXISTS shared_ip text;

-- The bets of the spectators of a fight, one for each character. They are a pool of their own: who bet on the
-- winner shares all of it by the size of the bet. A draw, a void fight or a winner nobody bet on gives each bet back.
CREATE TABLE IF NOT EXISTS mu_plugins.coliseum_bet (
 fight_id uuid NOT NULL REFERENCES mu_plugins.coliseum_fight(id) ON DELETE CASCADE,
 character_id uuid NOT NULL REFERENCES data."Character"("Id") ON DELETE CASCADE,
 side smallint NOT NULL CHECK (side IN (1,2)),
 amount integer NOT NULL CHECK (amount>0),
 payout integer,
 placed_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY (fight_id, character_id));

-- Ends a fight once and pays it: the winner gets both stakes, a draw or a void fight gives each stake back.
-- Then the bets of the spectators.
CREATE OR REPLACE FUNCTION mu_plugins.coliseum_settle(fight uuid, first_score smallint, second_score smallint, outcome smallint)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE f record; side integer; account uuid; coins integer; pool bigint; winners bigint;
BEGIN
 UPDATE mu_plugins.coliseum_fight SET ended_at=now(), first_wins=first_score, second_wins=second_score, result=outcome
 WHERE id=fight AND ended_at IS NULL RETURNING * INTO f;
 IF NOT FOUND THEN RETURN; END IF;
 IF f.stake>0 THEN
   FOR side IN 1..2 LOOP
     coins:=CASE WHEN outcome IN (0,-1) THEN f.stake WHEN outcome=side THEN 2*f.stake ELSE 0 END;
     SELECT "AccountId" INTO account FROM data."Character" WHERE "Id"=CASE side WHEN 1 THEN f.first_id ELSE f.second_id END;
     IF coins>0 AND account IS NOT NULL THEN
       INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
       VALUES (gen_random_uuid(),account,0,coins,now(),CASE WHEN outcome=side THEN 'Coliseum, won' ELSE 'Coliseum, stake back' END,'coliseum/'||fight||'/'||side);
     END IF;
   END LOOP;
 END IF;

 SELECT coalesce(sum(amount),0), coalesce(sum(amount) FILTER (WHERE b.side=outcome),0) INTO pool, winners
 FROM mu_plugins.coliseum_bet b WHERE fight_id=fight;
 UPDATE mu_plugins.coliseum_bet b SET payout=CASE WHEN outcome IN (1,2) AND winners>0 THEN
     CASE WHEN b.side=outcome THEN (b.amount::bigint*pool/winners)::integer ELSE 0 END
   ELSE b.amount END
 WHERE fight_id=fight;
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
 SELECT gen_random_uuid(),c."AccountId",0,b.payout,now(),CASE WHEN outcome IN (1,2) AND winners>0 THEN 'Coliseum, bet won' ELSE 'Coliseum, bet back' END,
   'coliseum/'||fight||'/bet/'||b.character_id
 FROM mu_plugins.coliseum_bet b JOIN data."Character" c ON c."Id"=b.character_id
 WHERE b.fight_id=fight AND b.payout>0;
END $$;

-- A spectator bets on a side (1 or 2) of a running fight. False when the character already bet on it.
CREATE OR REPLACE FUNCTION mu_plugins.coliseum_bet(fight uuid, actor uuid, bet_side smallint, coins integer)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
 INSERT INTO mu_plugins.coliseum_bet (fight_id, character_id, side, amount)
 SELECT fight, actor, bet_side, coins FROM mu_plugins.coliseum_fight WHERE id=fight AND ended_at IS NULL
 ON CONFLICT DO NOTHING;
 IF NOT FOUND THEN RETURN false; END IF;
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
 SELECT gen_random_uuid(),c."AccountId",0,-coins,now(),'Coliseum, bet','coliseum/'||fight||'/bet/'||actor||'/placed'
 FROM data."Character" c WHERE c."Id"=actor;
 RETURN true;
END $$;

-- Starts a fight and takes both stakes. Fights the server never finished are void, with the stakes back.
DROP FUNCTION IF EXISTS mu_plugins.coliseum_start(uuid,uuid,uuid,integer);
CREATE OR REPLACE FUNCTION mu_plugins.coliseum_start(fight uuid, first_actor uuid, second_actor uuid, coins integer, ip text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE stale uuid;
BEGIN
 FOR stale IN SELECT id FROM mu_plugins.coliseum_fight WHERE ended_at IS NULL AND started_at < now() - interval '15 minutes' LOOP
   PERFORM mu_plugins.coliseum_settle(stale, 0::smallint, 0::smallint, -1::smallint);
 END LOOP;
 INSERT INTO mu_plugins.coliseum_fight (id, first_id, second_id, stake, shared_ip) VALUES (fight, first_actor, second_actor, coins, ip);
 IF coins>0 THEN
   INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
   SELECT gen_random_uuid(),c."AccountId",0,-coins,now(),'Coliseum, stake','coliseum/'||fight||'/stake/'||s.side
   FROM (VALUES (1,first_actor),(2,second_actor)) s(side,actor) JOIN data."Character" c ON c."Id"=s.actor;
 END IF;
END $$;

-- Why two characters can't fight today, or null. A void fight doesn't count. The day is Brasília's.
-- "pair": 5 fights between the same two accounts, so nobody farms the ranking with a friend.
-- "ip": 2 fights of two characters from one address, so nobody fights their own second account all day.
CREATE OR REPLACE FUNCTION mu_plugins.coliseum_refusal(first_actor uuid, second_actor uuid, ip text)
RETURNS text LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
WITH today AS (
    SELECT f.* FROM mu_plugins.coliseum_fight f
    WHERE f.started_at >= date_trunc('day', now() AT TIME ZONE 'America/Sao_Paulo') AT TIME ZONE 'America/Sao_Paulo'
      AND f.result IS DISTINCT FROM -1
), accounts AS (
    SELECT (SELECT "AccountId" FROM data."Character" WHERE "Id"=first_actor) AS a,
           (SELECT "AccountId" FROM data."Character" WHERE "Id"=second_actor) AS b
)
SELECT CASE
  WHEN (SELECT count(*) FROM today t JOIN data."Character" x ON x."Id"=t.first_id JOIN data."Character" y ON y."Id"=t.second_id, accounts
        WHERE (x."AccountId"=a AND y."AccountId"=b) OR (x."AccountId"=b AND y."AccountId"=a)) >= 5 THEN 'pair'
  WHEN ip IS NOT NULL AND (SELECT count(*) FROM today WHERE shared_ip=ip) >= 2 THEN 'ip'
END;
$$;

-- Most wins first, then fewer losses, then more draws. All time or this week, like the PK board.
CREATE OR REPLACE FUNCTION mu_plugins.coliseum_leaderboard(actor uuid, weekly boolean)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
WITH fights AS (
    SELECT * FROM mu_plugins.coliseum_fight WHERE result>=0 AND started_at>=mu_plugins.kill_board_since(weekly)
), sides AS (
    SELECT first_id AS id, (result=1)::int AS w, (result=2)::int AS l, (result=0)::int AS d FROM fights
    UNION ALL SELECT second_id, (result=2)::int, (result=1)::int, (result=0)::int FROM fights
), totals AS (
    SELECT id, count(*)::int AS fights, sum(w)::int AS wins, sum(l)::int AS losses, sum(d)::int AS draws FROM sides WHERE id IS NOT NULL GROUP BY id
), ranked AS (
    SELECT t.*, c."Name" AS name, k."Number" AS class_num, row_number() OVER (ORDER BY t.wins DESC, t.losses, t.draws DESC, c."Name") AS position
    FROM totals t
    JOIN data."Character" c ON c."Id"=t.id
    JOIN data."Account" a ON a."Id"=c."AccountId"
    JOIN config."CharacterClass" k ON k."Id"=c."CharacterClassId"
    WHERE NOT a."IsBot" AND NOT a."IsTemplate" AND a."State" NOT IN (1,2,3) AND c."CharacterStatus"=0
)
SELECT jsonb_build_object(
    'ranking', coalesce((SELECT jsonb_agg(jsonb_build_object('name',name,'classNumber',class_num,'score',wins,'kills',0,'fights',fights,'losses',losses,'draws',draws,'position',position) ORDER BY position)
        FROM ranked WHERE position<=25), '[]'::jsonb),
    'own', (SELECT jsonb_build_object('overall',position,'score',wins,'kills',0,'fights',fights,'losses',losses,'draws',draws) FROM ranked WHERE id=actor)
);
$$;
REVOKE ALL ON FUNCTION mu_plugins.coliseum_settle(uuid,smallint,smallint,smallint), mu_plugins.coliseum_bet(uuid,uuid,smallint,integer), mu_plugins.coliseum_start(uuid,uuid,uuid,integer,text), mu_plugins.coliseum_refusal(uuid,uuid,text), mu_plugins.coliseum_leaderboard(uuid,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.coliseum_settle(uuid,smallint,smallint,smallint), mu_plugins.coliseum_bet(uuid,uuid,smallint,integer), mu_plugins.coliseum_start(uuid,uuid,uuid,integer,text), mu_plugins.coliseum_refusal(uuid,uuid,text), mu_plugins.coliseum_leaderboard(uuid,boolean) TO guild;

-- The portal reads the same board (since 14 December 2026).
DO $$ BEGIN
    IF EXISTS (SELECT FROM pg_roles WHERE rolname = 'mekka_portal') THEN
        GRANT USAGE ON SCHEMA mu_plugins TO mekka_portal;
        GRANT EXECUTE ON FUNCTION mu_plugins.coliseum_leaderboard(uuid,boolean) TO mekka_portal;
    END IF;
END $$;
SELECT count(*) FROM changed_coliseum;
COMMIT;
