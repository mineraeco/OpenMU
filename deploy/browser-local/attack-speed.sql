-- Physical attacks and spell casts have separate speed attributes in Season 6.
WITH changed AS (
    UPDATE config."AttributeDefinition"
    SET "MaximumValue" = 400
    WHERE "Id" IN ('bacc1115-1e8b-4e62-b952-8f8ddb58a949', 'ae32aa45-9c18-43b3-9f7b-648fd7f4b0ad')
      AND "GameConfigurationId" IN (SELECT "GameConfigurationId" FROM config."GameServerDefinition")
      AND "MaximumValue" = 200
    RETURNING 1
)
SELECT count(*) FROM changed;
