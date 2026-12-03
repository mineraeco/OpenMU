-- Run after mekkamu-hunting.sql. Check the same map, monster and item level gates as the drop generator.
DO $test$
DECLARE
    normal_rate double precision;
    sample record;
    materials text[];
BEGIN
    SELECT "Chance" INTO STRICT normal_rate FROM config."DropItemGroup"
    WHERE "Id" = '00000200-0004-0000-0000-000000000000';
    FOR sample IN SELECT * FROM (VALUES
        (37, 112, ARRAY[]::text[]),                            -- Magic Skeleton 3, level 79
        (37, 351, ARRAY['Genstone']),                           -- Splinter Wolf, level 80
        (38, 360, ARRAY['Genstone', 'Moonstone Pendant'])        -- Dreadfear, inside Relics
    ) AS cases(map, monster, expected)
    LOOP
        SELECT ARRAY(
            SELECT g."Description"
            FROM config."MonsterDefinition" mob
            JOIN config."MonsterAttribute" a ON a."MonsterDefinitionId" = mob."Id"
                AND a."AttributeDefinitionId" = '560931ad-0901-4342-b7f4-fd2e2fcc0563'
            JOIN config."GameMapDefinition" m ON m."GameConfigurationId" = mob."GameConfigurationId"
            JOIN config."GameMapDefinitionDropItemGroup" link ON link."GameMapDefinitionId" = m."Id"
            JOIN config."DropItemGroup" g ON g."Id" = link."DropItemGroupId"
            JOIN config."DropItemGroupItemDefinition" contents ON contents."DropItemGroupId" = g."Id"
            JOIN config."ItemDefinition" i ON i."Id" = contents."ItemDefinitionId"
            WHERE m."Number" = sample.map AND mob."Number" = sample.monster AND i."IsActive"
                AND (i."Group", i."Number") IN ((14,41), (13,38))
                AND g."Chance" = normal_rate / 2 AND a."Value" >= coalesce(g."MinimumMonsterLevel", 0)
                AND a."Value" >= i."DropLevel" AND (i."MaximumDropLevel" IS NULL OR a."Value" <= i."MaximumDropLevel")
            ORDER BY g."Description"
        ) INTO materials;
        IF materials IS DISTINCT FROM sample.expected THEN
            RAISE EXCEPTION 'Map %, monster %: expected %, found %', sample.map, sample.monster, sample.expected, materials;
        END IF;
    END LOOP;
END
$test$;
