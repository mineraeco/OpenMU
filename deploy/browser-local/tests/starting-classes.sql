BEGIN;
DO $test$
DECLARE
    owner uuid := gen_random_uuid();
    login text := substr(owner::text,1,8);
    classes smallint[];
BEGIN
    INSERT INTO data."Account" ("Id","LoginName","PasswordHash","SecurityCode","EMail","RegistrationDate","State","TimeZone","VaultPassword","IsVaultExtended")
    VALUES (owner,login,'','',login || '@example.invalid',now(),0,0,'',false);
    -- Account imports can supply an unlock before the initial grants are applied.
    INSERT INTO data."AccountCharacterClass" ("AccountId","CharacterClassId")
    SELECT owner, c."Id" FROM mu_plugins.starting_character_classes s
    JOIN config."CharacterClass" c USING ("Id") WHERE c."Number"=12;
    SET CONSTRAINTS ALL IMMEDIATE;
    SELECT array_agg(c."Number" ORDER BY c."Number") INTO classes
    FROM data."AccountCharacterClass" x JOIN config."CharacterClass" c ON c."Id"=x."CharacterClassId"
    WHERE x."AccountId"=owner AND c."IsActive" AND c."CanGetCreated" AND c."LevelRequirementByCreation"=0;
    IF classes IS DISTINCT FROM ARRAY[12,16,20,24]::smallint[] THEN
        RAISE EXCEPTION 'Unexpected classes for an empty account: %', classes;
    END IF;
    IF EXISTS (SELECT FROM data."Account" a CROSS JOIN mu_plugins.starting_character_classes s
               WHERE NOT EXISTS (SELECT FROM data."AccountCharacterClass" x
                                 WHERE x."AccountId"=a."Id" AND x."CharacterClassId"=s."Id")) THEN
        RAISE EXCEPTION 'Missing starting class on an existing account';
    END IF;
END $test$;
ROLLBACK;
