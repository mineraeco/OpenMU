-- Run against an initialized local board. All fixture changes are rolled back.
BEGIN;
DO $test$
DECLARE
    models text[]; invalid_models text[];
    old_version bigint; next_version bigint; saved jsonb;
    test_actor uuid; owner_id uuid; family_id smallint;
    board jsonb; filtered jsonb;
    level_id uuid := '560931ad-0901-4342-b7f4-fd2e2fcc0563';
    reset_id uuid := '89a891a7-f9f9-4ab5-af36-12056e53a5f7';
    master_id uuid := '70cd8c10-391a-4c51-9aa4-a854600e3a9f';
BEGIN
    SELECT revision INTO STRICT old_version FROM mu_plugins.cp_reference WHERE active;
    SELECT array_agg(p->>'name' ORDER BY ord) INTO models FROM mu_plugins.cp_reference,
      LATERAL jsonb_array_elements(profiles) WITH ORDINALITY r(p,ord) WHERE active;
    SELECT e.id,c."AccountId" INTO STRICT test_actor,owner_id
      FROM mu_plugins.cp_eligible e JOIN data."Character" c ON e.id=c."Id"
      WHERE e.name=ANY(models) ORDER BY e.id LIMIT 1;
    invalid_models:=models;
    invalid_models[1]:=models[2];
    BEGIN
        PERFORM mu_plugins.cp_capture(VARIADIC invalid_models);
        RAISE EXCEPTION 'Duplicate class family accepted';
    EXCEPTION WHEN invalid_parameter_value THEN NULL;
    END;
    SELECT mu_plugins.cp_capture(VARIADIC models) INTO next_version;
    SELECT profiles INTO saved FROM mu_plugins.cp_reference WHERE revision=next_version;
    IF jsonb_array_length(saved)<>7 OR EXISTS (
        SELECT FROM jsonb_array_elements(saved) p WHERE (p->'stats'->>level_id::text)::int<>400
          OR (SELECT sum(value::numeric) FROM jsonb_each_text(p->'stats') s
              JOIN config."AttributeDefinition" d ON d."Id"=s.key::uuid
              WHERE d."Designation" IN ('Base Strength','Base Agility','Base Vitality','Base Energy','Base Leadership'))
             IS DISTINCT FROM 15000
    ) THEN RAISE EXCEPTION 'Invalid fixed level or point budget'; END IF;
    PERFORM mu_plugins.cp_publish(next_version);
    IF NOT EXISTS (SELECT FROM mu_plugins.cp_reference WHERE active AND revision=old_version) THEN
        RAISE EXCEPTION 'Partial recalibration replaced the live board';
    END IF;
    DELETE FROM mu_plugins.cp_dirty WHERE cp_dirty.actor=test_actor;
    UPDATE data."StatAttribute" SET "Value"="Value"+1 WHERE "CharacterId"=test_actor AND "DefinitionId"=level_id;
    IF NOT FOUND OR NOT EXISTS (SELECT FROM mu_plugins.cp_dirty d WHERE d.actor=test_actor) OR
       NOT EXISTS (SELECT FROM mu_plugins.cp_reference WHERE revision=next_version AND profiles=saved) THEN
        RAISE EXCEPTION 'Character update did not preserve the reference and invalidate its own score';
    END IF;
    UPDATE mu_plugins.cp_score SET pvp=98765432.9999,pvm=98765432.9999 WHERE revision=old_version AND actor=test_actor;
    board:=mu_plugins.combat_leaderboard(test_actor,'{}');
    IF mu_plugins.character_combat_power(test_actor) IS DISTINCT FROM 98765432 OR
      (board->'own'->>'cp')::numeric IS DISTINCT FROM 98765432 OR
      (board->'ranking'->0->>'cp')::numeric IS DISTINCT FROM 98765432 THEN
        RAISE EXCEPTION 'The HUD, personal placement and public ranking must all truncate the published score';
    END IF;
    IF jsonb_array_length(board->'ranking')<>25 OR (board->'own'->>'overall')::int IS NULL THEN
        RAISE EXCEPTION 'Missing list or personal position';
    END IF;
    SELECT "Number" INTO family_id FROM config."CharacterClass" WHERE "Number"=4 LIMIT 1;
    filtered:=mu_plugins.combat_leaderboard(test_actor,ARRAY[family_id]);
    IF filtered->'own'<>board->'own' OR EXISTS (SELECT FROM jsonb_array_elements(filtered->'ranking') x
      WHERE (x->>'classNumber')::int NOT IN (4,5,6,7)) THEN RAISE EXCEPTION 'Invalid family filter'; END IF;
    UPDATE data."Account" SET "State"=2 WHERE "Id"=owner_id;
    IF mu_plugins.character_combat_power(test_actor) IS NOT NULL OR
       (mu_plugins.combat_leaderboard(test_actor,'{}')->'own') <> 'null'::jsonb OR
       (mu_plugins.character_leaderboard(test_actor,'{}',level_id,master_id,reset_id)->'own') <> 'null'::jsonb THEN
        RAISE EXCEPTION 'Administrative account present in a public board';
    END IF;
    -- A GM may still supply a reference snapshot after disappearing from the board.
    PERFORM mu_plugins.cp_capture(VARIADIC models);
END $test$;
ROLLBACK;
