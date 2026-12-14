BEGIN;
CREATE TEMP TABLE hunt_changed (n integer) ON COMMIT DROP;

-- Scope the MekkaMU overrides to the Season Six configuration used by the local stack.
CREATE TEMP TABLE hunt_config ON COMMIT DROP AS
SELECT "GameConfigurationId" AS id FROM config."AttributeDefinition"
WHERE "Id"='195474d6-59a2-4033-9c30-8628ecc0097e';

-- Kalima's countdown begins when the map schedules the dead monster's respawn. Erohim of the
-- Land of Trials follows Kalima 7 and returns two hours after his death.
WITH updated AS (
 UPDATE config."MonsterDefinition" m SET "RespawnDelay" = boss.delay
 FROM hunt_config c, (VALUES (161, interval '1 hour'), (181, interval '1 hour'),
   (189, interval '1 hour'), (197, interval '1 hour'), (267, interval '1 hour'),
   (338, interval '90 minutes'), (275, interval '2 hours'), (295, interval '2 hours')) AS boss(number, delay)
 WHERE m."GameConfigurationId" = c.id AND m."Number" = boss.number
   AND m."RespawnDelay" IS DISTINCT FROM boss.delay RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

-- Kundun and his illusions of Kalima 1 to 7 at twice the Season 6 health, defense, damage, attack rate
-- and defense rate. The values are written out, so running this again never doubles them twice.
-- Since 9 December 2026 the other bosses of the boss ranking too: the golden invasion, Red Dragon,
-- White Wizard, Erohim, Balgass, the Refinery Tower (Maya, her hands, Nightmare), Selupan and the
-- Imperial Guardian bosses. The map mini-bosses have their own block at the end.
WITH boss_stats(number, health, defense, min_dmg, max_dmg, attack_rate, defense_rate) AS (
 VALUES (161, 6000, 180, 330, 344, 510, 140), (181, 12000, 280, 440, 454, 710, 200),
   (189, 28000, 510, 700, 720, 920, 320), (197, 100000, 1000, 1200, 1250, 1560, 590),
   (267, 200000, 1360, 1670, 1740, 2000, 720), (338, 280000, 1784, 2140, 2210, 2400, 900),
   (275, 10000000, 3000, 4000, 5000, 4000, 2000),
   (43, 4400, 90, 240, 250, 150, 60), (44, 30000, 240, 380, 420, 600, 176), (53, 16000, 210, 340, 360, 530, 154),
   (54, 7000, 150, 280, 300, 460, 128), (78, 6200, 100, 250, 260, 200, 60), (79, 46000, 460, 600, 700, 800, 180),
   (80, 50000, 480, 620, 720, 830, 300), (81, 12600, 220, 380, 400, 620, 180), (82, 60000, 600, 900, 1120, 900, 370),
   (83, 30000, 460, 640, 720, 770, 320), (135, 52000, 800, 740, 820, 1100, 400), (295, 6000000, 2000, 3000, 4000, 3000, 1600),
   (349, 1000000, 1600, 2000, 3000, 4000, 740), (361, 3000000, 15000, 6000, 7000, 6000, 5000), (362, 800000, 10000, 4000, 5000, 4000, 3000),
   (363, 700000, 10000, 4000, 5000, 4200, 3200), (364, 10000000, 13000, 5000, 6000, 5600, 4400), (459, 9600000, 2500, 5000, 6000, 4400, 3600),
   (504, 3600000, 9100, 5360, 8260, 5000, 2970), (505, 2000000, 10000, 4200, 6800, 4000, 3000), (506, 3200000, 11200, 5200, 8000, 5200, 3600),
   (507, 2400000, 10400, 4400, 7200, 4400, 2400), (508, 3000000, 11000, 5000, 7800, 5000, 3000), (509, 2600000, 10600, 4600, 7400, 4600, 2600),
   (510, 2800000, 10800, 4800, 7600, 4800, 2800), (511, 2200000, 10200, 4200, 7000, 4200, 2200)
), wanted AS (
 SELECT m."Id" AS monster, v.attribute, v.value
 FROM boss_stats b
 JOIN config."MonsterDefinition" m ON m."Number" = b.number AND m."GameConfigurationId" IN (SELECT id FROM hunt_config)
 CROSS JOIN LATERAL (VALUES
   ('a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid, b.health),
   ('eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid, b.defense),
   ('3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid, b.min_dmg),
   ('8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid, b.max_dmg),
   ('1129442a-e1c7-4240-8866-b781c2838c25'::uuid, b.attack_rate),
   ('c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid, b.defense_rate)) AS v(attribute, value)
), updated AS (
 UPDATE config."MonsterAttribute" a SET "Value" = w.value
 FROM wanted w
 WHERE a."MonsterDefinitionId" = w.monster AND a."AttributeDefinitionId" = w.attribute
   AND a."Value" IS DISTINCT FROM w.value::real RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

-- Replace the White Wizard's guaranteed loose Bless with one +0 Lahap bundle (ten jewels).
CREATE TEMP TABLE wizard_bundles ON COMMIT DROP AS
SELECT g."Id" AS bag, mix."MixedJewelId" AS item
FROM hunt_config c
JOIN config."MonsterDefinition" m ON m."GameConfigurationId" = c.id AND m."Number" = 135
JOIN config."DropItemGroup" g ON g."MonsterId" = m."Id" AND g."Chance" = 1
    AND split_part(g."Description", '||', 1) IN ('Jewel of Bless from White Wizard', 'White Wizard jewel bundle')
JOIN config."JewelMix" mix ON mix."GameConfigurationId" = c.id AND mix."Number" IN (0,1,2,3,4,6,7);

WITH updated AS (
 UPDATE config."DropItemGroup" g SET "Description" = 'White Wizard jewel bundle', "ItemLevel" = 0
 WHERE g."Id" IN (SELECT bag FROM wizard_bundles)
   AND (g."Description",g."ItemLevel") IS DISTINCT FROM ('White Wizard jewel bundle',0) RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;
WITH removed AS (
 DELETE FROM config."DropItemGroupItemDefinition" link WHERE link."DropItemGroupId" IN (SELECT bag FROM wizard_bundles)
 AND NOT EXISTS (SELECT FROM wizard_bundles b WHERE b.bag = link."DropItemGroupId" AND b.item = link."ItemDefinitionId") RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM removed;
WITH added AS (
 INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId","ItemDefinitionId")
 SELECT bag,item FROM wizard_bundles ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

-- The Season Six Blood Castles already award one Chaos to each surviving winner.
-- Give each additional jewel its own single-item group so the quantities are guaranteed.
CREATE TEMP TABLE blood_castle_jewels ON COMMIT DROP AS
SELECT c.id AS cfg, i."Id" AS item, md5('mekka/blood-castle/' || i."Id")::uuid AS bag,
       split_part(i."Name", '||', 1) AS name, jewel.amount
FROM hunt_config c
JOIN config."ItemDefinition" i ON i."GameConfigurationId" = c.id AND i."Group" = 14
JOIN (VALUES (13, 5), (14, 3), (22, 1)) AS jewel(number, amount) ON jewel.number = i."Number";

WITH added AS (
    INSERT INTO config."DropItemGroup" ("Id", "GameConfigurationId", "Description", "ItemType", "ItemLevel", "Chance")
    SELECT bag, cfg, 'Blood Castle - ' || name, 0, 0, 1 FROM blood_castle_jewels
    ON CONFLICT ("Id") DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

WITH added AS (
    INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId", "ItemDefinitionId")
    SELECT bag, item FROM blood_castle_jewels ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

WITH updated AS (
    INSERT INTO config."MiniGameReward" AS reward
        ("Id", "MiniGameDefinitionId", "ItemRewardId", "RewardType", "RequiredSuccess", "RewardAmount")
    SELECT md5(d."Id"::text || j.bag)::uuid, d."Id", j.bag, 5, 20, j.amount
    FROM config."MiniGameDefinition" d JOIN blood_castle_jewels j ON j.cfg = d."GameConfigurationId"
    WHERE d."Type" = 2  -- BloodCastle; ItemDrop to WinnerOrInWinningParty | Alive
    ON CONFLICT ("Id") DO UPDATE SET "RewardAmount" = excluded."RewardAmount"
    WHERE reward."RewardAmount" <> excluded."RewardAmount" RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

-- System.Text.Json requires reference metadata before ordinary keys. A jsonb cast
-- alone puts the invasion mob's X and Y before its $id, invalidating the schedule.
CREATE OR REPLACE FUNCTION pg_temp.plugin_json(value jsonb) RETURNS json
LANGUAGE plpgsql IMMUTABLE STRICT AS $format$
BEGIN
 CASE jsonb_typeof(value)
 WHEN 'object' THEN
   RETURN (SELECT coalesce(json_object_agg(key, pg_temp.plugin_json(entry) ORDER BY
     CASE key WHEN '$id' THEN 0 WHEN '$ref' THEN 1 WHEN '$type' THEN 2 ELSE 3 END, key), '{}'::json)
     FROM jsonb_each(value) AS obj(key,entry));
 WHEN 'array' THEN
   RETURN (SELECT coalesce(json_agg(pg_temp.plugin_json(entry) ORDER BY i), '[]'::json)
     FROM jsonb_array_elements(value) WITH ORDINALITY AS arr(entry,i));
 ELSE RETURN value::json;
 END CASE;
END
$format$;

-- The Golden Invasion starts on every even hour of the channel's local day.
WITH golden AS (
 SELECT p."Id", p."CustomConfiguration"::jsonb AS settings
 FROM config."PlugInConfiguration" p JOIN hunt_config c ON c.id=p."GameConfigurationId"
 WHERE p."TypeId"='06d18a9e-2919-4c17-9dbc-6e4f7756495c'
), timetable AS (
 SELECT jsonb_agg(to_char(make_time(hour, 0, 0), 'HH24:MI:SS') ORDER BY hour) AS times
 FROM generate_series(0,22,2) AS hours(hour)
), updated AS (
 UPDATE config."PlugInConfiguration" p SET "CustomConfiguration"=g.rules FROM (
    SELECT "Id", pg_temp.plugin_json(jsonb_set(settings - 'RepeatInterval',
       CASE WHEN jsonb_typeof(settings->'Timetable')='object' THEN ARRAY['Timetable','$values']
            ELSE ARRAY['Timetable'] END, timetable.times))::text AS rules FROM golden CROSS JOIN timetable
 ) g WHERE p."Id"=g."Id" AND p."CustomConfiguration" IS DISTINCT FROM g.rules RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH settings(type_id, rules) AS (VALUES
 ('c5a1e7d3-8b24-4f69-9e0a-6d3b2f7c4e18'::uuid, '{"HatcheryOpenDelay":"06:00:00"}'::jsonb),
 ('b57d7832-a072-4d83-a45d-8ee6ab42babe'::uuid, '{"ExcellentPercent":100,"ExcellentOptions":1,"SecondExcellentOptionPercent":50,"LuckPercent":50}'::jsonb),
 ('9b30d906-f194-422b-8e4d-0ad9bb360744'::uuid, jsonb_build_object('BoxMaps', jsonb_build_array(0,1,2,3,4,6,7,8,10,24,25,26,27,28,29,30,33,34,36,37,38,41,51,56,57,63), 'BoxChance', 1.0/300, 'SignOfLordChance', 0.00001)),
 ('48008f98-f685-4e3a-b32e-ac3775fbe4ab'::uuid, jsonb_build_object('LuckPercent', 100)),
 ('b4791bed-df78-4a8e-bfc9-5bbbc1e883a9'::uuid, jsonb_build_object('LuckPercent', 100)),
 ('3d15d55d-eefe-4b5f-89b1-6934ab3f0bee'::uuid, jsonb_build_object('AdditionalKundunLuckChance', 1.0/3))),
updated AS (
 UPDATE config."PlugInConfiguration" p SET "CustomConfiguration"=(coalesce(p."CustomConfiguration"::jsonb,'{}') || s.rules)::text
 FROM settings s, hunt_config c WHERE p."GameConfigurationId"=c.id AND p."TypeId"=s.type_id
 AND NOT coalesce(p."CustomConfiguration"::jsonb,'{}') @> s.rules RETURNING 1)
INSERT INTO hunt_changed SELECT * FROM updated;

-- The marketplace is accessible from the HUD. Disable its former warp NPC on both maps.
WITH updated AS (
 UPDATE config."MonsterDefinition" n SET "IsActive"=false FROM hunt_config c
 WHERE n."GameConfigurationId"=c.id AND n."Number"=547 AND n."IsActive" RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

-- Existing installations store the registration rules as a JSON array, optionally wrapped by the serializer.
WITH registration AS (
 SELECT p."Id", p."CustomConfiguration"::jsonb AS settings
 FROM config."PlugInConfiguration" p JOIN hunt_config c ON c.id=p."GameConfigurationId"
 WHERE p."TypeId"='e3d4c5b6-a789-4012-b345-c67890d1e2f3'
), collections AS (
 SELECT *, CASE WHEN jsonb_typeof(settings->'Rules')='array' THEN ARRAY['Rules']
                ELSE ARRAY['Rules','$values'] END AS path FROM registration
), rewards AS (
 SELECT c."Id", jsonb_set(c.settings, c.path, jsonb_agg(
   CASE WHEN rule @> '{"NpcNumber":236,"AcceptedItemGroup":14,"AcceptedItemNumber":21}'
        THEN rule || '{"RewardZen":100000000}'::jsonb ELSE rule END ORDER BY position)) AS settings
 FROM collections c CROSS JOIN LATERAL jsonb_array_elements(c.settings #> c.path) WITH ORDINALITY AS entry(rule, position)
 GROUP BY c."Id", c.settings, c.path
), updated AS (
 UPDATE config."PlugInConfiguration" p SET "CustomConfiguration"=r.settings::text FROM rewards r
 WHERE p."Id"=r."Id" AND p."CustomConfiguration"::jsonb IS DISTINCT FROM r.settings RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH updated AS (
 UPDATE config."ItemDefinition" i SET "Durability"=255 FROM hunt_config c
 WHERE i."GameConfigurationId"=c.id AND (i."Group",i."Number")=(14,21) AND i."Durability"<>255 RETURNING 1)
INSERT INTO hunt_changed SELECT * FROM updated;

-- Refinery materials use the same weighted monster drop roll and player bonuses as normal jewels.
-- The canonical jewel group is created with SetGuid(4). Read its configured rate on each start.
CREATE TEMP TABLE hunt_refinery ON COMMIT DROP AS
SELECT c.id AS cfg, i."Id" AS item, md5('mekka/refinery/' || i."Id")::uuid AS bag,
       i."Number" = 41 AS genstone, source."Chance" / 2 AS chance, wolf."Value"::integer AS minimum_level
FROM hunt_config c
JOIN config."DropItemGroup" source ON source."GameConfigurationId" = c.id AND source."Id" = '00000200-0004-0000-0000-000000000000'
JOIN config."MonsterDefinition" m ON m."GameConfigurationId" = c.id AND m."Number" = 351
JOIN config."MonsterAttribute" wolf ON wolf."MonsterDefinitionId" = m."Id" AND wolf."AttributeDefinitionId" = '560931ad-0901-4342-b7f4-fd2e2fcc0563'
JOIN config."ItemDefinition" i ON i."GameConfigurationId" = c.id AND (i."Group", i."Number") IN ((14,41), (13,38));

-- Explicit map groups also check the item's own DropLevel. The original Genstone floor was 150.
WITH updated AS (
 UPDATE config."ItemDefinition" i SET "DropLevel" = r.minimum_level
 FROM hunt_refinery r WHERE r.genstone AND i."Id" = r.item AND i."DropLevel" <> r.minimum_level RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH updated AS (
 INSERT INTO config."DropItemGroup" ("Id","GameConfigurationId","Description","ItemType","ItemLevel","Chance","MinimumMonsterLevel")
 SELECT bag, cfg, CASE WHEN genstone THEN 'Genstone' ELSE 'Moonstone Pendant' END, 6, 0, chance,
        CASE WHEN genstone THEN minimum_level END FROM hunt_refinery
 ON CONFLICT ("Id") DO UPDATE SET "Chance" = excluded."Chance", "MinimumMonsterLevel" = excluded."MinimumMonsterLevel"
 WHERE (config."DropItemGroup"."Chance", config."DropItemGroup"."MinimumMonsterLevel")
 IS DISTINCT FROM (excluded."Chance", excluded."MinimumMonsterLevel") RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH added AS (
 INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId","ItemDefinitionId")
 SELECT bag, item FROM hunt_refinery ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

WITH added AS (
 INSERT INTO config."GameMapDefinitionDropItemGroup" ("GameMapDefinitionId","DropItemGroupId")
 SELECT m."Id", r.bag FROM hunt_refinery r JOIN config."GameMapDefinition" m ON m."GameConfigurationId" = r.cfg
 WHERE r.genstone OR m."Number" = 38 ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

-- Invitation to Santa Village (10 uses) from every monster of every map, at the chance of the jewel group.
CREATE TEMP TABLE hunt_santa ON COMMIT DROP AS
SELECT c.id AS cfg, i."Id" AS item, md5('mekka/santa-invitation/' || c.id)::uuid AS bag, source."Chance" AS chance
FROM hunt_config c
JOIN config."DropItemGroup" source ON source."GameConfigurationId" = c.id AND source."Id" = '00000200-0004-0000-0000-000000000000'
JOIN config."ItemDefinition" i ON i."GameConfigurationId" = c.id AND (i."Group", i."Number") = (13,66);

WITH updated AS (
 INSERT INTO config."DropItemGroup" ("Id","GameConfigurationId","Description","ItemType","ItemLevel","Chance")
 SELECT bag, cfg, 'Invitation to Santa Village', 0, 0, chance FROM hunt_santa
 ON CONFLICT ("Id") DO UPDATE SET "Chance" = excluded."Chance"
 WHERE config."DropItemGroup"."Chance" IS DISTINCT FROM excluded."Chance" RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH added AS (
 INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId","ItemDefinitionId")
 SELECT bag, item FROM hunt_santa ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

WITH added AS (
 INSERT INTO config."GameMapDefinitionDropItemGroup" ("GameMapDefinitionId","DropItemGroupId")
 SELECT m."Id", s.bag FROM hunt_santa s JOIN config."GameMapDefinition" m ON m."GameConfigurationId" = s.cfg
 ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

-- Budge Dragon previously dropped the base Box of Luck. Add the three missing Golden groups
-- using the same guaranteed box and localized descriptions as their existing tier counterparts.
CREATE TEMP TABLE hunt_goldens ON COMMIT DROP AS
SELECT m."Id" AS monster,c.id AS cfg,box."Id" AS box,source."Description" AS label,source."ItemLevel" AS lvl,
 coalesce(existing."Id",md5('mekka/golden-kundun/'||m."Id")::uuid) AS bag
FROM (VALUES (43,78),(54,78),(81,53),(83,79)) AS tier(monster_no,template_no)
CROSS JOIN hunt_config c
JOIN config."ItemDefinition" box ON box."GameConfigurationId"=c.id AND (box."Group",box."Number")=(14,11)
JOIN config."MonsterDefinition" m ON m."GameConfigurationId"=c.id AND m."Number"=tier.monster_no
JOIN config."MonsterDefinition" template ON template."GameConfigurationId"=c.id AND template."Number"=tier.template_no
JOIN config."DropItemGroup" source ON source."MonsterId"=template."Id" AND source."Chance"=1
JOIN config."DropItemGroupItemDefinition" line ON line."DropItemGroupId"=source."Id" AND line."ItemDefinitionId"=box."Id"
LEFT JOIN config."DropItemGroup" existing ON existing."MonsterId"=m."Id" AND EXISTS (
 SELECT FROM config."DropItemGroupItemDefinition" l WHERE l."DropItemGroupId"=existing."Id" AND l."ItemDefinitionId"=box."Id");
WITH updated AS (
 INSERT INTO config."DropItemGroup" ("Id","MonsterId","GameConfigurationId","Description","ItemLevel","ItemType","Chance")
 SELECT bag,monster,cfg,label,lvl,0,1 FROM hunt_goldens
 ON CONFLICT ("Id") DO UPDATE SET "Description"=excluded."Description","ItemLevel"=excluded."ItemLevel","Chance"=1
 WHERE (config."DropItemGroup"."Description",config."DropItemGroup"."ItemLevel",config."DropItemGroup"."Chance")
 IS DISTINCT FROM (excluded."Description",excluded."ItemLevel",1) RETURNING 1)
INSERT INTO hunt_changed SELECT * FROM updated;
WITH added AS (INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId","ItemDefinitionId")
 SELECT bag,box FROM hunt_goldens ON CONFLICT DO NOTHING RETURNING 1) INSERT INTO hunt_changed SELECT * FROM added;
WITH added AS (INSERT INTO config."MonsterDefinitionDropItemGroup" ("MonsterDefinitionId","DropItemGroupId")
 SELECT monster,bag FROM hunt_goldens ON CONFLICT DO NOTHING RETURNING 1) INSERT INTO hunt_changed SELECT * FROM added;

-- The hunting plugin rolls these ingredients once per kill. Unlink the old weighted groups.
WITH removed AS (DELETE FROM config."GameMapDefinitionDropItemGroup" m USING config."DropItemGroup" g
WHERE m."DropItemGroupId"=g."Id" AND (
  (g."Description" IN ('Heart of Love','Silver Medal','Gold Medal') AND EXISTS (
    SELECT FROM config."DropItemGroupItemDefinition" l JOIN config."ItemDefinition" i ON i."Id"=l."ItemDefinitionId"
    WHERE l."DropItemGroupId"=g."Id" AND (i."Group",i."Number")=(14,11)))
  OR (split_part(g."Description",'||',1)='Flame of Condor' AND EXISTS (
    SELECT FROM config."DropItemGroupItemDefinition" l JOIN config."ItemDefinition" i ON i."Id"=l."ItemDefinitionId"
    WHERE l."DropItemGroupId"=g."Id" AND (i."Group",i."Number")=(13,52)))) RETURNING 1) INSERT INTO hunt_changed SELECT * FROM removed;
CREATE TEMP TABLE hunt_boxes ON COMMIT DROP AS
SELECT g."Id" AS gear, b."Id" AS box, b."GameConfigurationId" AS cfg, g."SourceItemLevel" AS variant,g."DropEffect" AS effect,
 md5('mekka/imp/'||g."Id")::uuid AS imp, coalesce(j."Id",md5('mekka/jewels/'||g."Id")::uuid) AS jewels
FROM config."ItemDropItemGroup" g JOIN config."ItemDefinition" b ON b."Id"=g."ItemDefinitionId"
LEFT JOIN config."ItemDropItemGroup" j ON j."ItemDefinitionId"=b."Id" AND j."SourceItemLevel"=g."SourceItemLevel" AND split_part(j."Description",'||',1) IN ('Heart of Love (Jewels etc.)','Hunting jewels')
WHERE (b."Group",b."Number")=(14,11) AND g."ItemType"=3 AND g."SourceItemLevel" IN (3,5,6) AND g."MaximumLevel">0;
WITH updated AS (UPDATE config."ItemDropItemGroup" g SET "MinimumLevel"=7,"MaximumLevel"=9,"Chance"=0.40 FROM hunt_boxes h WHERE g."Id"=h.gear AND (g."MinimumLevel",g."MaximumLevel",g."Chance") IS DISTINCT FROM (7,9,0.40) RETURNING 1) INSERT INTO hunt_changed SELECT * FROM updated;
WITH updated AS (INSERT INTO config."ItemDropItemGroup" ("Id","ItemDefinitionId","Description","Chance","ItemType","SourceItemLevel","DropEffect","MoneyAmount","MinimumLevel","MaximumLevel","RequiredCharacterLevel")
SELECT x.id,h.box,x.label,x.chance,3,h.variant,h.effect,0,0,0,0 FROM hunt_boxes h
CROSS JOIN LATERAL (VALUES(h.imp,'Hunting imp',0.10),(h.jewels,'Hunting jewels',0.30)) x(id,label,chance)
ON CONFLICT ("Id") DO UPDATE SET "Chance"=excluded."Chance" WHERE config."ItemDropItemGroup"."Chance"<>excluded."Chance" RETURNING 1) INSERT INTO hunt_changed SELECT * FROM updated;
CREATE TEMP TABLE hunt_contents ON COMMIT DROP AS
SELECT h.gear AS bag,i."Id" AS item FROM hunt_boxes h JOIN config."ItemDefinition" i ON i."GameConfigurationId"=h.cfg
WHERE i."IsActive" AND i."DropsFromMonsters" AND i."Group" BETWEEN 0 AND 11 AND i."DropLevel" BETWEEN 1 AND
 (SELECT max(ref."DropLevel") FROM config."ItemDefinition" ref WHERE ref."GameConfigurationId"=h.cfg AND ref."Group" BETWEEN 8 AND 11 AND ref."Number"=15)
 AND i."MaximumItemLevel">=9 AND i."MaximumSockets"=0 AND NOT i."IsQuestItem" AND NOT i."IsAmmunition"
 AND EXISTS (SELECT FROM config."ItemDefinitionCharacterClass" c WHERE c."ItemDefinitionId"=i."Id")
UNION ALL SELECT h.imp,i."Id" FROM hunt_boxes h JOIN config."ItemDefinition" i ON i."GameConfigurationId"=h.cfg WHERE (i."Group",i."Number")=(13,1)
UNION ALL SELECT h.jewels,i."Id" FROM hunt_boxes h JOIN config."ItemDefinition" i ON i."GameConfigurationId"=h.cfg WHERE (i."Group",i."Number") IN ((12,15),(14,13),(14,14),(14,16));
WITH removed AS (DELETE FROM config."ItemDropItemGroupItemDefinition" l WHERE l."ItemDropItemGroupId" IN (SELECT gear FROM hunt_boxes UNION SELECT jewels FROM hunt_boxes UNION SELECT imp FROM hunt_boxes)
AND NOT EXISTS (SELECT FROM hunt_contents c WHERE (c.bag,c.item)=(l."ItemDropItemGroupId",l."ItemDefinitionId")) RETURNING 1) INSERT INTO hunt_changed SELECT * FROM removed;
WITH added AS (INSERT INTO config."ItemDropItemGroupItemDefinition" ("ItemDropItemGroupId","ItemDefinitionId") SELECT bag,item FROM hunt_contents ON CONFLICT DO NOTHING RETURNING 1)
INSERT INTO hunt_changed SELECT * FROM added;
-- Box of Kundun +1 to +5: zen 40%, Excellent item with one option 35%, jewel 15%, Excellent ring or
-- pendant with one option 4%, Excellent item with two options 5%, Excellent ring or pendant with two
-- options 1%. +1 and +2 give the low rings and pendants, +3 to +5 the high ones. The weapon and armor
-- roll no longer holds the jewelry which +2 and +3 had in it. Zen is the rest (chance 1).
CREATE TEMP TABLE kundun_boxes ON COMMIT DROP AS
SELECT g."Id" AS gear, b."Id" AS box, g."SourceItemLevel" AS variant, g."DropEffect" AS effect,
 CASE WHEN g."SourceItemLevel" <= 9 THEN ARRAY[8,9,12,13] ELSE ARRAY[21,22,23,24,25,26,27,28] END AS rings
FROM config."ItemDropItemGroup" g JOIN config."ItemDefinition" b ON b."Id" = g."ItemDefinitionId"
WHERE (b."Group", b."Number") = (14,11) AND g."SourceItemLevel" BETWEEN 8 AND 12 AND g."ItemType" = 2
  AND split_part(g."Description", '||', 1) LIKE 'Box of Kundun+_' AND b."GameConfigurationId" IN (SELECT id FROM hunt_config);
CREATE TEMP TABLE kundun_rolls ON COMMIT DROP AS
SELECT x.id, k.gear, k.box, k.variant, k.effect, k.rings, x.label, x.chance, x.item_type, x.options, x.contents
FROM kundun_boxes k CROSS JOIN LATERAL (VALUES
 (k.gear, NULL, 0.35, 2, 1, 'gear'),
 (md5('mekka/kundun-excellent2/' || k.gear)::uuid, 'Kundun excellent two options', 0.05, 2, 2, 'gear'),
 (md5('mekka/kundun-jewels/' || k.gear)::uuid, 'Kundun jewels', 0.15, 3, NULL, 'jewels'),
 (md5('mekka/kundun-jewelry/' || k.gear)::uuid, 'Kundun jewelry', 0.04, 2, 1, 'rings'),
 (md5('mekka/kundun-jewelry2/' || k.gear)::uuid, 'Kundun jewelry two options', 0.01, 2, 2, 'rings')
) AS x(id, label, chance, item_type, options, contents);
WITH updated AS (
 INSERT INTO config."ItemDropItemGroup" ("Id","ItemDefinitionId","Description","Chance","ItemType","SourceItemLevel","DropEffect","MoneyAmount","MinimumLevel","MaximumLevel","RequiredCharacterLevel","ExcellentOptionsAddChance","ExcellentOptionsMaximumOptionsPerItem")
 SELECT r.id, r.box, r.label, r.chance, r.item_type, r.variant, r.effect, 0, 0, 0, 0,
   CASE WHEN r.options = 2 THEN 1.0 END, r.options
 FROM kundun_rolls r WHERE r.label IS NOT NULL
 ON CONFLICT ("Id") DO UPDATE SET "Chance" = excluded."Chance", "ItemType" = excluded."ItemType",
   "ExcellentOptionsAddChance" = excluded."ExcellentOptionsAddChance", "ExcellentOptionsMaximumOptionsPerItem" = excluded."ExcellentOptionsMaximumOptionsPerItem"
 WHERE (config."ItemDropItemGroup"."Chance", config."ItemDropItemGroup"."ItemType", config."ItemDropItemGroup"."ExcellentOptionsAddChance", config."ItemDropItemGroup"."ExcellentOptionsMaximumOptionsPerItem")
   IS DISTINCT FROM (excluded."Chance", excluded."ItemType", excluded."ExcellentOptionsAddChance", excluded."ExcellentOptionsMaximumOptionsPerItem") RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;
WITH updated AS (
 UPDATE config."ItemDropItemGroup" g SET "Chance" = 0.35, "ExcellentOptionsAddChance" = NULL, "ExcellentOptionsMaximumOptionsPerItem" = 1
 FROM kundun_boxes k WHERE g."Id" = k.gear
   AND (g."Chance", g."ExcellentOptionsAddChance", g."ExcellentOptionsMaximumOptionsPerItem") IS DISTINCT FROM (0.35::float8, NULL::real, 1) RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;
CREATE TEMP TABLE kundun_contents ON COMMIT DROP AS
SELECT r.id AS bag, i."Id" AS item FROM kundun_rolls r
JOIN config."ItemDropItemGroupItemDefinition" l ON l."ItemDropItemGroupId" = r.gear
JOIN config."ItemDefinition" i ON i."Id" = l."ItemDefinitionId" AND i."Group" <> 13
WHERE r.contents = 'gear'
UNION
SELECT r.id, i."Id" FROM kundun_rolls r JOIN config."ItemDefinition" i ON i."GameConfigurationId" IN (SELECT id FROM hunt_config)
 AND ((r.contents = 'rings' AND i."Group" = 13 AND i."Number" = ANY (r.rings))
   OR (r.contents = 'jewels' AND (i."Group", i."Number") IN ((12,15),(14,13),(14,14),(14,16))));
WITH removed AS (
 DELETE FROM config."ItemDropItemGroupItemDefinition" l USING kundun_rolls r
 WHERE l."ItemDropItemGroupId" = r.id
   AND NOT EXISTS (SELECT FROM kundun_contents c WHERE (c.bag, c.item) = (l."ItemDropItemGroupId", l."ItemDefinitionId")) RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM removed;
WITH added AS (
 INSERT INTO config."ItemDropItemGroupItemDefinition" ("ItemDropItemGroupId","ItemDefinitionId")
 SELECT bag, item FROM kundun_contents ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;
-- Symbol of Kundun (Kalima tickets): half the Season 6 chance, 0.15% instead of 0.3% for each level.
WITH updated AS (
 UPDATE config."DropItemGroup" g SET "Chance" = 0.0015
 FROM config."DropItemGroupItemDefinition" l JOIN config."ItemDefinition" i ON i."Id" = l."ItemDefinitionId"
 WHERE l."DropItemGroupId" = g."Id" AND (i."Group", i."Number") = (14,29)
   AND g."GameConfigurationId" IN (SELECT id FROM hunt_config) AND g."Chance" <> 0.0015 RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;
-- Sign of Lord (Rena +3) for the Castle Siege marks: 0.5% from every normal monster of level 30 or
-- more. Bosses keep their own drops: golden monsters, Red Dragon, White Wizard, Kundun and his
-- illusions, Erohim, Balgass, Dark Elf, Nightmare, Maya, Selupan, the Imperial Guardian bosses,
-- the Doppelganger butchers, Head Mounter and Ocelot, and the Imperial gates and statue.
CREATE TEMP TABLE hunt_sign ON COMMIT DROP AS
SELECT c.id AS cfg, md5('mekka/sign-of-lord/' || c.id)::uuid AS bag, i."Id" AS item
FROM hunt_config c JOIN config."ItemDefinition" i ON i."GameConfigurationId" = c.id AND (i."Group", i."Number") = (14,21);

WITH updated AS (
 INSERT INTO config."DropItemGroup" ("Id","GameConfigurationId","Description","ItemType","ItemLevel","Chance")
 SELECT bag, cfg, 'Sign of Lord', 0, 3, 0.005 FROM hunt_sign
 ON CONFLICT ("Id") DO UPDATE SET "Chance" = excluded."Chance", "ItemLevel" = excluded."ItemLevel"
 WHERE (config."DropItemGroup"."Chance", config."DropItemGroup"."ItemLevel") IS DISTINCT FROM (excluded."Chance", excluded."ItemLevel")
 RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH added AS (
 INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId","ItemDefinitionId")
 SELECT bag, item FROM hunt_sign ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

CREATE TEMP TABLE hunt_sign_monsters ON COMMIT DROP AS
SELECT m."Id" AS monster, s.bag
FROM hunt_sign s
JOIN config."MonsterDefinition" m ON m."GameConfigurationId" = s.cfg AND m."ObjectKind" = 0
JOIN config."MonsterAttribute" lvl ON lvl."MonsterDefinitionId" = m."Id"
 AND lvl."AttributeDefinitionId" = '560931ad-0901-4342-b7f4-fd2e2fcc0563' AND lvl."Value" >= 30
WHERE m."Number" NOT IN (43,44,53,54,55,56,78,79,80,81,82,83,135,161,181,189,197,267,275,295,338,340,349,
 361,362,363,364,459,504,505,506,507,508,509,510,511,517,520,524,525,526,527,528,529,530)
 AND NOT EXISTS (SELECT FROM config."DropItemGroup" g WHERE g."MonsterId" = m."Id" AND g."Chance" >= 1);

WITH removed AS (
 DELETE FROM config."MonsterDefinitionDropItemGroup" l USING hunt_sign s
 WHERE l."DropItemGroupId" = s.bag AND NOT EXISTS (SELECT FROM hunt_sign_monsters x WHERE x.monster = l."MonsterDefinitionId")
 RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM removed;

WITH added AS (
 INSERT INTO config."MonsterDefinitionDropItemGroup" ("MonsterDefinitionId","DropItemGroupId")
 SELECT monster, bag FROM hunt_sign_monsters ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;
-- Doppelganger (MiniGameType 5): the event runs 10 minutes (the herds grow at 3 and 6, the last butcher comes at 7).
WITH updated AS (
 UPDATE config."MiniGameDefinition" d SET "GameDuration" = interval '10 minutes' FROM hunt_config c
 WHERE d."GameConfigurationId" = c.id AND d."Type" = 5 AND d."GameDuration" <> interval '10 minutes' RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

-- Doppelganger difficulty and cooldown (DoppelgangerFeaturePlugIn configuration): the monsters have three
-- times the health, damage and defense of the level scaling, and a party can only start a game 30 minutes
-- after the last game of any party ended (the party inside can still let its members in).
WITH updated AS (
 UPDATE config."PlugInConfiguration" p SET "CustomConfiguration" =
   regexp_replace(regexp_replace(p."CustomConfiguration", '\s*"(DifficultyMultiplier|Cooldown)": *("[^"]*"|[0-9.]+),', '', 'g'),
     '^\{\s*"\$id": *"[^"]*",', '\&
  "DifficultyMultiplier": 3,
  "Cooldown": "00:30:00",')
 WHERE p."TypeId" = 'a4c7e2d9-3b5f-4e81-9c06-7d1f2b8e5a43' AND p."CustomConfiguration" LIKE '{%'
   AND (p."CustomConfiguration" NOT LIKE '%"DifficultyMultiplier": 3,%' OR p."CustomConfiguration" NOT LIKE '%"Cooldown": "00:30:00",%')
 RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

-- Imperial Guardian cooldown (ImperialGuardianFeaturePlugIn configuration; since alpha-1.3.8): a party can
-- only start a game one hour after the last game of any party ended (the party inside can still let its
-- members in).
WITH updated AS (
 UPDATE config."PlugInConfiguration" p SET "CustomConfiguration" =
   regexp_replace(regexp_replace(p."CustomConfiguration", '\s*"Cooldown": *("[^"]*"|[0-9.]+),', '', 'g'),
     '^\{\s*"\$id": *"[^"]*",', '\&
  "Cooldown": "01:00:00",')
 WHERE p."TypeId" = '7e3b9c15-2d84-4f60-a1b7-5c9e0d6f2a38' AND p."CustomConfiguration" LIKE '{%'
   AND p."CustomConfiguration" NOT LIKE '%"Cooldown": "01:00:00",%'
 RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

-- Doppelganger chests (Compensation Box 541, Golden Compensation Box 542): each roll picks one of
-- 2% Talisman of Chaos Assembly, 5% Talisman of Luck, 13% a +2 jewel bundle (30), 20% a +1 bundle
-- (20), 25% a +0 bundle (10) and 35% one loose jewel. Bundles and jewels are the Lahap ones
-- (Bless, Soul, Life, Creation, Guardian, Harmony, Chaos), picked at random.
CREATE TEMP TABLE hunt_dg_prizes ON COMMIT DROP AS
SELECT c.id AS cfg, md5('mekka/doppelganger/' || p.key || '/' || c.id)::uuid AS bag, p.label, p.lvl, p.chance, i."Id" AS item
FROM hunt_config c
CROSS JOIN (VALUES ('tca', 'Doppelganger - Talisman of Chaos Assembly', 0, 0.02),
                   ('tcl', 'Doppelganger - Talisman of Luck', 0, 0.05),
                   ('bundle30', 'Doppelganger - jewel bundle (30)', 2, 0.13),
                   ('bundle20', 'Doppelganger - jewel bundle (20)', 1, 0.20),
                   ('bundle10', 'Doppelganger - jewel bundle (10)', 0, 0.25),
                   ('jewel', 'Doppelganger - jewel', 0, 0.35)) AS p(key, label, lvl, chance)
JOIN config."ItemDefinition" i ON i."GameConfigurationId" = c.id AND (
     (p.key = 'tca' AND (i."Group", i."Number") = (14,96))
  OR (p.key = 'tcl' AND (i."Group", i."Number") = (14,53))
  OR (p.key LIKE 'bundle%' AND i."Id" IN (SELECT "MixedJewelId" FROM config."JewelMix" j WHERE j."GameConfigurationId" = c.id AND j."Number" IN (0,1,2,3,4,6,7)))
  OR (p.key = 'jewel' AND i."Id" IN (SELECT "SingleJewelId" FROM config."JewelMix" j WHERE j."GameConfigurationId" = c.id AND j."Number" IN (0,1,2,3,4,6,7))));

WITH updated AS (
 INSERT INTO config."DropItemGroup" ("Id","GameConfigurationId","Description","ItemType","ItemLevel","Chance")
 SELECT DISTINCT bag, cfg, label, 0, lvl, chance FROM hunt_dg_prizes
 ON CONFLICT ("Id") DO UPDATE SET "Chance" = excluded."Chance", "ItemLevel" = excluded."ItemLevel", "Description" = excluded."Description"
 WHERE (config."DropItemGroup"."Chance", config."DropItemGroup"."ItemLevel", config."DropItemGroup"."Description")
   IS DISTINCT FROM (excluded."Chance", excluded."ItemLevel", excluded."Description") RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH removed AS (
 DELETE FROM config."DropItemGroupItemDefinition" l WHERE l."DropItemGroupId" IN (SELECT bag FROM hunt_dg_prizes)
 AND NOT EXISTS (SELECT FROM hunt_dg_prizes p WHERE (p.bag, p.item) = (l."DropItemGroupId", l."ItemDefinitionId")) RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM removed;

WITH added AS (
 INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId","ItemDefinitionId")
 SELECT bag, item FROM hunt_dg_prizes ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

CREATE TEMP TABLE hunt_dg_chests ON COMMIT DROP AS
SELECT DISTINCT m."Id" AS monster, p.bag
FROM hunt_dg_prizes p JOIN config."MonsterDefinition" m ON m."GameConfigurationId" = p.cfg AND m."Number" IN (541,542);

WITH removed AS (
 DELETE FROM config."MonsterDefinitionDropItemGroup" l
 WHERE l."MonsterDefinitionId" IN (SELECT monster FROM hunt_dg_chests)
   AND NOT EXISTS (SELECT FROM hunt_dg_chests x WHERE (x.monster, x.bag) = (l."MonsterDefinitionId", l."DropItemGroupId")) RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM removed;

WITH added AS (
 INSERT INTO config."MonsterDefinitionDropItemGroup" ("MonsterDefinitionId","DropItemGroupId")
 SELECT monster, bag FROM hunt_dg_chests ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;
-- Imperial Guardian bosses (504 Gayion the Gladiator, 505 Jerry, 506 Raymond, 507 Lucas, 508 Fred,
-- 509 Hammerize, 510 Dual Berserker, 511 Devil Lord; since alpha-1.3.7): three drops each, four for Gaion on Sunday. The first is
-- always one loose Lahap jewel (Bless, Soul, Life, Creation, Guardian, Harmony, Chaos); each other roll
-- picks one of 45% a loose jewel, 30% a +0 jewel bundle (10), 10% a +1 bundle (20), 10% an Excellent
-- ring or pendant of the high tier with one option, and 5% a Talisman of Luck. The Secromicon fragments
-- stay with the event's own roll.
CREATE TEMP TABLE hunt_ig_prizes ON COMMIT DROP AS
SELECT c.id AS cfg, md5('mekka/imperial-guardian/' || p.key || '/' || c.id)::uuid AS bag, p.label, p.lvl, p.chance, p.kind, i."Id" AS item
FROM hunt_config c
CROSS JOIN (VALUES ('first', 'Imperial Guardian - jewel (always)', 0, 1.0, 0),
                   ('jewel', 'Imperial Guardian - jewel', 0, 0.45, 0),
                   ('bundle10', 'Imperial Guardian - jewel bundle (10)', 0, 0.30, 0),
                   ('bundle20', 'Imperial Guardian - jewel bundle (20)', 1, 0.10, 0),
                   ('jewelry', 'Imperial Guardian - Excellent ring or pendant', 0, 0.10, 2),
                   ('tcl', 'Imperial Guardian - Talisman of Luck', 0, 0.05, 0)) AS p(key, label, lvl, chance, kind)
JOIN config."ItemDefinition" i ON i."GameConfigurationId" = c.id AND (
     (p.key = 'tcl' AND (i."Group", i."Number") = (14,53))
  OR (p.key = 'jewelry' AND i."Group" = 13 AND i."Number" BETWEEN 21 AND 28)
  OR (p.key LIKE 'bundle%' AND i."Id" IN (SELECT "MixedJewelId" FROM config."JewelMix" j WHERE j."GameConfigurationId" = c.id AND j."Number" IN (0,1,2,3,4,6,7)))
  OR (p.key IN ('first', 'jewel') AND i."Id" IN (SELECT "SingleJewelId" FROM config."JewelMix" j WHERE j."GameConfigurationId" = c.id AND j."Number" IN (0,1,2,3,4,6,7))));

WITH updated AS (
 INSERT INTO config."DropItemGroup" ("Id","GameConfigurationId","Description","ItemType","ItemLevel","Chance","ExcellentOptionsAddChance","ExcellentOptionsMaximumOptionsPerItem")
 SELECT DISTINCT bag, cfg, label, kind, lvl, chance, CASE WHEN kind = 2 THEN 0::real END, CASE WHEN kind = 2 THEN 1 END FROM hunt_ig_prizes
 ON CONFLICT ("Id") DO UPDATE SET "Chance" = excluded."Chance", "ItemLevel" = excluded."ItemLevel", "Description" = excluded."Description",
   "ItemType" = excluded."ItemType", "ExcellentOptionsAddChance" = excluded."ExcellentOptionsAddChance",
   "ExcellentOptionsMaximumOptionsPerItem" = excluded."ExcellentOptionsMaximumOptionsPerItem"
 WHERE (config."DropItemGroup"."Chance", config."DropItemGroup"."ItemLevel", config."DropItemGroup"."Description", config."DropItemGroup"."ItemType",
        config."DropItemGroup"."ExcellentOptionsAddChance", config."DropItemGroup"."ExcellentOptionsMaximumOptionsPerItem")
   IS DISTINCT FROM (excluded."Chance", excluded."ItemLevel", excluded."Description", excluded."ItemType",
        excluded."ExcellentOptionsAddChance", excluded."ExcellentOptionsMaximumOptionsPerItem") RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH removed AS (
 DELETE FROM config."DropItemGroupItemDefinition" l WHERE l."DropItemGroupId" IN (SELECT bag FROM hunt_ig_prizes)
 AND NOT EXISTS (SELECT FROM hunt_ig_prizes p WHERE (p.bag, p.item) = (l."DropItemGroupId", l."ItemDefinitionId")) RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM removed;

WITH added AS (
 INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId","ItemDefinitionId")
 SELECT bag, item FROM hunt_ig_prizes ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

CREATE TEMP TABLE hunt_ig_bosses ON COMMIT DROP AS
SELECT DISTINCT m."Id" AS monster, p.bag, CASE WHEN m."Number" = 504 THEN 4 ELSE 3 END AS drops
FROM hunt_ig_prizes p JOIN config."MonsterDefinition" m ON m."GameConfigurationId" = p.cfg AND m."Number" BETWEEN 504 AND 511;

WITH updated AS (
 UPDATE config."MonsterDefinition" m SET "NumberOfMaximumItemDrops" = b.drops
 FROM (SELECT DISTINCT monster, drops FROM hunt_ig_bosses) b
 WHERE m."Id" = b.monster AND m."NumberOfMaximumItemDrops" <> b.drops RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH removed AS (
 DELETE FROM config."MonsterDefinitionDropItemGroup" l
 WHERE l."MonsterDefinitionId" IN (SELECT monster FROM hunt_ig_bosses)
   AND NOT EXISTS (SELECT FROM hunt_ig_bosses x WHERE (x.monster, x.bag) = (l."MonsterDefinitionId", l."DropItemGroupId")) RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM removed;

WITH added AS (
 INSERT INTO config."MonsterDefinitionDropItemGroup" ("MonsterDefinitionId","DropItemGroupId")
 SELECT monster, bag FROM hunt_ig_bosses ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

-- Imperial Guardian zone mini-bosses (512 Quarter Master, 513 Combat Instructor, 514 Aticle's Head,
-- 515 Dark Ghost, 516 Banshee, 517 Head Mounter; since alpha-1.3.8): each always drops one loose jewel of
-- the bosses' first group, besides its own roll (the Sign of Lord).
CREATE TEMP TABLE hunt_ig_minibosses ON COMMIT DROP AS
SELECT DISTINCT m."Id" AS monster, p.bag
FROM hunt_ig_prizes p JOIN config."MonsterDefinition" m ON m."GameConfigurationId" = p.cfg AND m."Number" BETWEEN 512 AND 517
WHERE p.chance >= 1.0;

WITH updated AS (
 UPDATE config."MonsterDefinition" m SET "NumberOfMaximumItemDrops" = 2
 WHERE m."Id" IN (SELECT monster FROM hunt_ig_minibosses) AND m."NumberOfMaximumItemDrops" < 2 RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH added AS (
 INSERT INTO config."MonsterDefinitionDropItemGroup" ("MonsterDefinitionId","DropItemGroupId")
 SELECT monster, bag FROM hunt_ig_minibosses ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

-- Devil Square (MiniGameType 1; since alpha-1.4.0): every square runs 10 minutes instead of 20, with all
-- four waves. The boss wave keeps its last 5 minutes, so its "5 minutes left" message stays true.
WITH updated AS (
 UPDATE config."MiniGameDefinition" d SET "GameDuration" = interval '10 minutes' FROM hunt_config c
 WHERE d."GameConfigurationId" = c.id AND d."Type" = 1 AND d."GameDuration" <> interval '10 minutes' RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH updated AS (
 UPDATE config."MiniGameSpawnWave" w SET "StartTime" = t.start_time, "EndTime" = t.end_time
 FROM config."MiniGameDefinition" d, hunt_config c,
   (VALUES (1, interval '0', interval '3 minutes 30 seconds'), (2, interval '2 minutes', interval '6 minutes 30 seconds'),
     (3, interval '4 minutes', interval '10 minutes'), (10, interval '5 minutes', interval '10 minutes')) AS t(wave, start_time, end_time)
 WHERE w."MiniGameDefinitionId" = d."Id" AND d."GameConfigurationId" = c.id AND d."Type" = 1 AND w."WaveNumber" = t.wave
   AND (w."StartTime", w."EndTime") IS DISTINCT FROM (t.start_time, t.end_time) RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

-- Map mini-bosses (since 14 December 2026): Ice Queen (25, Devias) and Gorgon (18, Dungeon 3) return 30 minutes
-- after their death, have three times the Season 6 health, defense, damage, attack rate and defense rate (written
-- out, so a rerun never triples them again) and always drop one loose Lahap jewel (Bless, Soul, Life, Creation,
-- Guardian, Harmony, Chaos) besides their own roll. Gorgon is also the boss wave of Devil Square 1, which shares them.
CREATE TEMP TABLE hunt_minibosses ON COMMIT DROP AS
SELECT m."Id" AS monster, c.id AS cfg, md5('mekka/mini-boss/jewel/' || c.id)::uuid AS bag
FROM hunt_config c JOIN config."MonsterDefinition" m ON m."GameConfigurationId" = c.id AND m."Number" IN (25, 18);

WITH updated AS (
 UPDATE config."MonsterDefinition" m SET "RespawnDelay" = interval '30 minutes', "NumberOfMaximumItemDrops" = 2
 FROM hunt_minibosses b
 WHERE m."Id" = b.monster AND (m."RespawnDelay", m."NumberOfMaximumItemDrops") IS DISTINCT FROM (interval '30 minutes', 2) RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH mini_stats(number, health, defense, min_dmg, max_dmg, attack_rate, defense_rate) AS (
 VALUES (25, 12000, 270, 465, 495, 780, 228), (18, 18000, 300, 495, 525, 825, 246)
), wanted AS (
 SELECT m."Id" AS monster, v.attribute, v.value
 FROM mini_stats s
 JOIN config."MonsterDefinition" m ON m."Number" = s.number AND m."GameConfigurationId" IN (SELECT id FROM hunt_config)
 CROSS JOIN LATERAL (VALUES
   ('a6c39a5c-295f-415e-a314-5e9f9a748d27'::uuid, s.health),
   ('eb098c46-60d4-4ca6-bbd4-5b6270a1407b'::uuid, s.defense),
   ('3e8d6a02-e973-4ae4-9df3-cddc3d3183b3'::uuid, s.min_dmg),
   ('8a918ea2-893a-48b2-a684-3e71526ca71f'::uuid, s.max_dmg),
   ('1129442a-e1c7-4240-8866-b781c2838c25'::uuid, s.attack_rate),
   ('c520dd2d-1b06-4392-95ee-3c41f33e68da'::uuid, s.defense_rate)) AS v(attribute, value)
), updated AS (
 UPDATE config."MonsterAttribute" a SET "Value" = w.value
 FROM wanted w
 WHERE a."MonsterDefinitionId" = w.monster AND a."AttributeDefinitionId" = w.attribute
   AND a."Value" IS DISTINCT FROM w.value::real RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH updated AS (
 INSERT INTO config."DropItemGroup" ("Id","GameConfigurationId","Description","ItemType","ItemLevel","Chance")
 SELECT DISTINCT bag, cfg, 'Mini-boss - jewel (always)', 0, 0, 1.0 FROM hunt_minibosses
 ON CONFLICT ("Id") DO UPDATE SET "Chance" = excluded."Chance", "Description" = excluded."Description"
 WHERE (config."DropItemGroup"."Chance", config."DropItemGroup"."Description") IS DISTINCT FROM (excluded."Chance", excluded."Description") RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM updated;

WITH added AS (
 INSERT INTO config."DropItemGroupItemDefinition" ("DropItemGroupId","ItemDefinitionId")
 SELECT DISTINCT b.bag, j."SingleJewelId" FROM hunt_minibosses b
 JOIN config."JewelMix" j ON j."GameConfigurationId" = b.cfg AND j."Number" IN (0,1,2,3,4,6,7)
 ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

WITH added AS (
 INSERT INTO config."MonsterDefinitionDropItemGroup" ("MonsterDefinitionId","DropItemGroupId")
 SELECT monster, bag FROM hunt_minibosses ON CONFLICT DO NOTHING RETURNING 1
) INSERT INTO hunt_changed SELECT * FROM added;

SELECT CASE WHEN EXISTS(SELECT FROM hunt_changed) THEN 1 ELSE 0 END;
COMMIT;
