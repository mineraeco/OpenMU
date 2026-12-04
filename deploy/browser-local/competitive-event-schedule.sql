-- UTC server clock. Keep the existing daily frequencies and leave :00 on even
-- hours free for Castle Siege (including its Saturday preparation at 18:00).
WITH pattern(plugin, first_hour, period_hours, minute) AS (
    VALUES
        ('3ad96a70-ed24-4979-80b8-169e461e548f'::uuid, 0, 2, 10), -- Chaos Castle
        ('61c61a58-211e-4d6a-9ea1-d25e0c4a47c5'::uuid, 0, 4, 20), -- Devil Square
        ('3ad96a70-ed24-4979-80b8-169e464e545f'::uuid, 0, 2, 30), -- Illusion Temple
        ('95e68c14-ad87-4b3c-af46-45b8f1c3bc2a'::uuid, 1, 4, 0),  -- Blood Castle
        ('a8f3c2d1-9e74-4ecb-8963-08a3697278c4'::uuid, 3, 8, 0)   -- Kanturu
), schedules AS (
    SELECT plugin, jsonb_agg(to_char(make_time(hour, minute, 0), 'HH24:MI:SS') ORDER BY hour) AS times
    FROM pattern CROSS JOIN LATERAL generate_series(first_hour, 23, period_hours) AS hour
    GROUP BY plugin
), desired AS (
    SELECT p."Id", jsonb_set(p."CustomConfiguration"::jsonb,
        CASE WHEN jsonb_typeof(p."CustomConfiguration"::jsonb->'Timetable') = 'object'
             THEN ARRAY['Timetable','$values'] ELSE ARRAY['Timetable'] END,
        schedules.times) AS rule
    FROM config."PlugInConfiguration" p JOIN schedules ON p."TypeId" = schedules.plugin
    WHERE EXISTS (SELECT FROM config."GameServerDefinition" s WHERE s."GameConfigurationId" = p."GameConfigurationId")
), updated AS (
    UPDATE config."PlugInConfiguration" p SET "CustomConfiguration" = desired.rule::text FROM desired
    WHERE p."Id" = desired."Id" AND p."CustomConfiguration"::jsonb IS DISTINCT FROM desired.rule
    RETURNING 1
)
SELECT count(*) FROM updated;
