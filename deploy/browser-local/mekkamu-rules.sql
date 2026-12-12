-- Apply to both the initial Season 6 database and a running MekkaMU installation.
BEGIN;
CREATE TEMP TABLE mekka_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';

CREATE TEMP TABLE previous_rules ON COMMIT DROP AS
SELECT p."Id",p."IsActive",p."CustomConfiguration"::jsonb AS rules FROM config."PlugInConfiguration" p JOIN mekka_config c ON c.id=p."GameConfigurationId"
WHERE "TypeId" IN ('6a9d585d-79d7-4674-b6ea-7e87392fa501','0f1e2d3c-4b5a-6978-8c7d-6e5f4a3b2c1d','b3f5d1a8-6c24-4e79-9a0d-8f17c2e5b346');
CREATE TEMP TABLE changed_data (n int) ON COMMIT DROP;
WITH changed AS (
 UPDATE config."GameConfiguration" SET "ExperienceRate"=100
 WHERE "Id" IN (SELECT id FROM mekka_config) AND "ExperienceRate" IS DISTINCT FROM 100
 RETURNING 1
) INSERT INTO changed_data SELECT * FROM changed;
-- Castle Siege: a guild registers with 10 members (Season 6 asks for 20) while the server is small.
WITH changed AS (
 UPDATE config."CastleSiegeConfiguration" cs SET "RegisterMinMembers"=10
 FROM config."GameConfiguration" g
 WHERE g."Id" IN (SELECT id FROM mekka_config) AND g."CastleSiegeConfigurationId"=cs."Id"
   AND cs."RegisterMinMembers" IS DISTINCT FROM 10
 RETURNING 1
) INSERT INTO changed_data SELECT * FROM changed;
-- Greater Damage (1), Greater Defense (2), Soul Barrier (4) and Swell Life (8, 135) start at 5 minutes
-- instead of 1. The seconds from energy stay on top, so the limit of Swell Life rises from 180 to 420.
WITH changed AS (
 UPDATE config."PowerUpDefinitionValue" v
 SET "Value"=300, "MaximumValue"=CASE WHEN e."Number" IN (8,135) THEN 420 ELSE v."MaximumValue" END
 FROM config."MagicEffectDefinition" e JOIN mekka_config c ON c.id=e."GameConfigurationId"
 WHERE e."DurationId"=v."Id" AND e."Number" IN (1,2,4,8,135)
   AND (v."Value"<>300 OR (e."Number" IN (8,135) AND v."MaximumValue" IS DISTINCT FROM 420))
 RETURNING 1
) INSERT INTO changed_data SELECT * FROM changed;
-- Server time (clock in the game and the event timetables) in São Paulo, UTC-3.
UPDATE config."SystemConfiguration" SET "TimeZoneId"='America/Sao_Paulo' WHERE "TimeZoneId" IS DISTINCT FROM 'America/Sao_Paulo';
INSERT INTO config."AttributeDefinition" ("Id","GameConfigurationId","Designation","Description")
SELECT counter.id::uuid,c.id,counter.name,counter.description FROM mekka_config c CROSS JOIN (VALUES
 ('07898cb0-c1f3-45df-a6d3-ead028385818','Reset Reward Day','Calendar day number of the last reset reward.'),
 ('2a87cfa8-226a-4761-acdd-94e31ad69724','Reset Reward Coins','Coins earned from resets on the reward day.'),
 ('744ec69f-b6a7-41c5-af6f-fa6df221723b','Offline Leveling Day','Calendar day number of the last offline leveling.'),
 ('2ad3577c-7799-4b77-bb7c-3f35e954a1a8','Offline Leveling Seconds','Seconds of offline leveling on the offline leveling day.')
) counter(id,name,description) ON CONFLICT ("Id") DO NOTHING;

-- A guild master away for 7 days hands the guild over: assistant, battle master, then the member with the most resets.
-- Only members seen in the last 7 days can take over; without one the guild stays as it is.
UPDATE config."PlugInConfiguration" SET "IsActive"=true,
 "CustomConfiguration"=(COALESCE(NULLIF("CustomConfiguration", '')::jsonb, '{}'::jsonb)
  || '{"InactiveDays":7,"CheckInterval":"01:00:00","MaximumGuildsPerCheck":10,"DissolveGuildsWithoutHeir":false}'::jsonb)::text
 WHERE "GameConfigurationId" IN (SELECT id FROM mekka_config) AND "TypeId"='b3f5d1a8-6c24-4e79-9a0d-8f17c2e5b346'
   AND ("IsActive" IS DISTINCT FROM true OR NOT COALESCE(NULLIF("CustomConfiguration", '')::jsonb, '{}'::jsonb)
        @> '{"InactiveDays":7,"CheckInterval":"01:00:00","MaximumGuildsPerCheck":10,"DissolveGuildsWithoutHeir":false}'::jsonb);

