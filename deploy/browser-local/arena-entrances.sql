-- The web client reads these same [x, y, width, height] rectangles from server.json.
CREATE FUNCTION pg_temp.open_arena_entrances(terrain bytea, entrances jsonb) RETURNS bytea
LANGUAGE plpgsql AS $body$
DECLARE
    gate jsonb;
    tile_x integer;
    tile_y integer;
    tile_offset integer;
BEGIN
    IF octet_length(terrain) IS DISTINCT FROM 65539 THEN
        RAISE EXCEPTION 'Unexpected Arena terrain format (expected 256 by 256 with a 3-byte header)';
    END IF;
    FOR gate IN SELECT value FROM jsonb_array_elements(entrances) LOOP
        FOR tile_y IN (gate->>1)::integer .. (gate->>1)::integer + (gate->>3)::integer - 1 LOOP
            FOR tile_x IN (gate->>0)::integer .. (gate->>0)::integer + (gate->>2)::integer - 1 LOOP
                IF tile_x NOT BETWEEN 0 AND 255 OR tile_y NOT BETWEEN 0 AND 255 THEN
                    RAISE EXCEPTION 'Arena entrance outside terrain: %', gate;
                END IF;
                tile_offset := 3 + tile_y * 256 + tile_x;
                terrain := set_byte(terrain, tile_offset, get_byte(terrain, tile_offset) & ~4);
            END LOOP;
        END LOOP;
    END LOOP;
    RETURN terrain;
END $body$;

WITH patched AS MATERIALIZED (
    SELECT "Id", pg_temp.open_arena_entrances("TerrainData", :'manifest'::jsonb->'arenaEntrances') AS terrain
    FROM config."GameMapDefinition"
    WHERE "Number" = 6 AND "IsActive"
      AND "GameConfigurationId" IN (SELECT "GameConfigurationId" FROM config."GameServerDefinition")
    FOR UPDATE
), changed AS (
    UPDATE config."GameMapDefinition" m SET "TerrainData" = p.terrain
    FROM patched p WHERE p."Id" = m."Id" AND p.terrain IS DISTINCT FROM m."TerrainData"
    RETURNING m."Id"
)
SELECT count(*) FROM changed;
