-- MekkaMU WCoin shop (owner, 21 December 2026): the event transformation rings and the black, blue and gold Fenrir.
-- The Fenrir's colour is the product's item level (1 black, 2 blue, 3 gold), which the Fenrir delivery plugin reads.
-- Apply to both a new and a running installation; running it again changes nothing. Prints the number of changed
-- rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE shop_changed (n int) ON COMMIT DROP;
CREATE TEMP TABLE shop_offer (package int, name text, item_group int, item_number int, item_level int, product int, price_seq int, price int, days int) ON COMMIT DROP;
INSERT INTO shop_offer VALUES
 (270, 'Elite Skeleton Transformation Ring', 13, 39, 0, 300, 400, 100, 1),
 (270, 'Elite Skeleton Transformation Ring', 13, 39, 0, 300, 401, 500, 7),
 (270, 'Elite Skeleton Transformation Ring', 13, 39, 0, 300, 402, 1400, 30),
 (271, 'Jack O''lantern Transformation Ring', 13, 40, 0, 301, 403, 100, 1),
 (271, 'Jack O''lantern Transformation Ring', 13, 40, 0, 301, 404, 500, 7),
 (271, 'Jack O''lantern Transformation Ring', 13, 40, 0, 301, 405, 1400, 30),
 (272, 'Christmas Transformation Ring', 13, 41, 0, 302, 406, 100, 1),
 (272, 'Christmas Transformation Ring', 13, 41, 0, 302, 407, 500, 7),
 (272, 'Christmas Transformation Ring', 13, 41, 0, 302, 408, 1400, 30),
 (273, 'Snowman Transformation Ring', 13, 68, 0, 303, 409, 100, 1),
 (273, 'Snowman Transformation Ring', 13, 68, 0, 303, 410, 500, 7),
 (273, 'Snowman Transformation Ring', 13, 68, 0, 303, 411, 1400, 30),
 (274, 'Black Fenrir', 13, 37, 1, 304, 412, 1500, 7),
 (274, 'Black Fenrir', 13, 37, 1, 304, 413, 4500, 30),
 (275, 'Blue Fenrir', 13, 37, 2, 305, 414, 1500, 7),
 (275, 'Blue Fenrir', 13, 37, 2, 305, 415, 4500, 30),
 (276, 'Gold Fenrir', 13, 37, 3, 306, 416, 2500, 7),
 (276, 'Gold Fenrir', 13, 37, 3, 306, 417, 7500, 30);

