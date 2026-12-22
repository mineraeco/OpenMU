-- Item and cash shop corrections. Apply to both a new and a running MekkaMU installation.
-- Prints the number of changed rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE mekka_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';
CREATE TEMP TABLE changed_items (n int) ON COMMIT DROP;

-- The client's ItemSetType.bmd puts Karis in the first slot of the Spirit helm and boots.
-- With slot 2 the client found no set and dropped the set name and options.
WITH changed AS (
 UPDATE config."ItemOfItemSet" i SET "AncientSetDiscriminator"=1
 FROM config."ItemSetGroup" g, config."ItemDefinition" d
 WHERE g."Id"=i."ItemSetGroupId" AND d."Id"=i."ItemDefinitionId"
   AND d."GameConfigurationId" IN (SELECT id FROM mekka_config)
   AND split_part(g."Name",'|',1)='Karis' AND d."Group" IN (7,11) AND d."Number"=13
   AND i."AncientSetDiscriminator"=2
 RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;

-- Talisman of Chaos Assembly for 3,000 WCoin C. An existing package of the talisman keeps its number.
-- Otherwise it gets 262: 261 is the Magic Backpack in the client's shop script, 262 is unused there.
CREATE TEMP TABLE chaos_assembly ON COMMIT DROP AS
SELECT d."Id" AS item, g."CashShopConfigurationId" AS shop
FROM config."ItemDefinition" d JOIN config."GameConfiguration" g ON g."Id"=d."GameConfigurationId"
WHERE d."GameConfigurationId" IN (SELECT id FROM mekka_config) AND d."Group"=14 AND d."Number"=96
  AND g."CashShopConfigurationId" IS NOT NULL;

WITH added AS (
 INSERT INTO config."CashShopPackage" ("Id","CashShopConfigurationId","PackageSequence","Name","Price","CoinType","IsForSale","IsGiftable","IsBundle")
 SELECT md5('mekkamu/cash-shop/chaos-assembly')::uuid, a.shop, 262, 'Talisman of Chaos Assembly', 3000, 0, true, false, false
 FROM chaos_assembly a
 WHERE NOT EXISTS (SELECT FROM config."CashShopProduct" v JOIN config."CashShopPackage" p ON p."Id"=v."CashShopPackageId"
                   WHERE v."ItemDefinitionId"=a.item AND p."CashShopConfigurationId"=a.shop)
   AND NOT EXISTS (SELECT FROM config."CashShopPackage" p WHERE p."CashShopConfigurationId"=a.shop AND p."PackageSequence"=262)
 RETURNING "Id"
), product AS (
 INSERT INTO config."CashShopProduct" ("Id","ItemDefinitionId","CashShopPackageId","ProductSequence","PriceSequence","Price","ItemLevel","Quantity","Duration")
 SELECT md5('mekkamu/cash-shop/chaos-assembly/product')::uuid, a.item, added."Id", 35, 57, 3000, 0, 1, interval '0'
 FROM added CROSS JOIN chaos_assembly a
 RETURNING 1
) INSERT INTO changed_items SELECT 1 FROM added UNION ALL SELECT * FROM product;

-- A package created as 261 in the admin panel takes the Magic Backpack's number in the client's
-- shop script. It moves to the numbers a fresh installation uses.
WITH changed AS (
 UPDATE config."CashShopPackage" p SET "PackageSequence"=262
 FROM config."CashShopProduct" v, chaos_assembly a
 WHERE p."Id"=v."CashShopPackageId" AND p."CashShopConfigurationId"=a.shop AND v."ItemDefinitionId"=a.item
   AND p."PackageSequence"=261
   AND NOT EXISTS (SELECT FROM config."CashShopPackage" o WHERE o."CashShopConfigurationId"=a.shop AND o."PackageSequence"=262)
 RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;
WITH changed AS (
 UPDATE config."CashShopProduct" v SET "ProductSequence"=35, "PriceSequence"=57
 FROM config."CashShopPackage" p, chaos_assembly a
 WHERE p."Id"=v."CashShopPackageId" AND p."CashShopConfigurationId"=a.shop AND v."ItemDefinitionId"=a.item
   AND p."PackageSequence"=262 AND (v."ProductSequence", v."PriceSequence") <> (35, 57)
   AND NOT EXISTS (SELECT FROM config."CashShopProduct" o JOIN config."CashShopPackage" q ON q."Id"=o."CashShopPackageId"
                   WHERE q."CashShopConfigurationId"=a.shop AND o."Id"<>v."Id"
                     AND (o."ProductSequence"=35 OR o."PriceSequence"=57))
 RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;

WITH changed AS (
 UPDATE config."CashShopProduct" v SET "Price"=3000, "Quantity"=1, "Duration"=interval '0'
 FROM config."CashShopPackage" p, chaos_assembly a
 WHERE p."Id"=v."CashShopPackageId" AND p."CashShopConfigurationId"=a.shop AND v."ItemDefinitionId"=a.item
   AND (v."Price"<>3000 OR v."Quantity"<>1 OR v."Duration"<>interval '0')
 RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;
WITH changed AS (
 UPDATE config."CashShopPackage" p SET "IsForSale"=true, "CoinType"=0, "Price"=3000
 FROM config."CashShopProduct" v, chaos_assembly a
 WHERE p."Id"=v."CashShopPackageId" AND p."CashShopConfigurationId"=a.shop AND v."ItemDefinitionId"=a.item
   AND NOT p."IsBundle" AND (NOT p."IsForSale" OR p."CoinType"<>0 OR p."Price"<>3000)
 RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;

-- The Gateway Machine of Kanturu Relics faces SouthEast (4), square with the walls of its passage.
-- South (3) turned it 45 degrees.
WITH changed AS (
 UPDATE config."MonsterSpawnArea" s SET "Direction"=4
 FROM config."MonsterDefinition" npc, config."GameMapDefinition" m
 WHERE npc."Id"=s."MonsterDefinitionId" AND m."Id"=s."GameMapId"
   AND npc."GameConfigurationId" IN (SELECT id FROM mekka_config) AND npc."Number"=367
   AND s."X1"=141 AND s."Y1"=191 AND s."Direction"<>4
 RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;

-- The Crystal of Destruction needs the 'Gain Hero Status' quest (Marlon) besides level 220, as in OpenMU's data.
-- alpha-1.4.2 removed that requirement by mistake; this puts the original row back.
WITH changed AS (
 INSERT INTO config."AttributeRequirement" ("Id","AttributeId","ItemDefinitionId","MinimumValue")
 SELECT '102da201-0000-7bd6-37c9-c1b407e0dd4f', a."Id", d."Id", 1
 FROM config."ItemDefinition" d JOIN config."AttributeDefinition" a ON a."GameConfigurationId"=d."GameConfigurationId"
 WHERE d."GameConfigurationId" IN (SELECT id FROM mekka_config) AND d."Group"=12 AND d."Number"=44
   AND a."Id"='4a847231-171b-4fe2-a203-009cb4a26227'
   AND NOT EXISTS (SELECT FROM config."AttributeRequirement" r WHERE r."ItemDefinitionId"=d."Id" AND r."AttributeId"=a."Id")
 RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;

-- Packed jewels go up to 50 (+4): Lahap packs 40 and 50 too.
WITH changed AS (
 UPDATE config."ItemDefinition" SET "MaximumItemLevel"=4
 WHERE "GameConfigurationId" IN (SELECT id FROM mekka_config) AND "Group"=12 AND "Number" IN (30,31,136,137,138,139,140,141,142,143,144)
   AND "MaximumItemLevel"<>4
 RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;

-- The Billion Coin (14/170): 1,000,000,000 zen at Lumen the Barmaid, sold back to any NPC for 990,000,000
-- (ItemPriceCalculator). It carries zen past the purse, so it trades, goes to the market and packs at
-- Lahap like a jewel (jewel mix 10, the Packed Billion Coin 12/144, 10 to 50). Nothing drops it.
WITH price AS (
 INSERT INTO config."ItemPriceDefinition" ("Id","GameConfigurationId","Name","BasePriceFormula","QuantityScaling","Modifiers","SellingPriceRounding")
 SELECT md5('mekkamu/billion-coin/price/'||c.id)::uuid, c.id, 'Billion Coin', '1000000000', 0, 0, 0 FROM mekka_config c
 ON CONFLICT ("Id") DO NOTHING RETURNING 1
), coin AS (
 INSERT INTO config."ItemDefinition" ("Id","GameConfigurationId","Group","Number","Name","Width","Height","DropsFromMonsters","IsAmmunition","IsBoundToCharacter","DropLevel","MaximumItemLevel","Durability","Value","MaximumSockets","PriceDefinitionId")
 SELECT md5('mekkamu/billion-coin/'||c.id)::uuid, c.id, 14, 170, 'Billion Coin', 1, 1, false, false, false, 0, 0, 1, 0, 0, md5('mekkamu/billion-coin/price/'||c.id)::uuid
 FROM mekka_config c
 WHERE NOT EXISTS (SELECT FROM config."ItemDefinition" d WHERE d."GameConfigurationId"=c.id AND d."Group"=14 AND d."Number"=170)
 ON CONFLICT ("Id") DO NOTHING RETURNING 1
), packed AS (
 INSERT INTO config."ItemDefinition" ("Id","GameConfigurationId","Group","Number","Name","Width","Height","DropsFromMonsters","IsAmmunition","IsBoundToCharacter","DropLevel","MaximumItemLevel","Durability","Value","MaximumSockets","IsSellableToNpc")
 SELECT md5('mekkamu/billion-coin/packed/'||c.id)::uuid, c.id, 12, 144, 'Billion Coin Bundle', 1, 1, false, false, false, 0, 4, 1, 0, 0, false
 FROM mekka_config c
 WHERE NOT EXISTS (SELECT FROM config."ItemDefinition" d WHERE d."GameConfigurationId"=c.id AND d."Group"=12 AND d."Number"=144)
 ON CONFLICT ("Id") DO NOTHING RETURNING 1
) INSERT INTO changed_items SELECT * FROM price UNION ALL SELECT * FROM coin UNION ALL SELECT * FROM packed;

WITH changed AS (
 INSERT INTO config."JewelMix" ("Id","GameConfigurationId","Number","SingleJewelId","MixedJewelId")
 SELECT md5('mekkamu/billion-coin/mix/'||c.id)::uuid, c.id, 10, s."Id", m."Id"
 FROM mekka_config c
 JOIN config."ItemDefinition" s ON s."GameConfigurationId"=c.id AND s."Group"=14 AND s."Number"=170
 JOIN config."ItemDefinition" m ON m."GameConfigurationId"=c.id AND m."Group"=12 AND m."Number"=144
 WHERE NOT EXISTS (SELECT FROM config."JewelMix" j WHERE j."GameConfigurationId"=c.id AND j."Number"=10)
 ON CONFLICT ("Id") DO NOTHING RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;

-- Lumen the Barmaid (255) sells it in slot 82, next to the Gemstone and the Jewel of Guardian (mekkamu-world.sql).
WITH changed AS (
 INSERT INTO data."Item" ("Id","ItemStorageId","DefinitionId","ItemSlot","Durability","Level","HasSkill","SocketCount")
 SELECT md5(concat_ws('/', 'mekkamu/lumen-store', npc."Id", 82))::uuid, npc."MerchantStoreId", d."Id", 82, 1, 0, false, 0
 FROM config."MonsterDefinition" npc
 JOIN config."ItemDefinition" d ON d."GameConfigurationId"=npc."GameConfigurationId" AND d."Group"=14 AND d."Number"=170
 WHERE npc."Number"=255 AND npc."GameConfigurationId" IN (SELECT id FROM mekka_config) AND npc."MerchantStoreId" IS NOT NULL
   AND NOT EXISTS (SELECT 1 FROM data."Item" i WHERE i."ItemStorageId"=npc."MerchantStoreId" AND i."ItemSlot"=82)
 ON CONFLICT ("Id") DO NOTHING RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;

-- 22 December 2026 (owner): talismans are grouped at Lahap and in the vault. The Talisman of Chaos Assembly stacks to
-- 10 like the Talisman of Luck; a crafting takes one piece of the stack (BaseItemCraftingHandler).
WITH changed AS (
 UPDATE config."ItemDefinition" SET "Durability"=10
 WHERE "GameConfigurationId" IN (SELECT id FROM mekka_config) AND "Group"=14 AND "Number"=96 AND "Durability"<>10
 RETURNING 1
) INSERT INTO changed_items SELECT * FROM changed;

SELECT count(*) FROM changed_items;
COMMIT;
