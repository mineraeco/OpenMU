-- Check the exact personal payout and its eligibility at every Blood Castle level.
DO $test$
DECLARE
    castle record;
    payout text[];
    levels integer := 0;
BEGIN
    FOR castle IN SELECT d."Id", d."GameLevel"
        FROM config."MiniGameDefinition" d JOIN config."AttributeDefinition" a
          ON a."GameConfigurationId" = d."GameConfigurationId"
        WHERE a."Id" = '195474d6-59a2-4033-9c30-8628ecc0097e' AND d."Type" = 2
    LOOP
        SELECT array_agg(format('%s/%s x%s', i."Group", i."Number", r."RewardAmount")
                         ORDER BY i."Group", i."Number")
        INTO payout
        FROM config."MiniGameReward" r
        LEFT JOIN config."DropItemGroup" g ON g."Id" = r."ItemRewardId"
        LEFT JOIN config."DropItemGroupItemDefinition" x ON x."DropItemGroupId" = g."Id"
        LEFT JOIN config."ItemDefinition" i ON i."Id" = x."ItemDefinitionId"
        WHERE r."MiniGameDefinitionId" = castle."Id" AND r."RewardType" IN (4, 5);

        IF payout IS DISTINCT FROM ARRAY['12/15 x1','14/13 x5','14/14 x3','14/22 x1']
           OR EXISTS (
               SELECT FROM config."MiniGameReward" r
               JOIN config."DropItemGroup" g ON g."Id" = r."ItemRewardId"
               WHERE r."MiniGameDefinitionId" = castle."Id"
                 AND (r."RequiredSuccess" <> 20 OR g."Chance" NOT IN (0,1)
                      OR r."Rank" IS NOT NULL OR r."RequiredKillId" IS NOT NULL
                      OR (SELECT count(*) FROM config."DropItemGroupItemDefinition" x
                          WHERE x."DropItemGroupId" = g."Id") <> 1)
           ) THEN
            RAISE EXCEPTION 'Unexpected Blood Castle % personal payout: %', castle."GameLevel", payout;
        END IF;
        levels := levels + 1;
    END LOOP;
    IF levels <> 8 THEN RAISE EXCEPTION 'Expected eight Blood Castles, found %', levels; END IF;
END
$test$;
