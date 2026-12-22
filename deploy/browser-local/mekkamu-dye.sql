-- Dyes for wings and capes (owner, 21 December 2026): a colour bought in the WCoin shop for 3,000 is the account's
-- for good; each character picks, in the wardrobe, the colour of its wings and of its cape. The shop sells one Dye
-- item (14/250) whose product item level is the colour (1 red, 2 blue, 3 gold, 4 purple, 5 green, 6 pink, 7 white);
-- the dye delivery plugin unlocks it. Apply to both a new and a running installation; running it again changes
-- nothing. Prints the number of changed rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE dye_changed (n int) ON COMMIT DROP;

CREATE TABLE IF NOT EXISTS mu_plugins.dye_owned (
 account_id uuid NOT NULL REFERENCES data."Account"("Id") ON DELETE CASCADE,
 dye smallint NOT NULL CHECK (dye BETWEEN 1 AND 8),
 bought_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY (account_id, dye));
CREATE TABLE IF NOT EXISTS mu_plugins.dye_choice (
 character_id uuid PRIMARY KEY REFERENCES data."Character"("Id") ON DELETE CASCADE,
 wing smallint NOT NULL DEFAULT 0 CHECK (wing BETWEEN 0 AND 8),
 cape smallint NOT NULL DEFAULT 0 CHECK (cape BETWEEN 0 AND 8));
GRANT SELECT, INSERT, UPDATE, DELETE ON mu_plugins.dye_owned, mu_plugins.dye_choice TO guild;
-- Black is colour 8 (owner, 21 December 2026): tables made with 1..7 take it.
ALTER TABLE mu_plugins.dye_owned DROP CONSTRAINT IF EXISTS dye_owned_dye_check, ADD CONSTRAINT dye_owned_dye_check CHECK (dye BETWEEN 1 AND 8);
ALTER TABLE mu_plugins.dye_choice DROP CONSTRAINT IF EXISTS dye_choice_wing_check, ADD CONSTRAINT dye_choice_wing_check CHECK (wing BETWEEN 0 AND 8);
ALTER TABLE mu_plugins.dye_choice DROP CONSTRAINT IF EXISTS dye_choice_cape_check, ADD CONSTRAINT dye_choice_cape_check CHECK (cape BETWEEN 0 AND 8);
-- The armour's colour (owner, 21 December 2026): the same colours the account bought, picked apart from the wings.
ALTER TABLE mu_plugins.dye_choice ADD COLUMN IF NOT EXISTS armor smallint NOT NULL DEFAULT 0;
ALTER TABLE mu_plugins.dye_choice DROP CONSTRAINT IF EXISTS dye_choice_armor_check, ADD CONSTRAINT dye_choice_armor_check CHECK (armor BETWEEN 0 AND 8);
-- The weapons, shields and books have their own choice too (owner, 22 December 2026).
ALTER TABLE mu_plugins.dye_choice ADD COLUMN IF NOT EXISTS weapon smallint NOT NULL DEFAULT 0;
ALTER TABLE mu_plugins.dye_choice DROP CONSTRAINT IF EXISTS dye_choice_weapon_check, ADD CONSTRAINT dye_choice_weapon_check CHECK (weapon BETWEEN 0 AND 8);

-- The Dye item, a copy of the Talisman of Luck's definition (14/53) under its own number and name.
DO $$
DECLARE cols text; vals text;
BEGIN
 IF EXISTS (SELECT FROM config."ItemDefinition" WHERE "Group"=14 AND "Number"=250) THEN RETURN; END IF;
 SELECT string_agg(format('%I', column_name), ',' ORDER BY ordinal_position),
        string_agg(CASE column_name
            WHEN 'Id' THEN 'md5(''mekkamu/dye/item/''||d."GameConfigurationId")::uuid'
            WHEN 'Number' THEN '250'
            WHEN 'Name' THEN '''Dye'''
            WHEN 'DropsFromMonsters' THEN 'false'
            WHEN 'IsTradable' THEN 'false'
            WHEN 'IsPersonalStoreSellable' THEN 'false'
            WHEN 'IsSellableToNpc' THEN 'false'
            ELSE format('d.%I', column_name) END, ',' ORDER BY ordinal_position)
   INTO cols, vals
 FROM information_schema.columns WHERE table_schema='config' AND table_name='ItemDefinition';
 EXECUTE format('INSERT INTO config."ItemDefinition" (%s) SELECT %s FROM config."ItemDefinition" d WHERE d."Group"=14 AND d."Number"=53', cols, vals);
 INSERT INTO dye_changed VALUES (1);
END $$;

CREATE TEMP TABLE dye_offer (package int, name text, dye int, product int, price_seq int) ON COMMIT DROP;
INSERT INTO dye_offer VALUES
 (280, 'Red Dye', 1, 310, 600), (281, 'Blue Dye', 2, 311, 601), (282, 'Gold Dye', 3, 312, 602),
 (284, 'Green Dye', 5, 314, 604), (285, 'Pink Dye', 6, 315, 605),
 (286, 'White Dye', 7, 316, 606), (287, 'Black Dye', 8, 317, 607);
WITH added AS (
 INSERT INTO config."CashShopPackage" ("Id","CashShopConfigurationId","PackageSequence","Name","Price","CoinType","IsForSale","IsGiftable","IsBundle")
 SELECT md5('mekkamu/cash-shop/package/'||o.package||'/'||c."Id")::uuid, c."Id", o.package, o.name, 3000, 0, true, false, false
 FROM dye_offer o CROSS JOIN config."CashShopConfiguration" c
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO dye_changed SELECT * FROM added;
WITH added AS (
 INSERT INTO config."CashShopProduct" ("Id","ItemDefinitionId","CashShopPackageId","ProductSequence","PriceSequence","Price","ItemLevel","Quantity","Duration")
 SELECT md5('mekkamu/cash-shop/product/'||o.price_seq||'/'||c."Id")::uuid, d."Id", md5('mekkamu/cash-shop/package/'||o.package||'/'||c."Id")::uuid,
   o.product, o.price_seq, 3000, o.dye, 1, interval '0'
 FROM dye_offer o
 CROSS JOIN config."CashShopConfiguration" c
 JOIN config."GameConfiguration" g ON g."CashShopConfigurationId"=c."Id"
 JOIN config."ItemDefinition" d ON d."GameConfigurationId"=g."Id" AND d."Group"=14 AND d."Number"=250
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO dye_changed SELECT * FROM added;
-- Purple looked like pink: it isn't sold (owner, 21 December 2026).
WITH removed AS (
 UPDATE config."CashShopPackage" SET "IsForSale"=false WHERE "PackageSequence"=283 AND "Name"='Purple Dye' AND "IsForSale"
 RETURNING 1
) INSERT INTO dye_changed SELECT * FROM removed;
SELECT count(*) FROM dye_changed;
COMMIT;