WITH added AS (
 INSERT INTO config."CashShopPackage" ("Id","CashShopConfigurationId","PackageSequence","Name","Price","CoinType","IsForSale","IsGiftable","IsBundle")
 SELECT DISTINCT ON (o.package) md5('mekkamu/cash-shop/package/'||o.package||'/'||c."Id")::uuid, c."Id", o.package, o.name, o.price, 0, true, false, false
 FROM shop_offer o CROSS JOIN config."CashShopConfiguration" c
 ORDER BY o.package, o.price_seq
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM added;

WITH added AS (
 INSERT INTO config."CashShopProduct" ("Id","ItemDefinitionId","CashShopPackageId","ProductSequence","PriceSequence","Price","ItemLevel","Quantity","Duration")
 SELECT md5('mekkamu/cash-shop/product/'||o.price_seq||'/'||c."Id")::uuid, d."Id", md5('mekkamu/cash-shop/package/'||o.package||'/'||c."Id")::uuid,
   o.product, o.price_seq, o.price, o.item_level, 1, make_interval(days => o.days)
 FROM shop_offer o
 CROSS JOIN config."CashShopConfiguration" c
 JOIN config."GameConfiguration" g ON g."CashShopConfigurationId"=c."Id"
 JOIN config."ItemDefinition" d ON d."GameConfigurationId"=g."Id" AND d."Group"=o.item_group AND d."Number"=o.item_number
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM added;
-- The event rings give bonuses like the Panda and Skeleton rings (owner, 21 December 2026): Elite Skeleton +40 damage
-- and curse, defense +10%; Jack O'lantern +40 damage and curse, damage +10% as the Wizard's Ring; Christmas +30 damage and curse,
-- experience +10%; Snowman +30 damage and curse, maximum life +10%. The client shows the same lines (itemTooltip.ts).
CREATE TEMP TABLE ring_bonus (item_number int, attribute uuid, value real, aggregate int) ON COMMIT DROP;
INSERT INTO ring_bonus VALUES
 (39, 'bb6f0151-eab2-4a9d-bfe3-51e145f36c52', 40, 0), (39, '60868001-6a67-408c-bfdb-320670a9a682', 40, 0), (39, 'eb098c46-60d4-4ca6-bbd4-5b6270a1407b', 1.1, 1),
 (40, 'bb6f0151-eab2-4a9d-bfe3-51e145f36c52', 40, 0), (40, '60868001-6a67-408c-bfdb-320670a9a682', 40, 0),
 (40, '3e8d6a02-e973-4ae4-9df3-cddc3d3183b3', 1.1, 1), (40, '8a918ea2-893a-48b2-a684-3e71526ca71f', 1.1, 1),
 (40, '65583a02-ab94-4a17-9b79-86ecc82dc835', 1.1, 1), (40, '44b8236a-bf5b-4082-ba8b-5deda1458d33', 1.1, 1),
 (41, 'bb6f0151-eab2-4a9d-bfe3-51e145f36c52', 30, 0), (41, '60868001-6a67-408c-bfdb-320670a9a682', 30, 0), (41, '1ad454d4-bef9-416e-bc49-82a5b0277fc7', 1.1, 1),
 (68, 'bb6f0151-eab2-4a9d-bfe3-51e145f36c52', 30, 0), (68, '60868001-6a67-408c-bfdb-320670a9a682', 30, 0), (68, 'a6c39a5c-295f-415e-a314-5e9f9a748d27', 1.1, 1);
-- The Jack O'lantern gave +30 final damage for a while on 21 December 2026; the owner made it the Wizard's Ring's 10%.
WITH changed AS (
 DELETE FROM config."ItemBasePowerUpDefinition" pu USING config."ItemDefinition" d, config."AttributeDefinition" a
 WHERE d."Id"=pu."ItemDefinitionId" AND d."Group"=13 AND d."Number"=40 AND a."Id"=pu."TargetAttributeId" AND a."Designation" LIKE 'Late Damage Bonus%'
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM changed;

WITH changed AS (
 UPDATE config."ItemBasePowerUpDefinition" pu SET "BaseValue"=b.value, "AggregateType"=b.aggregate
 FROM ring_bonus b, config."ItemDefinition" d
 WHERE d."Id"=pu."ItemDefinitionId" AND d."Group"=13 AND d."Number"=b.item_number AND pu."TargetAttributeId"=b.attribute
   AND (pu."BaseValue", pu."AggregateType") IS DISTINCT FROM (b.value::real, b.aggregate)
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM changed;
WITH changed AS (
 INSERT INTO config."ItemBasePowerUpDefinition" ("Id","TargetAttributeId","ItemDefinitionId","BaseValue","AggregateType")
 SELECT md5('mekkamu/ring-bonus/'||b.item_number||'/'||b.attribute||'/'||d."Id")::uuid, b.attribute, d."Id", b.value, b.aggregate
 FROM ring_bonus b JOIN config."ItemDefinition" d ON d."Group"=13 AND d."Number"=b.item_number
 WHERE NOT EXISTS (SELECT FROM config."ItemBasePowerUpDefinition" pu WHERE pu."ItemDefinitionId"=d."Id" AND pu."TargetAttributeId"=b.attribute)
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM changed;
-- Prices of 21 December 2026 (owner): every item for a time comes for 1, 7, 15 and 30 days at a price per day: rings
-- 150, pets 250, the black and blue Fenrir 300 and the gold one 350 (the Fenrir only for 7, 15 and 30 days). The
-- Talisman of Luck costs 150, five of them 750.
CREATE TEMP TABLE shop_price (name text, per_day int, days int[]) ON COMMIT DROP;
INSERT INTO shop_price VALUES
 ('Panda Ring', 150, '{1,7,15,30}'), ('Skeleton Transformation Ring', 150, '{1,7,15,30}'), ('Wizard Ring', 150, '{1,7,15,30}'),
 ('Elite Skeleton Transformation Ring', 150, '{1,7,15,30}'), ('Jack O''lantern Transformation Ring', 150, '{1,7,15,30}'),
 ('Christmas Transformation Ring', 150, '{1,7,15,30}'), ('Snowman Transformation Ring', 150, '{1,7,15,30}'),
 ('Pet Panda', 250, '{1,7,15,30}'), ('Pet Skeleton', 250, '{1,7,15,30}'), ('Pet Unicorn', 250, '{1,7,15,30}'),
 ('Demon', 250, '{1,7,15,30}'), ('Spirit of Guardian', 250, '{1,7,15,30}'),
 ('Black Fenrir', 300, '{7,15,30}'), ('Blue Fenrir', 300, '{7,15,30}'), ('Gold Fenrir', 350, '{7,15,30}');
CREATE TEMP TABLE priced ON COMMIT DROP AS
SELECT p."Id" AS package, s.per_day, s.days FROM config."CashShopPackage" p JOIN shop_price s ON s.name=split_part(p."Name",'||',1);

WITH changed AS (
 DELETE FROM config."CashShopProduct" v USING priced r
 WHERE v."CashShopPackageId"=r.package AND NOT (extract(day FROM v."Duration")::int = ANY (r.days))
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM changed;
WITH changed AS (
 UPDATE config."CashShopProduct" v SET "Price"=r.per_day*extract(day FROM v."Duration")::int
 FROM priced r
 WHERE v."CashShopPackageId"=r.package AND v."Price"<>r.per_day*extract(day FROM v."Duration")::int
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM changed;
WITH missing AS (
 SELECT r.package, r.per_day, d AS days, t."ItemDefinitionId", t."ProductSequence", t."ItemLevel", t."Quantity"
 FROM priced r CROSS JOIN unnest(r.days) d
 CROSS JOIN LATERAL (SELECT * FROM config."CashShopProduct" v WHERE v."CashShopPackageId"=r.package ORDER BY v."PriceSequence" LIMIT 1) t
 WHERE NOT EXISTS (SELECT FROM config."CashShopProduct" v WHERE v."CashShopPackageId"=r.package AND extract(day FROM v."Duration")::int=d)
), added AS (
 INSERT INTO config."CashShopProduct" ("Id","ItemDefinitionId","CashShopPackageId","ProductSequence","PriceSequence","Price","ItemLevel","Quantity","Duration")
 SELECT md5('mekkamu/cash-shop/price/'||m.package||'/'||m.days)::uuid, m."ItemDefinitionId", m.package, m."ProductSequence",
   (SELECT max("PriceSequence") FROM config."CashShopProduct") + row_number() OVER (ORDER BY m.package, m.days),
   m.per_day*m.days, m."ItemLevel", m."Quantity", make_interval(days => m.days)
 FROM missing m
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM added;
WITH changed AS (
 UPDATE config."CashShopPackage" p SET "Price"=r.per_day*(SELECT min(x) FROM unnest(r.days) x)
 FROM priced r WHERE p."Id"=r.package AND p."Price"<>r.per_day*(SELECT min(x) FROM unnest(r.days) x)
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM changed;
WITH changed AS (
 UPDATE config."CashShopProduct" v SET "Price"=150*v."Quantity"
 FROM config."CashShopPackage" p
 WHERE p."Id"=v."CashShopPackageId" AND split_part(p."Name",'||',1)='Talisman of Luck' AND v."Price"<>150*v."Quantity"
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM changed;
WITH changed AS (
 UPDATE config."CashShopPackage" p SET "Price"=150
 WHERE split_part(p."Name",'||',1)='Talisman of Luck' AND p."Price"<>150
 RETURNING 1
) INSERT INTO shop_changed SELECT * FROM changed;
SELECT count(*) FROM shop_changed;
COMMIT;
