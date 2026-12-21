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
SELECT count(*) FROM shop_changed;
COMMIT;