UPDATE config."PlugInConfiguration" SET "IsActive"=true,
 "CustomConfiguration"=(COALESCE(NULLIF("CustomConfiguration", '')::jsonb, '{}'::jsonb) || '{"RemoveExpiredItems":true}'::jsonb)::text
 WHERE "GameConfigurationId" IN (SELECT id FROM mekka_config) AND "TypeId"='3f264fd8-4431-49d5-8a5e-e600467cf728';

UPDATE config."PlugInConfiguration" SET "IsActive"=true,
 "CustomConfiguration"=(coalesce("CustomConfiguration"::jsonb,'{}') || '{
 "RequiredLevel":400,"RequiredMoney":1000000,"MultiplyRequiredMoneyByResetCount":true,
 "PointsTiers":[{"MinimumResetCount":1,"PointsGranted":500},{"MinimumResetCount":101,"PointsGranted":300},{"MinimumResetCount":201,"PointsGranted":100},{"MinimumResetCount":501,"PointsGranted":0}],
 "CoinsPerReset":5,"DailyCoinLimit":25,"RewardTimeZone":"America/Sao_Paulo",
 "VipTiers":[{"Tier":0,"CoinsPerReset":5,"DailyCoinLimit":25,"RequiredLevel":400,"ExperienceMultiplier":1,"OfflineLevelingHoursPerDay":0},
 {"Tier":1,"CoinsPerReset":10,"DailyCoinLimit":50,"RequiredLevel":380,"ExperienceMultiplier":1.2,"ResetMaster":true,"OfflineLevelingHoursPerDay":2},
 {"Tier":2,"CoinsPerReset":15,"DailyCoinLimit":150,"RequiredLevel":370,"ExperienceMultiplier":1.5,"ResetMaster":true,"OfflineLevelingHoursPerDay":5},
 {"Tier":3,"CoinsPerReset":20,"DailyCoinLimit":300,"RequiredLevel":350,"ExperienceMultiplier":2,"ResetStats":true,"ResetMaster":true,"OfflineLevelingHoursPerDay":8}]
 }'::jsonb)::text
WHERE "GameConfigurationId" IN (SELECT id FROM mekka_config) AND "TypeId"='6a9d585d-79d7-4674-b6ea-7e87392fa501';
UPDATE config."PlugInConfiguration" SET "IsActive"=true,
 "CustomConfiguration"=(coalesce("CustomConfiguration"::jsonb,'{}') || '{"ChatCommandEnabled":true,"MoveHome":false,"LogOut":false}')::text
WHERE "GameConfigurationId" IN (SELECT id FROM mekka_config) AND "TypeId"='0f1e2d3c-4b5a-6978-8c7d-6e5f4a3b2c1d';

-- The box generator rolls the Excellent group first and uses the guaranteed Zen fallback.
WITH changed AS (UPDATE config."ItemDropItemGroup" g SET "Chance"=0.5
FROM config."ItemDefinition" box
WHERE g."ItemDefinitionId"=box."Id" AND box."Group"=14 AND box."Number"=11
AND box."GameConfigurationId" IN (SELECT id FROM mekka_config)
AND g."SourceItemLevel" BETWEEN 8 AND 12 AND g."ItemType"=2 AND g."Chance"<>0.5 RETURNING 1) INSERT INTO changed_data SELECT * FROM changed;

-- Monsters drop zen in 20% of the kills (50% before) and 40% of the amount. Boxes, the Golden Archer and
-- the event rewards keep their zen.
WITH changed AS (UPDATE config."DropItemGroup" SET "Chance"=0.2
 WHERE "Id"='00000200-0001-0000-0000-000000000000' AND "ItemType"=5
   AND "GameConfigurationId" IN (SELECT id FROM mekka_config) AND "Chance"<>0.2 RETURNING 1) INSERT INTO changed_data SELECT * FROM changed;
INSERT INTO config."AttributeDefinition" ("Id","GameConfigurationId","Designation","Description")
SELECT '9d2c6b1e-4f83-4a57-b0e9-71c5a83d2f46',id,'Monster Money Amount Rate',
 'Defines a multiplier for the amount of money which killed monsters drop. Without a value, they drop the full amount.'
