-- Jogo do Bicho (owner, 20 December 2026): bets in WCoin on one of 25 animals; every day at 22:00 in Brasília a number
-- of 00 to 99 is drawn, whose animal wins and pays 15x (the plugin's rules). The Bicheiro stands in the bar of Lorencia.
-- The game server draws the number and calls these. The tables also hold kinds 2 to 4 (two, three and four digits),
-- from the first version; the plugin only takes the animal.
-- Apply to both a new and a running installation; running it again changes nothing. Prints the number of changed
-- configuration rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE bicho_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';
CREATE TEMP TABLE bicho_changed (n int) ON COMMIT DROP;

-- One row for each day's draw: the number and what was bet and paid on it.
CREATE TABLE IF NOT EXISTS mu_plugins.bicho_draw (
 day date PRIMARY KEY,
 number integer NOT NULL CHECK (number BETWEEN 0 AND 9999),
 staked bigint NOT NULL DEFAULT 0,
 paid bigint NOT NULL DEFAULT 0,
 drawn_at timestamptz NOT NULL DEFAULT now());

-- kind: 1 animal (guess 1 to 25), 2 the last two digits, 3 the last three, 4 all four. The bet belongs to the account;
-- the character is who placed it. prize is set by the draw, 0 when the bet lost.
CREATE TABLE IF NOT EXISTS mu_plugins.bicho_bet (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 day date NOT NULL,
 account_id uuid NOT NULL REFERENCES data."Account"("Id") ON DELETE CASCADE,
 character_id uuid REFERENCES data."Character"("Id") ON DELETE SET NULL,
 character_name text NOT NULL,
 kind smallint NOT NULL CHECK (kind BETWEEN 1 AND 4),
 guess integer NOT NULL CHECK (guess BETWEEN 0 AND 9999),
 amount integer NOT NULL CHECK (amount>0),
 prize integer,
 placed_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS bicho_bet_account ON mu_plugins.bicho_bet (account_id, day);
CREATE INDEX IF NOT EXISTS bicho_bet_day ON mu_plugins.bicho_bet (day);

-- The animal (1 to 25) of the last two digits: 01-04 is the first, 97-00 the last.
CREATE OR REPLACE FUNCTION mu_plugins.bicho_animal(drawn integer)
RETURNS integer LANGUAGE sql IMMUTABLE SET search_path = pg_catalog AS $$
SELECT CASE WHEN drawn % 100 = 0 THEN 25 ELSE (drawn % 100 - 1) / 4 + 1 END;
$$;

-- Places a bet and takes its WCoin as a coin grant the game server applies at once. 0 when it went through, 1 when
-- the day's limit of the account would be passed, 2 when the limit of the kind would be, 3 when the draw is out.
CREATE OR REPLACE FUNCTION mu_plugins.bicho_bet(actor uuid, bet_day date, bet_kind integer, bet_guess integer, bet_amount integer,
  day_limit integer, kind_limit integer)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE owner_id uuid; owner_name text; bet uuid := gen_random_uuid(); total bigint; kind_total bigint;
BEGIN
 SELECT c."AccountId", c."Name" INTO owner_id, owner_name FROM data."Character" c WHERE c."Id"=actor;
 IF owner_id IS NULL OR bet_amount<=0 OR bet_kind NOT BETWEEN 1 AND 4 THEN RETURN 3; END IF;
 IF EXISTS (SELECT FROM mu_plugins.bicho_draw WHERE day=bet_day) THEN RETURN 3; END IF;
 -- The characters of one account share its limit; one bet of the account at a time.
 PERFORM pg_advisory_xact_lock(hashtext('bicho/'||owner_id));
 SELECT coalesce(sum(amount),0), coalesce(sum(amount) FILTER (WHERE kind=bet_kind),0) INTO total, kind_total
 FROM mu_plugins.bicho_bet WHERE account_id=owner_id AND day=bet_day;
 IF total+bet_amount>day_limit THEN RETURN 1; END IF;
 IF kind_limit>0 AND kind_total+bet_amount>kind_limit THEN RETURN 2; END IF;
 INSERT INTO mu_plugins.bicho_bet (id, day, account_id, character_id, character_name, kind, guess, amount)
 VALUES (bet, bet_day, owner_id, actor, owner_name, bet_kind, bet_guess, bet_amount);
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
 VALUES (gen_random_uuid(), owner_id, 0, -bet_amount, now(), 'Jogo do Bicho, bet', 'bicho/'||bet||'/bet');
 RETURN 0;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.bicho_bet(uuid,date,integer,integer,integer,integer,integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.bicho_bet(uuid,date,integer,integer,integer,integer,integer) TO guild;

-- Draws a day once: saves the number, prices every bet of the day (its amount times the pay of its kind) and pays the
-- winners as coin grants. Returns the winning bets, or no row when the day was drawn before.
CREATE OR REPLACE FUNCTION mu_plugins.bicho_draw(draw_day date, drawn integer, pays integer[])
RETURNS TABLE (account_id uuid, character_name text, kind smallint, guess integer, amount integer, prize integer)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
 INSERT INTO mu_plugins.bicho_draw (day, number) VALUES (draw_day, drawn) ON CONFLICT (day) DO NOTHING;
 IF NOT FOUND THEN RETURN; END IF;
 UPDATE mu_plugins.bicho_bet b SET prize = CASE
   WHEN b.kind=1 AND b.guess=mu_plugins.bicho_animal(drawn) THEN b.amount*pays[1]
   WHEN b.kind=2 AND b.guess=drawn%100 THEN b.amount*pays[2]
   WHEN b.kind=3 AND b.guess=drawn%1000 THEN b.amount*pays[3]
   WHEN b.kind=4 AND b.guess=drawn THEN b.amount*pays[4]
   ELSE 0 END
 WHERE b.day=draw_day;
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
 SELECT gen_random_uuid(), b.account_id, 0, b.prize, now(), 'Jogo do Bicho, prize', 'bicho/'||b.id||'/prize'
 FROM mu_plugins.bicho_bet b WHERE b.day=draw_day AND b.prize>0;
 UPDATE mu_plugins.bicho_draw d SET
   staked=(SELECT coalesce(sum(b.amount),0) FROM mu_plugins.bicho_bet b WHERE b.day=draw_day),
   paid=(SELECT coalesce(sum(b.prize),0) FROM mu_plugins.bicho_bet b WHERE b.day=draw_day)
 WHERE d.day=draw_day;
 RETURN QUERY SELECT b.account_id, b.character_name, b.kind, b.guess, b.amount, b.prize
 FROM mu_plugins.bicho_bet b WHERE b.day=draw_day AND b.prize>0 ORDER BY b.prize DESC;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.bicho_draw(date,integer,integer[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.bicho_draw(date,integer,integer[]) TO guild;
GRANT SELECT ON mu_plugins.bicho_draw, mu_plugins.bicho_bet TO guild;

-- Four draws a day (owner, 22 December 2026): a draw is a day and its round, 1 for the first draw hour of the plugin
-- (4:00, 10:00, 16:00, 22:00 in Brasília). The draws and bets of before were the 22:00 one, round 4. The account's
-- limit stays a day's, over the day's draws.
ALTER TABLE mu_plugins.bicho_draw ADD COLUMN IF NOT EXISTS round smallint NOT NULL DEFAULT 4;
ALTER TABLE mu_plugins.bicho_bet ADD COLUMN IF NOT EXISTS round smallint NOT NULL DEFAULT 4;
DO $$
BEGIN
 IF (SELECT count(*) FROM pg_constraint c JOIN pg_attribute a ON a.attrelid=c.conrelid AND a.attnum=ANY(c.conkey)
     WHERE c.conrelid='mu_plugins.bicho_draw'::regclass AND c.contype='p') = 1 THEN
  ALTER TABLE mu_plugins.bicho_draw DROP CONSTRAINT bicho_draw_pkey;
  ALTER TABLE mu_plugins.bicho_draw ADD CONSTRAINT bicho_draw_pkey PRIMARY KEY (day, round);
 END IF;
END $$;
CREATE INDEX IF NOT EXISTS bicho_bet_draw ON mu_plugins.bicho_bet (day, round);

-- A bet on a draw; the limit counts the account's bets of the whole day. 3 when the draw is out.
CREATE OR REPLACE FUNCTION mu_plugins.bicho_bet(actor uuid, bet_day date, bet_round smallint, bet_kind integer, bet_guess integer,
  bet_amount integer, day_limit integer, kind_limit integer)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE owner_id uuid; owner_name text; bet uuid := gen_random_uuid(); total bigint; kind_total bigint;
BEGIN
 SELECT c."AccountId", c."Name" INTO owner_id, owner_name FROM data."Character" c WHERE c."Id"=actor;
 IF owner_id IS NULL OR bet_amount<=0 OR bet_kind NOT BETWEEN 1 AND 4 THEN RETURN 3; END IF;
 IF EXISTS (SELECT FROM mu_plugins.bicho_draw WHERE day=bet_day AND round=bet_round) THEN RETURN 3; END IF;
 PERFORM pg_advisory_xact_lock(hashtext('bicho/'||owner_id));
 SELECT coalesce(sum(amount),0), coalesce(sum(amount) FILTER (WHERE kind=bet_kind),0) INTO total, kind_total
 FROM mu_plugins.bicho_bet WHERE account_id=owner_id AND day=bet_day;
 IF total+bet_amount>day_limit THEN RETURN 1; END IF;
 IF kind_limit>0 AND kind_total+bet_amount>kind_limit THEN RETURN 2; END IF;
 INSERT INTO mu_plugins.bicho_bet (id, day, round, account_id, character_id, character_name, kind, guess, amount)
 VALUES (bet, bet_day, bet_round, owner_id, actor, owner_name, bet_kind, bet_guess, bet_amount);
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
 VALUES (gen_random_uuid(), owner_id, 0, -bet_amount, now(), 'Jogo do Bicho, bet', 'bicho/'||bet||'/bet');
 RETURN 0;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.bicho_bet(uuid,date,smallint,integer,integer,integer,integer,integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.bicho_bet(uuid,date,smallint,integer,integer,integer,integer,integer) TO guild;

-- Draws a round of a day once, like the daily draw before.
CREATE OR REPLACE FUNCTION mu_plugins.bicho_draw(draw_day date, draw_round smallint, drawn integer, pays integer[])
RETURNS TABLE (account_id uuid, character_name text, kind smallint, guess integer, amount integer, prize integer)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
 INSERT INTO mu_plugins.bicho_draw (day, round, number) VALUES (draw_day, draw_round, drawn) ON CONFLICT (day, round) DO NOTHING;
 IF NOT FOUND THEN RETURN; END IF;
 UPDATE mu_plugins.bicho_bet b SET prize = CASE
   WHEN b.kind=1 AND b.guess=mu_plugins.bicho_animal(drawn) THEN b.amount*pays[1]
   WHEN b.kind=2 AND b.guess=drawn%100 THEN b.amount*pays[2]
   WHEN b.kind=3 AND b.guess=drawn%1000 THEN b.amount*pays[3]
   WHEN b.kind=4 AND b.guess=drawn THEN b.amount*pays[4]
   ELSE 0 END
 WHERE b.day=draw_day AND b.round=draw_round;
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
 SELECT gen_random_uuid(), b.account_id, 0, b.prize, now(), 'Jogo do Bicho, prize', 'bicho/'||b.id||'/prize'
 FROM mu_plugins.bicho_bet b WHERE b.day=draw_day AND b.round=draw_round AND b.prize>0;
 UPDATE mu_plugins.bicho_draw d SET
   staked=(SELECT coalesce(sum(b.amount),0) FROM mu_plugins.bicho_bet b WHERE b.day=draw_day AND b.round=draw_round),
   paid=(SELECT coalesce(sum(b.prize),0) FROM mu_plugins.bicho_bet b WHERE b.day=draw_day AND b.round=draw_round)
 WHERE d.day=draw_day AND d.round=draw_round;
 RETURN QUERY SELECT b.account_id, b.character_name, b.kind, b.guess, b.amount, b.prize
 FROM mu_plugins.bicho_bet b WHERE b.day=draw_day AND b.round=draw_round AND b.prize>0 ORDER BY b.prize DESC;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.bicho_draw(date,smallint,integer,integer[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.bicho_draw(date,smallint,integer,integer[]) TO guild;

-- The daily draw of before: its round is the 22:00 one, and the old server calls it until the new one starts.
CREATE OR REPLACE FUNCTION mu_plugins.bicho_draw(draw_day date, drawn integer, pays integer[])
RETURNS TABLE (account_id uuid, character_name text, kind smallint, guess integer, amount integer, prize integer)
LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS $$
SELECT * FROM mu_plugins.bicho_draw(draw_day, 4::smallint, drawn, pays);
$$;

-- The rules of before had one draw hour; written again with the four.
WITH reset AS (
 UPDATE config."PlugInConfiguration" SET "CustomConfiguration"=NULL
 WHERE "TypeId"='6b1d2f84-3c7e-4a90-b5d1-8e2f4c6a9d37' AND "CustomConfiguration" IS NOT NULL
   AND "CustomConfiguration" NOT LIKE '%DrawHours%'
 RETURNING 1)
INSERT INTO bicho_changed SELECT * FROM reset;

-- The plugin writes its rules again when the stored ones are cleared; rules without the single pay are the first version's.
-- Later that day the Giant Mammoth (455) took group 23 from the Polluted Butterfly (419).
WITH reset AS (
 UPDATE config."PlugInConfiguration" SET "CustomConfiguration"=NULL
 WHERE "TypeId"='6b1d2f84-3c7e-4a90-b5d1-8e2f4c6a9d37' AND "CustomConfiguration" IS NOT NULL
   AND ("CustomConfiguration" NOT LIKE '%"Pay":%' OR "CustomConfiguration" LIKE '%419%')
 RETURNING 1)
INSERT INTO bicho_changed SELECT * FROM reset;

-- The Bicheiro: an NPC of ours in the bar of Lorencia.
WITH changed AS (
 INSERT INTO config."MonsterDefinition" ("Id","GameConfigurationId","Number","Designation","MoveRange","AttackRange","ViewRange","MoveDelay","AttackDelay","RespawnDelay",
   "Attribute","NumberOfMaximumItemDrops","NpcWindow","ObjectKind","IntroducedIn","IsActive","DropsNoZen")
 SELECT md5('mekkamu/bicho/npc/'||c.id)::uuid, c.id, 603, 'Bicheiro||pt=Bicheiro||es=Bichero', 0, 0, 0, interval '0', interval '0', interval '0', 0, 0, 0,
   (SELECT "ObjectKind" FROM config."MonsterDefinition" WHERE "GameConfigurationId"=c.id AND "Number"=371), 0, true, false
 FROM bicho_config c
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO bicho_changed SELECT * FROM changed;
WITH changed AS (
 INSERT INTO config."MonsterSpawnArea" AS spawn ("Id","GameMapId","MonsterDefinitionId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
 SELECT md5('mekkamu/bicho/spawn/'||c.id)::uuid, town."Id", md5('mekkamu/bicho/npc/'||c.id)::uuid, 122, 123, 122, 123, 4, 1, 0, 0
 FROM bicho_config c
 JOIN config."GameMapDefinition" town ON town."GameConfigurationId"=c.id AND town."Number"=0 AND town."Discriminator"=0
 ON CONFLICT ("Id") DO UPDATE SET ("X1","Y1","X2","Y2","Direction")=(excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 WHERE (spawn."X1",spawn."Y1",spawn."X2",spawn."Y2",spawn."Direction") IS DISTINCT FROM (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 RETURNING 1
) INSERT INTO bicho_changed SELECT * FROM changed;
-- The guards the Bicheiro had for a while on 20 December 2026 are gone again (owner).
WITH changed AS (
 DELETE FROM config."MonsterSpawnArea" WHERE "Id" IN (SELECT md5('mekkamu/bicho/guard/'||n||'/'||c.id)::uuid FROM bicho_config c, generate_series(1,2) n)
 RETURNING 1
) INSERT INTO bicho_changed SELECT * FROM changed;
WITH changed AS (
 DELETE FROM config."MonsterDefinition" WHERE "Id" IN (SELECT md5('mekkamu/bicho/'||k||'/'||c.id)::uuid FROM bicho_config c, unnest(ARRAY['guard-npc','archer-npc']) k)
 RETURNING 1
) INSERT INTO bicho_changed SELECT * FROM changed;
SELECT count(*) FROM bicho_changed;
COMMIT;
