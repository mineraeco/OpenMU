-- Compare actual configured opening times over two weeks, including midnight
-- and both Saturday sieges. A long running event can coexist with a later start.
DO $test$
DECLARE
    conflict text;
    missing_openings integer;
    siege_starts integer;
BEGIN
    WITH plugins(id, name, daily) AS (VALUES
        ('61c61a58-211e-4d6a-9ea1-d25e0c4a47c5'::uuid, 'Devil Square', 6),
        ('95e68c14-ad87-4b3c-af46-45b8f1c3bc2a', 'Blood Castle', 6),
        ('3ad96a70-ed24-4979-80b8-169e461e548f', 'Chaos Castle', 12),
        ('3ad96a70-ed24-4979-80b8-169e464e545f', 'Illusion Temple', 12),
        ('a8f3c2d1-9e74-4ecb-8963-08a3697278c4', 'Kanturu', 3)
    ), game AS (
        SELECT "GameConfigurationId" AS id FROM config."GameServerDefinition" WHERE "ServerID" = 0
    ), days AS (
        SELECT date '2026-12-06' + n AS day FROM generate_series(0, 13) n
    ), openings AS (
        SELECT days.day, name, days.day + slot.t::time AS starts
        FROM config."PlugInConfiguration" p JOIN game ON game.id = p."GameConfigurationId"
        JOIN plugins ON plugins.id = p."TypeId" CROSS JOIN days
        CROSS JOIN LATERAL (SELECT p."CustomConfiguration"::jsonb AS rule) cfg
        CROSS JOIN LATERAL jsonb_array_elements_text(coalesce(rule#>'{Timetable,$values}',rule->'Timetable')) slot(t)
        WHERE p."IsActive"
    ), siege AS (
        SELECT 'Castle Siege' AS name, days.day + make_time(s."Hour",s."Minute",0) AS starts
        FROM game JOIN config."GameConfiguration" g ON g."Id" = game.id
        JOIN config."CastleSiegeConfiguration" c ON c."Id" = g."CastleSiegeConfigurationId" AND c."Enabled"
        JOIN config."CastleSiegeStateScheduleEntry" s ON s."CastleSiegeConfigurationId" = c."Id" AND s."State" = 7
        JOIN days ON extract(dow FROM days.day) = s."DayOfWeek"
    ), all_starts AS (
        SELECT name, starts FROM openings UNION ALL SELECT name, starts FROM siege
    ), neighbors AS (
        SELECT *, lead(starts) OVER (ORDER BY starts, name) AS next_start FROM all_starts
    )
    SELECT (SELECT format('%s at %s, next start %s', name, starts, next_start) FROM neighbors
            WHERE next_start - starts < interval '10 minutes' LIMIT 1),
           (SELECT count(*) FROM days CROSS JOIN plugins
            WHERE daily <> (SELECT count(*) FROM openings WHERE openings.day = days.day AND openings.name = plugins.name)),
           (SELECT count(*) FROM siege)
    INTO conflict, missing_openings, siege_starts;
    IF conflict IS NOT NULL THEN RAISE EXCEPTION 'Competitive starts too close: %', conflict; END IF;
    IF missing_openings <> 0 OR siege_starts <> 2 THEN
        RAISE EXCEPTION 'Incorrect frequencies: % daily mismatches, % siege starts', missing_openings, siege_starts;
    END IF;
END
$test$;
