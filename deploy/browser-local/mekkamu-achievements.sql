-- MekkaMU achievements (since 14 December 2026, mekkamu-memo/mekka-mu/missoes/Conquistas.md). The goals, prizes and titles
-- are the configuration of the achievements plugin; these tables only keep what the characters did and took. Bosses come
-- from mu_plugins.boss_kill, the tower from mu_plugins.tower_clear and the Coliseum from mu_plugins.coliseum_fight.
-- Apply to both a new and a running installation. It changes configuration only when the stored rules of the achievements
-- plugin are older than its defaults: the game server must restart then (it writes the defaults again when it starts).
BEGIN;

-- What the game counts for the achievements: kills of a monster which gave experience (target = monster number), mini games
-- the character was in at the end (target = mini game type), the earned Zen and the counted player kills (target 0), and the
-- jewels picked up from monster drops or given by the server (target = mu_plugins.achievement_jewel: 1 Bless to 7 Chaos).
CREATE TABLE IF NOT EXISTS mu_plugins.achievement_count (
 character_id uuid NOT NULL REFERENCES data."Character"("Id") ON DELETE CASCADE,
 kind text NOT NULL CHECK (kind IN ('kill','event','zen','pk','jewel','wcoin','casino','bicho')),
 target smallint NOT NULL DEFAULT 0,
 amount bigint NOT NULL DEFAULT 0 CHECK (amount>=0),
 PRIMARY KEY (character_id, kind, target));

ALTER TABLE mu_plugins.achievement_count DROP CONSTRAINT IF EXISTS achievement_count_kind_check;
-- The WCoin a character spent (owner, 22 December 2026): in the WCoin shop, at Moss's casino and at the Bicheiro (target 0).
ALTER TABLE mu_plugins.achievement_count ADD CONSTRAINT achievement_count_kind_check CHECK (kind IN ('kill','event','zen','pk','jewel','wcoin','casino','bicho'));

-- The jewel of an item and how many it holds: a loose jewel is 1, a packed one 10 a level from 10 at level 0. Null for
-- anything else. 1 Bless, 2 Soul, 3 Life, 4 Creation, 5 Guardian, 6 Harmony, 7 Chaos; the plugin knows the same numbers.
CREATE OR REPLACE FUNCTION mu_plugins.achievement_jewel(item_group smallint, item_number smallint, item_level smallint)
RETURNS TABLE (jewel smallint, amount integer) LANGUAGE sql IMMUTABLE SET search_path=pg_catalog AS $$
 SELECT j.jewel, CASE WHEN j.packed THEN (item_level+1)*10 ELSE 1 END
 FROM (VALUES (14,13,1,false),(14,14,2,false),(14,16,3,false),(14,22,4,false),(14,31,5,false),(14,42,6,false),(12,15,7,false),
  (12,30,1,true),(12,31,2,true),(12,136,3,true),(12,137,4,true),(12,138,5,true),(12,140,6,true),(12,141,7,true))
  AS j(g, n, jewel, packed)
 WHERE j.g=item_group AND j.n=item_number;
$$;

-- A jewel the server gives through the waiting items (daily rewards, tower, achievements) counts when it is queued.
-- The marketplace doesn't use mu_plugins.reward_delivery, so bought jewels don't count.
CREATE OR REPLACE FUNCTION mu_plugins.achievement_count_reward() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
SET search_path=pg_catalog AS $$
BEGIN
 INSERT INTO mu_plugins.achievement_count AS c (character_id, kind, target, amount)
 SELECT w."CharacterId", 'jewel', j.jewel, j.amount
 FROM data."WaitingItem" w JOIN data."Item" i ON i."Id"=w."ItemId" JOIN config."ItemDefinition" d ON d."Id"=i."DefinitionId"
 CROSS JOIN LATERAL mu_plugins.achievement_jewel(d."Group"::smallint, d."Number"::smallint, i."Level"::smallint) j
 WHERE w."Id"=NEW.waiting_id AND w."CharacterId" IS NOT NULL
 ON CONFLICT (character_id, kind, target) DO UPDATE SET amount=c.amount+excluded.amount;
 RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS achievement_count_reward ON mu_plugins.reward_delivery;
