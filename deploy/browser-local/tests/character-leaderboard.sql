BEGIN;
DO $test$
DECLARE
    owner uuid := gen_random_uuid();
    prefix text := substr(replace(owner::text, '-', ''), 1, 7);
    level_id uuid := '560931ad-0901-4342-b7f4-fd2e2fcc0563';
    master_id uuid := '70cd8c10-391a-4c51-9aa4-a854600e3a9f';
    reset_id uuid := '89a891a7-f9f9-4ab5-af36-12056e53a5f7';
    actor uuid;
    gm uuid;
    board jsonb;
    filtered jsonb;
BEGIN
    INSERT INTO data."Account" ("Id","LoginName","PasswordHash","SecurityCode","EMail","RegistrationDate","State","TimeZone","VaultPassword","IsVaultExtended")
    VALUES (owner,prefix,'','','rank-' || prefix || '@example.invalid',now(),0,0,'',false);
    -- Thirty warriors across their evolutions, two wizards ahead of them and one unranked GM.
    INSERT INTO data."Character" ("Id","Name","AccountId","CharacterClassId","CharacterSlot","CreateDate","Experience","MasterExperience",
        "LevelUpPoints","MasterLevelUpPoints","PositionX","PositionY","PlayerKillCount","StateRemainingSeconds","State","CharacterStatus","Pose",
        "UsedFruitPoints","UsedNegFruitPoints","InventoryExtensions")
    SELECT gen_random_uuid(),prefix || n,owner,
        (SELECT "Id" FROM config."CharacterClass" WHERE "Number" = CASE WHEN n <= 2 THEN 0 WHEN n % 2 = 0 THEN 7 ELSE 4 END LIMIT 1),
        n,now(),CASE WHEN n <= 2 THEN 2 ELSE 1 END,0,0,0,0,0,0,0,0,CASE WHEN n = 33 THEN 1 ELSE 0 END,0,0,0,0
    FROM generate_series(1,33) n;
    INSERT INTO data."StatAttribute" ("Id","CharacterId","DefinitionId","Value")
    SELECT gen_random_uuid(),"Id",reset_id,100000000 FROM data."Character" WHERE "AccountId" = owner;
    SELECT "Id" INTO STRICT actor FROM data."Character"
    WHERE "AccountId" = owner AND "Experience" = 1 AND "CharacterStatus" = 0 ORDER BY "Id" DESC LIMIT 1;
    SELECT "Id" INTO STRICT gm FROM data."Character" WHERE "AccountId" = owner AND "CharacterStatus" <> 0;
    board := mu_plugins.character_leaderboard(actor,'{}',level_id,master_id,reset_id);
    filtered := mu_plugins.character_leaderboard(actor,ARRAY[4]::smallint[],level_id,master_id,reset_id);
    IF board->'own' <> '{"overall":32,"family":30}' OR filtered->'own' <> board->'own'
       OR board->'ranking'->0->'classNumber' IS DISTINCT FROM '0'::jsonb
       OR EXISTS (SELECT FROM jsonb_array_elements(filtered->'ranking') entry WHERE (entry->>'classNumber')::int NOT IN (4,7) OR entry->'classNumber' IS NULL)
       OR jsonb_array_length(board->'ranking') <> 25 OR jsonb_array_length(filtered->'ranking') <> 25
       OR filtered->'ranking' @> jsonb_build_array(jsonb_build_object('name',(SELECT "Name" FROM data."Character" WHERE "Id" = actor)))
       OR (mu_plugins.character_leaderboard(gm,'{}',level_id,master_id,reset_id)->'own') <> 'null'::jsonb THEN
        RAISE EXCEPTION 'Unexpected leaderboard placements: %', board->'own';
    END IF;
    filtered := mu_plugins.character_leaderboard(actor,ARRAY[0]::smallint[],level_id,master_id,reset_id);
    IF filtered->'own' <> board->'own' OR filtered->'ranking'->0->>'name' NOT IN (prefix || '1',prefix || '2') THEN
        RAISE EXCEPTION 'Browsing another family changed eligibility or own placement';
    END IF;
END $test$;
ROLLBACK;
