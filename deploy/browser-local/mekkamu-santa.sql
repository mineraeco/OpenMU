-- Santa Village of MekkaMU: Santa Claus (NPC 465) next to the Snowman, and his daily WCoin gift for each account.
-- The Little Santas' buffs and the gift itself are in the Santa Village plugin. Prints the number of changed
-- configuration rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE mekka_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';
CREATE TEMP TABLE changed_santa (n int) ON COMMIT DROP;

WITH changed AS (
 INSERT INTO config."MonsterDefinition" ("Id","GameConfigurationId","Number","Designation","MoveRange","AttackRange","ViewRange","MoveDelay","AttackDelay","RespawnDelay",
   "Attribute","NumberOfMaximumItemDrops","NpcWindow","ObjectKind","IntroducedIn","IsActive","DropsNoZen")
 SELECT md5('mekkamu/santa/claus/'||c.id)::uuid, c.id, 465, 'Santa Claus||pt=Papai Noel||es=Papá Noel', 0, 0, 0, interval '0', interval '0', interval '0', 0, 0, 0,
   (SELECT "ObjectKind" FROM config."MonsterDefinition" WHERE "GameConfigurationId"=c.id AND "Number"=467), 0, true, false
 FROM mekka_config c
 WHERE NOT EXISTS (SELECT FROM config."MonsterDefinition" m WHERE m."GameConfigurationId"=c.id AND m."Number"=465)
 RETURNING 1
) INSERT INTO changed_santa SELECT * FROM changed;

WITH changed AS (
 INSERT INTO config."MonsterSpawnArea" AS spawn ("Id","GameMapId","MonsterDefinitionId","X1","Y1","X2","Y2","Direction","Quantity","SpawnTrigger","WaveNumber")
 SELECT md5('mekkamu/santa/claus-spawn/'||c.id)::uuid, village."Id", santa."Id", 213, 25, 213, 25, 2, 1, 0, 0
 FROM mekka_config c
 JOIN config."GameMapDefinition" village ON village."GameConfigurationId"=c.id AND village."Number"=62 AND village."Discriminator"=0
 JOIN config."MonsterDefinition" santa ON santa."GameConfigurationId"=c.id AND santa."Number"=465
 ON CONFLICT ("Id") DO UPDATE SET ("X1","Y1","X2","Y2","Direction")=(excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 WHERE (spawn."X1",spawn."Y1",spawn."X2",spawn."Y2",spawn."Direction") IS DISTINCT FROM (excluded."X1",excluded."Y1",excluded."X2",excluded."Y2",excluded."Direction")
 RETURNING 1
) INSERT INTO changed_santa SELECT * FROM changed;

-- One gift per account and day of Sao Paulo.
CREATE TABLE IF NOT EXISTS mu_plugins.santa_gift (
 account_id uuid NOT NULL REFERENCES data."Account"("Id") ON DELETE CASCADE, day date NOT NULL,
 wcoin integer NOT NULL, given_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY (account_id, day));

-- Gives today's gift and returns its WCoin, or 0 when the account already got it today.
CREATE OR REPLACE FUNCTION mu_plugins.santa_gift(owner_id uuid, coins integer)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE today date := (now() AT TIME ZONE 'America/Sao_Paulo')::date;
BEGIN
 INSERT INTO mu_plugins.santa_gift (account_id, day, wcoin) VALUES (owner_id, today, coins) ON CONFLICT DO NOTHING;
 IF NOT FOUND THEN RETURN 0; END IF;
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
 VALUES (gen_random_uuid(), owner_id, 0, coins, now(), 'Santa Claus daily gift', 'santa/'||owner_id||'/'||today);
 RETURN coins;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.santa_gift(uuid,integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.santa_gift(uuid,integer) TO guild;

SELECT count(*) FROM changed_santa;
COMMIT;
