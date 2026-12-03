-- Capacity belongs to the definition. Inventory and NPC stock keep their actual quantities.
WITH updated AS (
    UPDATE config."ItemDefinition"
    SET "Durability" = 255
    WHERE "GameConfigurationId" IN (
        SELECT "GameConfigurationId" FROM config."GameServerDefinition")
      AND "Group" = 14
      AND ("Number" BETWEEN 1 AND 8 OR "Number" BETWEEN 35 AND 40 OR "Number" IN (70, 71, 94, 133))
      AND "Durability" <> 255
    RETURNING 1
)
SELECT count(*) FROM updated;