FROM mekka_config ON CONFLICT ("Id") DO NOTHING;
WITH changed AS (
 INSERT INTO config."ConstValueAttribute" ("Id","DefinitionId","GameConfigurationId","Value","AggregateType")
 SELECT md5('mekkamu/monster-money-rate/'||id)::uuid,'9d2c6b1e-4f83-4a57-b0e9-71c5a83d2f46',id,0.4,0 FROM mekka_config
 ON CONFLICT ("Id") DO UPDATE SET "Value"=EXCLUDED."Value"
 WHERE config."ConstValueAttribute"."Value" IS DISTINCT FROM EXCLUDED."Value" RETURNING 1
) INSERT INTO changed_data SELECT * FROM changed;

CREATE SCHEMA IF NOT EXISTS mu_plugins;
CREATE OR REPLACE FUNCTION mu_plugins.welcome_bronze() RETURNS trigger LANGUAGE plpgsql
SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
 INSERT INTO data."AccountAttributeGrant" ("Id","AccountId","AttributeId","Value","ValidUntil")
 VALUES (md5('mekkamu/trial/'||NEW."Id")::uuid,NEW."Id",'195474d6-59a2-4033-9c30-8628ecc0097e',1,now()+interval '7 days');
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION mu_plugins.welcome_bronze() FROM PUBLIC;
CREATE OR REPLACE TRIGGER welcome_bronze AFTER INSERT ON data."Account"
 FOR EACH ROW EXECUTE FUNCTION mu_plugins.welcome_bronze();

