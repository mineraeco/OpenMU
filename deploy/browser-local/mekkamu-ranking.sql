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
COMMIT;
