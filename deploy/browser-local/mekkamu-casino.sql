-- Moss's casino in Elbeland (owner, 20 December 2026): each spin costs WCoin and gives one prize of the table in
-- the casino plugin. The game server hands the item over; this keeps the spins and moves the WCoin.
-- Apply to both a new and a running installation; running it again changes nothing. Prints the number of changed
-- configuration rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE casino_changed (n int) ON COMMIT DROP;
CREATE TABLE IF NOT EXISTS mu_plugins.casino_spin (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 character_id uuid NOT NULL REFERENCES data."Character"("Id") ON DELETE CASCADE,
 cost integer NOT NULL CHECK (cost>0),
 wcoin integer NOT NULL DEFAULT 0 CHECK (wcoin>=0),
 prize text NOT NULL,
 spun_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS casino_spin_character ON mu_plugins.casino_spin (character_id, spun_at);

-- Saves a spin, takes its cost and pays a WCoin prize, as coin grants the game server applies at once.
CREATE OR REPLACE FUNCTION mu_plugins.casino_spin(actor uuid, cost integer, coins integer, won text)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE spin uuid := gen_random_uuid(); owner_id uuid;
BEGIN
 SELECT c."AccountId" INTO owner_id FROM data."Character" c WHERE c."Id"=actor;
 IF owner_id IS NULL OR cost<=0 OR coins<0 THEN RETURN false; END IF;
 INSERT INTO mu_plugins.casino_spin (id, character_id, cost, wcoin, prize) VALUES (spin, actor, cost, coins, won);
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
 VALUES (gen_random_uuid(), owner_id, 0, -cost, now(), 'Moss casino, spin', 'casino/'||spin||'/cost');
 IF coins>0 THEN
   INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
   VALUES (gen_random_uuid(), owner_id, 0, coins, now(), 'Moss casino, prize', 'casino/'||spin||'/prize');
 END IF;
 RETURN true;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.casino_spin(uuid,integer,integer,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.casino_spin(uuid,integer,integer,text) TO guild;

-- 20 December 2026 (owner): 5 WCoin instead of the weak Excellent items, and batches of spins. The game writes the
-- new rules when the stored ones are cleared; stored rules without the 5 WCoin prize are an older table (the endgame
-- luck setting it used to look for is gone: since 22 December 2026 the endgame Excellent always has Luck).
WITH reset AS (
 UPDATE config."PlugInConfiguration" SET "CustomConfiguration"=NULL
 WHERE "TypeId"='3f8c2a71-9d4e-4b1a-8e65-0c7d2b9a4f13' AND "CustomConfiguration" IS NOT NULL AND "CustomConfiguration" !~ '"Amount":\s*5\s*[\n,}]'
 RETURNING 1)
INSERT INTO casino_changed SELECT * FROM reset;

-- Later on 20 December 2026 (owner): a 10 WCoin prize, fewer talismans of luck and Billion Coins, 1,000 WCoin less
-- rare. Stored rules without the 10 WCoin prize are the table before.
WITH reset AS (
 UPDATE config."PlugInConfiguration" SET "CustomConfiguration"=NULL
 WHERE "TypeId"='3f8c2a71-9d4e-4b1a-8e65-0c7d2b9a4f13' AND "CustomConfiguration" IS NOT NULL AND "CustomConfiguration" !~ '"Amount":\s*10\s*[\n}]'
 RETURNING 1)
INSERT INTO casino_changed SELECT * FROM reset;

-- Moss talks through the casino plugin: the server only asks the talk plugins for an NPC without a window.
WITH changed AS (
 UPDATE config."MonsterDefinition" SET "NpcWindow"=0 WHERE "Number"=492 AND "NpcWindow"<>0 RETURNING 1)
INSERT INTO casino_changed SELECT * FROM changed;
SELECT count(*) FROM casino_changed;
COMMIT;