CREATE TRIGGER achievement_count_reward AFTER INSERT ON mu_plugins.reward_delivery
 FOR EACH ROW EXECUTE FUNCTION mu_plugins.achievement_count_reward();
REVOKE ALL ON FUNCTION mu_plugins.achievement_count_reward() FROM PUBLIC;

-- The last counted kill of each victim, for the rule "the same victim counts once per hour".
CREATE TABLE IF NOT EXISTS mu_plugins.achievement_pk_credit (
 killer uuid NOT NULL REFERENCES data."Character"("Id") ON DELETE CASCADE,
 victim uuid NOT NULL,
 counted_at timestamptz NOT NULL,
 PRIMARY KEY (killer, victim));

-- One row for each star a character took, with what it got.
CREATE TABLE IF NOT EXISTS mu_plugins.achievement_claim (
 character_id uuid NOT NULL REFERENCES data."Character"("Id") ON DELETE CASCADE,
 achievement text NOT NULL,
 star smallint NOT NULL CHECK (star BETWEEN 1 AND 3),
 claimed_at timestamptz NOT NULL DEFAULT now(),
 wcoin integer NOT NULL,
 items jsonb NOT NULL,
 PRIMARY KEY (character_id, achievement, star));

-- The title a character shows: the achievement whose last star gave it.
CREATE TABLE IF NOT EXISTS mu_plugins.character_title (
 character_id uuid PRIMARY KEY REFERENCES data."Character"("Id") ON DELETE CASCADE,
 achievement text NOT NULL,
 chosen_at timestamptz NOT NULL DEFAULT now());

-- Adds the counts of one character in one statement (the game writes its kills every 20 seconds).
CREATE OR REPLACE FUNCTION mu_plugins.achievement_add(actor uuid, kinds text[], targets smallint[], amounts bigint[])
RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS $$
INSERT INTO mu_plugins.achievement_count (character_id, kind, target, amount)
SELECT actor, k, t, sum(a) FROM unnest(kinds, targets, amounts) AS u(k, t, a) WHERE a > 0 GROUP BY k, t
ON CONFLICT (character_id, kind, target) DO UPDATE SET amount = mu_plugins.achievement_count.amount + excluded.amount;
$$;

-- Counts a player kill unless the victim is of the killer's own account or the killer got the same victim
-- counted in the last hour. Returns whether it counted.
CREATE OR REPLACE FUNCTION mu_plugins.achievement_pk(killer_id uuid, victim_id uuid)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
 IF (SELECT "AccountId" FROM data."Character" WHERE "Id"=killer_id) IS NOT DISTINCT FROM (SELECT "AccountId" FROM data."Character" WHERE "Id"=victim_id) THEN
   RETURN false;
 END IF;
 INSERT INTO mu_plugins.achievement_pk_credit AS c (killer, victim, counted_at) VALUES (killer_id, victim_id, now())
 ON CONFLICT (killer, victim) DO UPDATE SET counted_at = excluded.counted_at WHERE c.counted_at <= now() - interval '1 hour';
 IF NOT FOUND THEN RETURN false; END IF;
 PERFORM mu_plugins.achievement_add(killer_id, ARRAY['pk'], ARRAY[0::smallint], ARRAY[1::bigint]);
 RETURN true;
END $$;

