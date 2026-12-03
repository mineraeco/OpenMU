-- Extend the original Season 6 four-hour timetable, retaining its opening hours.
-- Preserve other settings and any separately customized timetable.
WITH updated AS (
    UPDATE config."PlugInConfiguration"
    SET "CustomConfiguration" = jsonb_set(
        "CustomConfiguration"::jsonb, '{Timetable,$values}',
        (SELECT jsonb_agg(to_char(make_time(hour, 0, 0), 'HH24:MI:SS') ORDER BY hour)
         FROM generate_series(0, 22, 2) AS hour))::text
    WHERE "TypeId" = '3ad96a70-ed24-4979-80b8-169e461e548f'
      AND "GameConfigurationId" IN (
          SELECT "GameConfigurationId" FROM config."GameServerDefinition")
      AND "CustomConfiguration"::jsonb #> '{Timetable,$values}' =
          '["02:00:00","06:00:00","10:00:00","14:00:00","18:00:00","22:00:00"]'::jsonb
    RETURNING 1
)
SELECT count(*) FROM updated;
