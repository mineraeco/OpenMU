-- MekkaMU adjustments of 19 December 2026 (owner): stronger Vulcanus monsters, the Doppelganger monsters at level 200,
-- cash shop purchases straight into the inventory, and attack speed of items and buffs above the limit of the points.
-- Apply to both a new and a running installation. Prints the number of changed configuration rows; the game server
-- must restart when it is not 0. A second run changes nothing.
BEGIN;
CREATE TEMP TABLE adj_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';
CREATE TEMP TABLE adj_changed (n int) ON COMMIT DROP;

-- Vulcanus (63): its monsters (480-491) got 60 levels in alpha-1.4.13 but kept their strength. Health, defense,
-- damage, attack rate and defense rate are 4 times the Season 6 values now. The values are written out, so a
-- second run doesn't raise them again.
WITH wanted(number, attribute, value) AS (
 VALUES (480,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,3000), (480,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,800), (480,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,680), (480,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,80000),
   (480,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1380), (480,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,1200), (481,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,4760), (481,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,840),
   (481,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,3280), (481,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,2000000), (481,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,3800), (481,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,3400),
   (482,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,3120), (482,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,880), (482,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,800), (482,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,92000),
   (482,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1440), (482,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,1280), (483,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,4840), (483,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,920),
   (483,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,3300), (483,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,2052000), (483,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,3840), (483,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,3440),
   (484,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,3240), (484,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,1080), (484,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,920), (484,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,108000),
   (484,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1480), (484,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,1340), (485,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,4920), (485,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,1120),
   (485,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,3320), (485,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,2080000), (485,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,3880), (485,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,3480),
   (486,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,3600), (486,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,1900), (486,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,1200), (486,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,148000),
   (486,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,2400), (486,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,2200), (487,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,3800), (487,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,1960),
   (487,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,1300), (487,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,160000), (487,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,2480), (487,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,2280),
   (488,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,5000), (488,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,2000), (488,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,3340), (488,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,2092000),
   (488,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,3920), (488,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,3520), (489,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,3880), (489,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,2080),
   (489,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,1320), (489,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,200000), (489,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,2600), (489,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,2400),
   (490,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,4000), (490,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,2140), (490,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,1360), (490,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,220000),
   (490,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,2720), (490,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,2520), (491,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,5080), (491,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,2180),
   (491,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,3360), (491,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,2120000), (491,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,3960), (491,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,3560)
), changed AS (
 UPDATE config."MonsterAttribute" a SET "Value"=w.value
 FROM wanted w, adj_config c, config."MonsterDefinition" m
 WHERE m."GameConfigurationId"=c.id AND m."Number"=w.number AND a."MonsterDefinitionId"=m."Id"
   AND a."AttributeDefinitionId"=w.attribute AND a."Value" IS DISTINCT FROM w.value::real
 RETURNING 1
) INSERT INTO adj_changed SELECT * FROM changed;

