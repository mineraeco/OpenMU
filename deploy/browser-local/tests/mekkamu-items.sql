-- Run after mekkamu-items.sql. A second run of it must print 0.
DO $test$
DECLARE
    wrong int;
BEGIN
    SELECT count(*) INTO wrong FROM config."ItemOfItemSet" i
    JOIN config."ItemSetGroup" g ON g."Id" = i."ItemSetGroupId"
    JOIN config."ItemDefinition" d ON d."Id" = i."ItemDefinitionId"
    WHERE split_part(g."Name", '|', 1) = 'Karis'
      AND ((d."Group", d."Number", i."AncientSetDiscriminator") NOT IN ((7,13,1), (11,13,1), (9,13,2)));
    IF wrong > 0 THEN RAISE EXCEPTION 'Karis pieces use the wrong set slot: %', wrong; END IF;

    PERFORM 1 FROM config."CashShopPackage" p
    JOIN config."CashShopProduct" v ON v."CashShopPackageId" = p."Id"
    JOIN config."ItemDefinition" d ON d."Id" = v."ItemDefinitionId"
    WHERE d."Group" = 14 AND d."Number" = 96 AND p."IsForSale" AND p."CoinType" = 0 AND v."Price" = 3000;
    IF NOT FOUND THEN RAISE EXCEPTION 'The Talisman of Chaos Assembly is not for sale for 3000 WCoin C'; END IF;

    PERFORM 1 FROM config."MonsterSpawnArea" s
    JOIN config."MonsterDefinition" npc ON npc."Id" = s."MonsterDefinitionId"
    WHERE npc."Number" = 367 AND s."X1" = 141 AND s."Y1" = 191 AND s."Direction" = 4;
    IF NOT FOUND THEN RAISE EXCEPTION 'The Gateway Machine does not face SouthEast'; END IF;
END
$test$;