-- Grant the same four base classes to existing accounts and to every new signup.
CREATE OR REPLACE VIEW mu_plugins.starting_character_classes AS
SELECT c."Id" FROM config."CharacterClass" c
WHERE c."GameConfigurationId" IN (SELECT "GameConfigurationId" FROM config."AttributeDefinition"
                                  WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e')
  AND c."IsActive" AND c."CanGetCreated" AND c."Number" IN (12,16,20,24);

WITH changed AS (
 UPDATE config."CharacterClass" SET "LevelRequirementByCreation"=0
 WHERE "Id" IN (SELECT "Id" FROM mu_plugins.starting_character_classes)
   AND "LevelRequirementByCreation"<>0 RETURNING 1
) INSERT INTO changed_data SELECT * FROM changed;

CREATE OR REPLACE FUNCTION mu_plugins.unlock_starting_classes() RETURNS trigger LANGUAGE plpgsql
SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 INSERT INTO data."AccountCharacterClass" ("AccountId","CharacterClassId")
 SELECT a."Id", c."Id" FROM data."Account" a CROSS JOIN mu_plugins.starting_character_classes c
 WHERE a."Id"=NEW."Id" ON CONFLICT DO NOTHING;
 RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION mu_plugins.unlock_starting_classes() FROM PUBLIC;
-- Account importers may already provide unlocks in the same transaction.
DROP TRIGGER IF EXISTS unlock_starting_classes ON data."Account";
CREATE CONSTRAINT TRIGGER unlock_starting_classes AFTER INSERT ON data."Account"
 DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION mu_plugins.unlock_starting_classes();

INSERT INTO data."AccountCharacterClass" ("AccountId","CharacterClassId")
SELECT a."Id",c."Id" FROM data."Account" a CROSS JOIN mu_plugins.starting_character_classes c
ON CONFLICT DO NOTHING;

SELECT (EXISTS(SELECT FROM changed_data) OR EXISTS(SELECT FROM previous_rules r JOIN config."PlugInConfiguration" p USING ("Id")
 WHERE r."IsActive" IS DISTINCT FROM p."IsActive" OR r.rules IS DISTINCT FROM p."CustomConfiguration"::jsonb))::int;

CREATE TABLE IF NOT EXISTS mu_plugins.vip_payment (
 session_id text PRIMARY KEY,
 account_id uuid NOT NULL REFERENCES data."Account" ("Id") ON DELETE CASCADE,
 tier smallint NOT NULL CHECK (tier BETWEEN 1 AND 3),
 grant_id uuid NOT NULL,
 starts_at timestamptz NOT NULL, ends_at timestamptz NOT NULL
);
CREATE INDEX IF NOT EXISTS vip_payment_account_end ON mu_plugins.vip_payment(account_id, ends_at DESC);

-- Grants add together. When two paid passes are queued, the earlier grant
-- stores the difference so its expiration automatically activates the next tier.
CREATE OR REPLACE FUNCTION mu_plugins.redeem_vip(payment text, owner_id uuid, purchased_tier int)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE
 vip_attribute constant uuid := '195474d6-59a2-4033-9c30-8628ecc0097e';
 begins timestamptz := now();
 ends timestamptz;
 previous_grant uuid;
 previous_end timestamptz;
 next_grant uuid := gen_random_uuid();
BEGIN
 IF purchased_tier IS NULL OR purchased_tier NOT BETWEEN 1 AND 3 OR payment IS NULL OR payment='' THEN RAISE EXCEPTION 'Invalid VIP payment'; END IF;
 PERFORM 1 FROM data."Account" WHERE "Id"=owner_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Unknown VIP account'; END IF;
 IF EXISTS (SELECT FROM mu_plugins.vip_payment WHERE session_id=payment) THEN RETURN; END IF;
 SELECT grant_id, ends_at INTO previous_grant, previous_end FROM mu_plugins.vip_payment
 WHERE account_id=owner_id AND ends_at>now() ORDER BY ends_at DESC LIMIT 1;
 IF previous_grant IS NULL THEN
   SELECT "Id","ValidUntil" INTO previous_grant,previous_end FROM data."AccountAttributeGrant"
   WHERE "Id"=md5('mekkamu/trial/'||owner_id)::uuid AND "AccountId"=owner_id AND "AttributeId"=vip_attribute AND "ValidUntil">now();
   IF previous_grant IS NOT NULL AND purchased_tier>1 THEN
     UPDATE data."AccountAttributeGrant" SET "ValidUntil"=now() WHERE "Id"=previous_grant;
     previous_grant := NULL;
   END IF;
 END IF;
 IF previous_grant IS NOT NULL THEN
   begins := previous_end;
   UPDATE data."AccountAttributeGrant" SET "Value"="Value"-purchased_tier WHERE "Id"=previous_grant;
 END IF;
 ends := begins+interval '720 hours';
 INSERT INTO mu_plugins.vip_payment VALUES (payment,owner_id,purchased_tier,next_grant,begins,ends);
 INSERT INTO data."AccountAttributeGrant" ("Id","AccountId","AttributeId","Value","ValidUntil")
 VALUES (next_grant,owner_id,vip_attribute,purchased_tier,ends);
END;
$$;
REVOKE ALL ON FUNCTION mu_plugins.redeem_vip(text,uuid,int) FROM PUBLIC;
DO $$ BEGIN
 IF NOT EXISTS(SELECT FROM pg_roles WHERE rolname='vip_fulfillment') THEN CREATE ROLE vip_fulfillment NOLOGIN; END IF;
END $$;
GRANT USAGE ON SCHEMA mu_plugins TO vip_fulfillment;
GRANT EXECUTE ON FUNCTION mu_plugins.redeem_vip(text,uuid,int) TO vip_fulfillment;

-- An upgrade during a paid period: the difference between the two tiers until the period ends.
-- Grants add together, so the extra grant lifts the running tier and expires with the period; passes
-- queued after it keep their own tier. The price (the difference for the days left) was checked by the
-- checkout, which also took period_end from the running pass.
CREATE OR REPLACE FUNCTION mu_plugins.upgrade_vip(payment text, owner_id uuid, purchased_tier int, from_tier int, period_end timestamptz)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE
 vip_attribute constant uuid := '195474d6-59a2-4033-9c30-8628ecc0097e';
 next_grant uuid := gen_random_uuid();
BEGIN
 IF purchased_tier IS NULL OR from_tier IS NULL OR from_tier NOT BETWEEN 1 AND 2 OR purchased_tier NOT BETWEEN from_tier+1 AND 3
   OR payment IS NULL OR payment='' OR period_end IS NULL THEN RAISE EXCEPTION 'Invalid VIP upgrade'; END IF;
 PERFORM 1 FROM data."Account" WHERE "Id"=owner_id FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'Unknown VIP account'; END IF;
 IF EXISTS (SELECT FROM mu_plugins.vip_payment WHERE session_id=payment) THEN RETURN; END IF;
 INSERT INTO mu_plugins.vip_payment VALUES (payment,owner_id,purchased_tier,next_grant,LEAST(now(),period_end),period_end);
 INSERT INTO data."AccountAttributeGrant" ("Id","AccountId","AttributeId","Value","ValidUntil")
 VALUES (next_grant,owner_id,vip_attribute,purchased_tier-from_tier,period_end);
END;
$$;
REVOKE ALL ON FUNCTION mu_plugins.upgrade_vip(text,uuid,int,int,timestamptz) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.upgrade_vip(text,uuid,int,int,timestamptz) TO vip_fulfillment;
COMMIT;