-- Everything the achievements of a character are made of. Since 22 December 2026 (owner) the achievements belong to the
-- account: the counts, bosses, tower and Coliseum of all its characters add up and a star taken by one is taken for all.
-- The shown title stays the character's own choice.
CREATE OR REPLACE FUNCTION mu_plugins.achievement_state(actor uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
WITH mates AS (
 SELECT m."Id" FROM data."Character" m JOIN data."Character" a ON a."AccountId"=m."AccountId" WHERE a."Id"=actor)
SELECT jsonb_build_object(
 'counts', coalesce((SELECT jsonb_object_agg(key, amount) FROM (SELECT kind||':'||target AS key, sum(amount) AS amount
   FROM mu_plugins.achievement_count WHERE character_id IN (SELECT "Id" FROM mates) GROUP BY kind, target) c), '{}'::jsonb),
 'bosses', coalesce((SELECT jsonb_object_agg(monster, kills) FROM (SELECT monster, count(*) AS kills FROM mu_plugins.boss_kill
   WHERE killer IN (SELECT "Id" FROM mates) GROUP BY monster) b), '{}'::jsonb),
 'tower', (SELECT coalesce(max(floor),0) FROM mu_plugins.tower_clear WHERE character_id IN (SELECT "Id" FROM mates)),
 'coliseum', (SELECT count(*) FROM mu_plugins.coliseum_fight
   WHERE (first_id IN (SELECT "Id" FROM mates) AND result=1) OR (second_id IN (SELECT "Id" FROM mates) AND result=2)),
 'claims', coalesce((SELECT jsonb_agg(jsonb_build_array(achievement, star)) FROM (SELECT DISTINCT achievement, star
   FROM mu_plugins.achievement_claim WHERE character_id IN (SELECT "Id" FROM mates)) k), '[]'::jsonb),
 'title', (SELECT achievement FROM mu_plugins.character_title WHERE character_id=actor));
$$;

-- Takes the prize of a star once for the account: the WCoin for the account and the items waiting for the character.
-- Returns the waiting items, or NULL when the star was already taken.
CREATE OR REPLACE FUNCTION mu_plugins.achievement_claim(actor uuid, achievement_id text, star_number smallint, coins integer, rewards jsonb)
RETURNS uuid[] LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE award record; waiting uuid; item uuid; owner_id uuid; config_id uuid; definition uuid; pieces integer; queued uuid[] := '{}'; i integer;
BEGIN
 SELECT c."AccountId",k."GameConfigurationId" INTO STRICT owner_id,config_id
 FROM data."Character" c JOIN config."CharacterClass" k ON k."Id"=c."CharacterClassId" WHERE c."Id"=actor;
 -- One star for each account (owner, 22 December 2026), whichever character takes it.
 PERFORM pg_advisory_xact_lock(hashtextextended(owner_id::text,83));
 IF EXISTS (SELECT FROM mu_plugins.achievement_claim a JOIN data."Character" c ON c."Id"=a.character_id
            WHERE c."AccountId"=owner_id AND a.achievement=achievement_id AND a.star=star_number) THEN
   RETURN NULL;
 END IF;
 INSERT INTO mu_plugins.achievement_claim (character_id, achievement, star, wcoin, items)
 VALUES (actor, achievement_id, star_number, greatest(coins,0), rewards) ON CONFLICT DO NOTHING;
 IF NOT FOUND THEN RETURN NULL; END IF;
 IF coins > 0 THEN
   INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
   VALUES (gen_random_uuid(),owner_id,0,coins,now(),'Achievement '||achievement_id||', star '||star_number,
     'achievement/'||actor||'/'||achievement_id||'/'||star_number);
 END IF;
 FOR award IN SELECT * FROM jsonb_to_recordset(rewards) r("group" smallint, "number" smallint, "level" smallint, "count" integer) LOOP
   SELECT "Id","Durability" INTO STRICT definition,pieces FROM config."ItemDefinition"
   WHERE "GameConfigurationId"=config_id AND "IsActive" AND ("Group","Number")=(award."group",award."number");
   FOR i IN 1..greatest(1,least(coalesce(award."count",1),100)) LOOP
     item:=gen_random_uuid(); waiting:=gen_random_uuid();
     INSERT INTO data."Item" ("Id","DefinitionId","ItemSlot","Durability","Level","HasSkill","SocketCount")
     VALUES (item,definition,0,greatest(1,pieces),coalesce(award."level",0),false,0);
     INSERT INTO data."WaitingItem" ("Id","ItemId","CharacterId","Reason","AddedAt") VALUES (waiting,item,actor,0,now());
     INSERT INTO mu_plugins.reward_delivery VALUES (waiting);
     queued:=queued||waiting;
   END LOOP;
 END LOOP;
 RETURN queued;
END $$;

-- Shows the title of an achievement, or none. The game checks that the character earned it.
CREATE OR REPLACE FUNCTION mu_plugins.achievement_set_title(actor uuid, achievement_id text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
 IF achievement_id IS NULL OR achievement_id = '' THEN
   DELETE FROM mu_plugins.character_title WHERE character_id=actor;
 ELSE
   INSERT INTO mu_plugins.character_title (character_id, achievement) VALUES (actor, achievement_id)
   ON CONFLICT (character_id) DO UPDATE SET achievement=excluded.achievement, chosen_at=now();
 END IF;
END $$;

REVOKE ALL ON FUNCTION mu_plugins.achievement_add(uuid,text[],smallint[],bigint[]), mu_plugins.achievement_pk(uuid,uuid),
 mu_plugins.achievement_state(uuid), mu_plugins.achievement_claim(uuid,text,smallint,integer,jsonb),
 mu_plugins.achievement_set_title(uuid,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.achievement_add(uuid,text[],smallint[],bigint[]), mu_plugins.achievement_pk(uuid,uuid),
 mu_plugins.achievement_state(uuid), mu_plugins.achievement_claim(uuid,text,smallint,integer,jsonb),
 mu_plugins.achievement_set_title(uuid,text) TO guild;
-- The rules of 22 December 2026 (Hydra, Balrog, the elites of Vulcanus, the WCoin achievements, the titles by the strength
-- of the boss): stored rules without them go back to the plugin's defaults.
UPDATE config."PlugInConfiguration" SET "CustomConfiguration"=NULL
WHERE "TypeId"='c4a7e2d9-1b3f-4e86-a5c0-7d2e9f4b1a63' AND "CustomConfiguration" IS NOT NULL
  AND "CustomConfiguration" !~ '"Id": "wcoinSpent"';

-- Later on 22 December 2026 (owner): the casino counts spins (5,000 for three stars), the Bicheiro counts bets (1,000)
-- and the WCoin spent at both counts as WCoin spent. Stored rules with the casino's old goals go back to the defaults.
UPDATE config."PlugInConfiguration" SET "CustomConfiguration"=NULL
WHERE "TypeId"='c4a7e2d9-1b3f-4e86-a5c0-7d2e9f4b1a63' AND "CustomConfiguration" IS NOT NULL
  AND "CustomConfiguration" ~ '"Id": "casino",\s*"Kind": \d+,\s*"Targets": \[\],\s*"Goals": \[\s*2500,';

-- The counts made before: the casino's WCoin becomes spins (25 WCoin each) and the bets are counted from the Bicheiro's
-- table since the achievements went live (alpha-1.4.37, 16:16 UTC); both WCoin amounts join the WCoin spent. Done once, recorded in achievement_migration.
CREATE TABLE IF NOT EXISTS mu_plugins.achievement_migration (name text PRIMARY KEY, done_at timestamptz NOT NULL DEFAULT now());
REVOKE ALL ON mu_plugins.achievement_migration FROM PUBLIC;
DO $$
BEGIN
 IF NOT EXISTS (SELECT 1 FROM mu_plugins.achievement_migration WHERE name='casino-spins-bicho-bets') THEN
  INSERT INTO mu_plugins.achievement_count (character_id, kind, target, amount)
  SELECT character_id, 'wcoin', 0, sum(amount) FROM mu_plugins.achievement_count WHERE kind IN ('casino','bicho') AND target=0
  GROUP BY character_id
  ON CONFLICT (character_id, kind, target) DO UPDATE SET amount=mu_plugins.achievement_count.amount+EXCLUDED.amount;
  UPDATE mu_plugins.achievement_count SET amount=amount/25 WHERE kind='casino' AND target=0;
  DELETE FROM mu_plugins.achievement_count WHERE kind='bicho';
  INSERT INTO mu_plugins.achievement_count (character_id, kind, target, amount)
  SELECT b.character_id, 'bicho', 0, count(*) FROM mu_plugins.bicho_bet b JOIN data."Character" c ON c."Id"=b.character_id
  WHERE b.placed_at >= '2026-12-22 16:16+00' GROUP BY b.character_id;
  INSERT INTO mu_plugins.achievement_migration (name) VALUES ('casino-spins-bicho-bets');
 END IF;
END $$;
COMMIT;
