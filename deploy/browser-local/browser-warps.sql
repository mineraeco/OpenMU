WITH enabled AS (
    UPDATE config."WarpInfo" AS w
    SET "IsWarpable" = true
    FROM config."ExitGate" AS g JOIN config."GameMapDefinition" AS m ON m."Id" = g."MapId"
    WHERE w."GateId" = g."Id" AND w."Index" = 26 AND m."Number" = 34 AND NOT w."IsWarpable"
    RETURNING w."Id"
)
SELECT count(*) FROM enabled;