-- Doppelganger (529-539, not the chests): every monster is level 200, and its health, defense, damage, attack rate
-- and defense rate grow by the same factor as its level (200 / its Season 6 level, 10 to 14 times). The event still
-- multiplies health, damage and defense by the party's level and size and the difficulty of 3; only the level
-- multiplier is 1 now, so the monsters stay at level 200.
WITH wanted(number, attribute, value) AS (
 VALUES (529,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,20000), (529,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,830), (529,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,15000), (529,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200),
   (529,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,28000), (529,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1350), (529,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,1250), (530,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,11111),
   (530,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,811), (530,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,11111), (530,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200), (530,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,25556),
   (530,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1333), (530,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,1222), (531,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,8421), (531,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,632),
   (531,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,10526), (531,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200), (531,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,15789), (531,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,947),
   (531,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,895), (532,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,10000), (532,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,688), (532,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,11250),
   (532,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200), (532,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,12500), (532,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1000), (532,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,938),
   (533,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,13333), (533,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,600), (533,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,12000), (533,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200),
   (533,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,8000), (533,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1133), (533,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,1067), (534,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,10000),
   (534,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,429), (534,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,7143), (534,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200), (534,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,7143),
   (534,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1000), (534,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,929), (535,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,10000), (535,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,429),
   (535,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,7143), (535,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200), (535,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,7143), (535,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1000),
   (535,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,929), (536,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,10000), (536,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,429), (536,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,7143),
   (536,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200), (536,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,7143), (536,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1000), (536,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,929),
   (537,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,10000), (537,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,429), (537,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,7143), (537,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200),
   (537,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,7143), (537,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1000), (537,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,929), (538,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,10588),
   (538,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,647), (538,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,9412), (538,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200), (538,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,10588),
   (538,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1059), (538,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,1000), (539,'1129442a-e1c7-4240-8866-b781c2838c25'::uuid,7143), (539,'eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid,429),
   (539,'c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid,4286), (539,'560931ad-0901-4342-b7f4-fd2e2fcc0563'::uuid,200), (539,'a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid,7143), (539,'8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid,1000),
   (539,'3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid,929)
), changed AS (
 UPDATE config."MonsterAttribute" a SET "Value"=w.value
 FROM wanted w, adj_config c, config."MonsterDefinition" m
 WHERE m."GameConfigurationId"=c.id AND m."Number"=w.number AND a."MonsterDefinitionId"=m."Id"
   AND a."AttributeDefinitionId"=w.attribute AND a."Value" IS DISTINCT FROM w.value::real
 RETURNING 1
) INSERT INTO adj_changed SELECT * FROM changed;

WITH changed AS (
 UPDATE config."PlugInConfiguration" p SET "CustomConfiguration" = regexp_replace(p."CustomConfiguration",
   '("LevelMultipliers":\s*\{\s*"\$id":\s*"[^"]*",\s*"\$values":\s*\[)[^\]]*\]', '\1 1 ]', 'g')
 FROM adj_config c
 WHERE p."GameConfigurationId"=c.id AND p."TypeId"='a4c7e2d9-3b5f-4e81-9c06-7d1f2b8e5a43'
   AND p."CustomConfiguration" ~ '"LevelMultipliers":\s*\{\s*"\$id":\s*"[^"]*",\s*"\$values":\s*\[(?!\s*1\s*\])'
 RETURNING 1
) INSERT INTO adj_changed SELECT * FROM changed;

-- Cash shop: what a character buys for himself goes straight into its inventory (DeliverPurchasesDirectly of the
-- cash shop feature). A purchase whose items don't fit is refused. Gifts still wait in the storage.
WITH changed AS (
 UPDATE config."PlugInConfiguration" p SET "CustomConfiguration" =
   regexp_replace(regexp_replace(p."CustomConfiguration", ',\s*"DeliverPurchasesDirectly":\s*(true|false)', ''),
     '("MaximumStorageItems":\s*[0-9]+)', '\1, "DeliverPurchasesDirectly": true')
 FROM adj_config c
 WHERE p."GameConfigurationId"=c.id AND p."TypeId"='8f5e4988-db22-4313-bdbd-09a680ad92f8'
   AND p."CustomConfiguration" !~ '"DeliverPurchasesDirectly":\s*true'
 RETURNING 1
) INSERT INTO adj_changed SELECT * FROM changed;

-- Attack speed: the limit of 400 (attack-speed.sql) now holds only for the speed of the agility points. Items
-- (weapons, excellent options, pets) and buffs add on top of it, up to 1000. The agility part of each class moves to
-- the new attributes "Attack Speed by Agility" and "Magic Speed by Agility", which add to the totals.
WITH added AS (
 INSERT INTO config."AttributeDefinition" AS d ("Id","GameConfigurationId","Designation","Description","MaximumValue")
 SELECT v.id, c.id, v.name, v.description, 400 FROM adj_config c, (VALUES
   ('a5d0c3e1-7b2f-4c19-9e64-1f0d8a3b5c71'::uuid, 'Attack Speed by Agility', 'The attack speed of the agility points, up to 400. Items and buffs add to it.'),
   ('b6e1d4f2-8c3a-4d2a-8f75-2a1e9b4c6d82'::uuid, 'Magic Speed by Agility', 'The magic speed of the agility points, up to 400. Items and buffs add to it.')
 ) AS v(id, name, description)
 ON CONFLICT ("Id") DO UPDATE SET "MaximumValue"=excluded."MaximumValue" WHERE d."MaximumValue" IS DISTINCT FROM excluded."MaximumValue"
 RETURNING 1
) INSERT INTO adj_changed SELECT * FROM added;

WITH moved AS (
 UPDATE config."AttributeRelationship" r
 SET "TargetAttributeId" = CASE r."TargetAttributeId" WHEN 'bacc1115-1e8b-4e62-b952-8f8ddb58a949' THEN 'a5d0c3e1-7b2f-4c19-9e64-1f0d8a3b5c71'::uuid
                                                      ELSE 'b6e1d4f2-8c3a-4d2a-8f75-2a1e9b4c6d82'::uuid END
 FROM config."AttributeDefinition" agility, adj_config c
 WHERE agility."Id"=r."InputAttributeId" AND agility."GameConfigurationId"=c.id AND agility."Designation"='Total Agility'
   AND r."CharacterClassId" IS NOT NULL
   AND r."TargetAttributeId" IN ('bacc1115-1e8b-4e62-b952-8f8ddb58a949', 'ae32aa45-9c18-43b3-9f7b-648fd7f4b0ad')
 RETURNING 1
) INSERT INTO adj_changed SELECT * FROM moved;

WITH added AS (
 INSERT INTO config."AttributeRelationship" ("Id","TargetAttributeId","InputAttributeId","CharacterClassId","InputOperator","InputOperand","AggregateType")
 SELECT md5('mekkamu/speed-by-agility/'||cls."Id"||'/'||v.target)::uuid, v.target, v.input, cls."Id", 0, 1, 0
 FROM config."CharacterClass" cls JOIN adj_config c ON c.id=cls."GameConfigurationId",
   (VALUES ('bacc1115-1e8b-4e62-b952-8f8ddb58a949'::uuid, 'a5d0c3e1-7b2f-4c19-9e64-1f0d8a3b5c71'::uuid),
           ('ae32aa45-9c18-43b3-9f7b-648fd7f4b0ad'::uuid, 'b6e1d4f2-8c3a-4d2a-8f75-2a1e9b4c6d82'::uuid)) AS v(target, input)
 WHERE EXISTS (SELECT 1 FROM config."AttributeRelationship" r WHERE r."CharacterClassId"=cls."Id" AND r."TargetAttributeId"=v.input)
 ON CONFLICT ("Id") DO NOTHING
 RETURNING 1
) INSERT INTO adj_changed SELECT * FROM added;

WITH changed AS (
 UPDATE config."AttributeDefinition" d SET "MaximumValue"=1000
 FROM adj_config c
 WHERE d."GameConfigurationId"=c.id AND d."Id" IN ('bacc1115-1e8b-4e62-b952-8f8ddb58a949', 'ae32aa45-9c18-43b3-9f7b-648fd7f4b0ad')
   AND d."MaximumValue" IS DISTINCT FROM 1000
 RETURNING 1
) INSERT INTO adj_changed SELECT * FROM changed;

SELECT count(*) FROM adj_changed;
COMMIT;
