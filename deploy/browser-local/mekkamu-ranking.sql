BEGIN;
-- Both the list and the two personal positions come from one snapshot, before the top-25 cutoff.
CREATE OR REPLACE FUNCTION mu_plugins.character_leaderboard(actor uuid, selected smallint[], lvl uuid, mastery uuid, resets uuid)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
WITH RECURSIVE families(id, next_id, family, class_num) AS (
    SELECT c."Id", c."NextGenerationClassId", c."Number", c."Number"
    FROM config."CharacterClass" c
    WHERE NOT EXISTS (SELECT FROM config."CharacterClass" p WHERE p."NextGenerationClassId" = c."Id")
    UNION
    SELECT c."Id", c."NextGenerationClassId", f.family, c."Number"
    FROM families f JOIN config."CharacterClass" c ON c."Id" = f.next_id
), scores AS (
    SELECT c."Id" AS id, c."Name" AS name, f.family, f.class_num, c."MasterExperience" AS mxp, c."Experience" AS xp,
           coalesce(max(s."Value") FILTER (WHERE s."DefinitionId" = lvl), 0)::int AS level,
           coalesce(max(s."Value") FILTER (WHERE s."DefinitionId" = mastery), 0)::int AS ml,
           coalesce(max(s."Value") FILTER (WHERE s."DefinitionId" = resets), 0)::int AS r
    FROM data."Character" c
    JOIN data."Account" a ON a."Id" = c."AccountId"
    JOIN families f ON f.id = c."CharacterClassId"
    LEFT JOIN data."StatAttribute" s ON s."CharacterId" = c."Id" AND s."DefinitionId" IN (lvl, mastery, resets)
    WHERE NOT a."IsBot" AND NOT a."IsTemplate" AND a."State" NOT IN (1,2,3) AND c."CharacterStatus" = 0
    GROUP BY c."Id", f.family, f.class_num
), placed AS (
    SELECT *, row_number() OVER (ORDER BY r DESC, ml DESC, level DESC, mxp DESC, xp DESC, id) AS overall
    FROM scores
), ranked AS (
    SELECT *, row_number() OVER (PARTITION BY family ORDER BY overall) AS family_rank FROM placed
), leaders AS (
    SELECT * FROM ranked WHERE cardinality(selected) = 0 OR family = ANY(selected) ORDER BY overall LIMIT 25
)
SELECT jsonb_build_object(
    'ranking', coalesce((SELECT jsonb_agg(jsonb_build_object('name', name, 'classNumber', class_num, 'level', level, 'masterLevel', ml, 'resets', r) ORDER BY overall) FROM leaders), '[]'::jsonb),
    'own', (SELECT jsonb_build_object('overall', overall, 'family', family_rank) FROM ranked WHERE id = actor)
);
$$;
REVOKE ALL ON FUNCTION mu_plugins.character_leaderboard(uuid,smallint[],uuid,uuid,uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.character_leaderboard(uuid,smallint[],uuid,uuid,uuid) TO guild;
-- MekkaMU kill boards. The game records a player kill when it raises the killer's PK count, and a boss
-- kill for the character which dealt the most damage, with the points its configuration gave the boss
-- at that moment. Characters which leave the
-- character board (deleted, bots, banned, GMs) leave these boards too.
CREATE TABLE IF NOT EXISTS mu_plugins.pk_kill (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, killer uuid NOT NULL, victim uuid NOT NULL,
 killed_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS pk_kill_killer ON mu_plugins.pk_kill (killer, killed_at);
CREATE TABLE IF NOT EXISTS mu_plugins.boss_kill (
 id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, killer uuid NOT NULL, monster smallint NOT NULL,
 map smallint NOT NULL, points integer NOT NULL CHECK (points > 0), killed_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS boss_kill_killer ON mu_plugins.boss_kill (killer, killed_at);

CREATE OR REPLACE FUNCTION mu_plugins.record_pk(killer_id uuid, victim_id uuid)
RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS $$
INSERT INTO mu_plugins.pk_kill (killer, victim) VALUES (killer_id, victim_id);
$$;
CREATE OR REPLACE FUNCTION mu_plugins.record_boss_kill(killer_id uuid, monster_number smallint, map_number smallint, awarded integer)
RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS $$
INSERT INTO mu_plugins.boss_kill (killer, monster, map, points) SELECT killer_id, monster_number, map_number, awarded WHERE awarded > 0;
$$;

-- The week starts on Monday at midnight in São Paulo, like the weekly playtime reward.
CREATE OR REPLACE FUNCTION mu_plugins.kill_board_since(weekly boolean)
RETURNS timestamptz LANGUAGE sql STABLE SET search_path = pg_catalog AS $$
SELECT CASE WHEN weekly THEN date_trunc('week', now() AT TIME ZONE 'America/Sao_Paulo') AT TIME ZONE 'America/Sao_Paulo'
            ELSE '-infinity'::timestamptz END;
$$;

-- Shared shape of both boards: the top 25 and the actor's own place, ties share the position.
CREATE OR REPLACE FUNCTION mu_plugins.kill_board(actor uuid, scores jsonb)
RETURNS jsonb LANGUAGE sql STABLE SET search_path = pg_catalog AS $$
WITH entries AS (
    SELECT (e->>'id')::uuid AS id, (e->>'score')::bigint AS score, (e->>'kills')::bigint AS kills, (e->>'last')::timestamptz AS last_at
    FROM jsonb_array_elements(scores) e
), eligible AS (
    SELECT e.*, c."Name" AS name, k."Number" AS class_num, nullif(btrim(split_part(k."Name", '||', 1)), '') AS class_name
    FROM entries e
    JOIN data."Character" c ON c."Id" = e.id
    JOIN data."Account" a ON a."Id" = c."AccountId"
    JOIN config."CharacterClass" k ON k."Id" = c."CharacterClassId"
    WHERE NOT a."IsBot" AND NOT a."IsTemplate" AND a."State" NOT IN (1,2,3) AND c."CharacterStatus" = 0
), ranked AS (
    SELECT *, rank() OVER (ORDER BY score DESC) AS position FROM eligible
)
SELECT jsonb_build_object(
    'ranking', coalesce((SELECT jsonb_agg(jsonb_build_object('name', name, 'classNumber', class_num, 'className', class_name, 'score', score, 'kills', kills, 'position', position)
        ORDER BY position, last_at, name) FROM (SELECT * FROM ranked ORDER BY position, last_at, name LIMIT 25) top), '[]'::jsonb),
    'own', (SELECT jsonb_build_object('overall', position, 'score', score, 'kills', kills) FROM ranked WHERE id = actor)
);
$$;

CREATE OR REPLACE FUNCTION mu_plugins.pk_leaderboard(actor uuid, weekly boolean)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
SELECT mu_plugins.kill_board(actor, coalesce((
    SELECT jsonb_agg(jsonb_build_object('id', killer, 'score', kills, 'kills', kills, 'last', last_at)) FROM (
        SELECT killer, count(*) AS kills, max(killed_at) AS last_at FROM mu_plugins.pk_kill
        WHERE killed_at >= mu_plugins.kill_board_since(weekly) GROUP BY killer) k), '[]'::jsonb));
$$;

CREATE OR REPLACE FUNCTION mu_plugins.boss_leaderboard(actor uuid, weekly boolean)
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
SELECT mu_plugins.kill_board(actor, coalesce((
    SELECT jsonb_agg(jsonb_build_object('id', killer, 'score', points, 'kills', kills, 'last', last_at)) FROM (
        SELECT killer, sum(points) AS points, count(*) AS kills, max(killed_at) AS last_at FROM mu_plugins.boss_kill
        WHERE killed_at >= mu_plugins.kill_board_since(weekly) GROUP BY killer) k), '[]'::jsonb));
$$;

REVOKE ALL ON FUNCTION mu_plugins.record_pk(uuid,uuid), mu_plugins.record_boss_kill(uuid,smallint,smallint,integer),
    mu_plugins.kill_board(uuid,jsonb), mu_plugins.pk_leaderboard(uuid,boolean), mu_plugins.boss_leaderboard(uuid,boolean) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.record_pk(uuid,uuid), mu_plugins.record_boss_kill(uuid,smallint,smallint,integer),
    mu_plugins.pk_leaderboard(uuid,boolean), mu_plugins.boss_leaderboard(uuid,boolean) TO guild;
-- The portal reads the same boards.
DO $$ BEGIN
    IF EXISTS (SELECT FROM pg_roles WHERE rolname = 'mekka_portal') THEN
        GRANT USAGE ON SCHEMA mu_plugins TO mekka_portal;
        GRANT EXECUTE ON FUNCTION mu_plugins.pk_leaderboard(uuid,boolean), mu_plugins.boss_leaderboard(uuid,boolean) TO mekka_portal;
    END IF;
END $$;
COMMIT;
