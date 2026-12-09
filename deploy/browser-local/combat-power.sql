BEGIN;
-- Older three-opponent revisions remain readable until the seven-opponent board is ready.
CREATE TABLE IF NOT EXISTS mu_plugins.cp_reference (
    revision bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    profiles jsonb NOT NULL,
    captured_at timestamptz NOT NULL DEFAULT now(),
    active boolean NOT NULL DEFAULT false
);
ALTER TABLE mu_plugins.cp_reference DROP CONSTRAINT IF EXISTS cp_reference_profiles_check;
DO $migration$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_constraint WHERE conrelid='mu_plugins.cp_reference'::regclass
                   AND conname='cp_reference_profile_count') THEN
        ALTER TABLE mu_plugins.cp_reference ADD CONSTRAINT cp_reference_profile_count
            CHECK (jsonb_array_length(profiles) IN (3,7));
    END IF;
END $migration$;
CREATE UNIQUE INDEX IF NOT EXISTS cp_one_active ON mu_plugins.cp_reference(active) WHERE active;
CREATE SEQUENCE IF NOT EXISTS mu_plugins.cp_ticket;
CREATE TABLE IF NOT EXISTS mu_plugins.cp_dirty (
    actor uuid PRIMARY KEY REFERENCES data."Character"("Id") ON DELETE CASCADE,
    ticket bigint NOT NULL DEFAULT nextval('mu_plugins.cp_ticket')
);
CREATE TABLE IF NOT EXISTS mu_plugins.cp_score (
    revision bigint REFERENCES mu_plugins.cp_reference ON DELETE CASCADE,
    actor uuid REFERENCES data."Character"("Id") ON DELETE CASCADE,
    pvp double precision NOT NULL, pvm double precision NOT NULL,
    cp double precision GENERATED ALWAYS AS (pvp * 0.6 + pvm * 0.4) STORED,
    expires_at timestamptz, PRIMARY KEY (revision, actor)
);
CREATE INDEX IF NOT EXISTS cp_score_order ON mu_plugins.cp_score(revision,cp DESC);
CREATE INDEX IF NOT EXISTS cp_score_expiry ON mu_plugins.cp_score(expires_at) WHERE expires_at IS NOT NULL;

CREATE OR REPLACE VIEW mu_plugins.cp_eligible AS
SELECT c."Id" AS id, c."Name" AS name, c."CharacterClassId" AS class_id
FROM data."Character" c JOIN data."Account" a ON a."Id"=c."AccountId"
WHERE c."CharacterStatus"=0 AND NOT a."IsBot" AND NOT a."IsTemplate" AND a."State" NOT IN (1,2,3);

CREATE OR REPLACE FUNCTION mu_plugins.cp_loadout(actor uuid) RETURNS jsonb
LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog AS $$
SELECT jsonb_build_object('name',c."Name",'classId',c."CharacterClassId",
 'stats',coalesce((SELECT jsonb_object_agg(s."DefinitionId",s."Value") FROM data."StatAttribute" s
   WHERE s."CharacterId"=actor AND s."DefinitionId" IS NOT NULL),'{}'),
 'accountStats',coalesce((SELECT jsonb_object_agg(s."DefinitionId",s."Value") FROM data."StatAttribute" s
   WHERE s."AccountId"=c."AccountId" AND s."DefinitionId" IS NOT NULL),'{}'),
 'grants',coalesce((SELECT jsonb_agg(jsonb_build_object('id',g."AttributeId",'value',g."Value"))
   FROM data."AccountAttributeGrant" g WHERE g."AccountId"=c."AccountId" AND g."AttributeId" IS NOT NULL
   AND (g."ValidUntil" IS NULL OR g."ValidUntil">now())), '[]'),
 'skills',coalesce((SELECT jsonb_object_agg(s."SkillId",s."Level") FROM data."SkillEntry" s
   WHERE s."CharacterId"=actor AND s."SkillId" IS NOT NULL),'{}'),
 'gear',coalesce((SELECT jsonb_agg(jsonb_build_object('id',i."DefinitionId",'slot',i."ItemSlot",'level',i."Level",
   'durability',i."Durability",'skill',i."HasSkill",'sockets',i."SocketCount",'petXp',i."PetExperience",
   'options',coalesce((SELECT jsonb_agg(jsonb_build_object('id',o."ItemOptionId",'level',o."Level",'index',o."Index") ORDER BY o."Index", o."Id")
      FROM data."ItemOptionLink" o WHERE o."ItemId"=i."Id" AND o."ItemOptionId" IS NOT NULL),'[]'),
   'sets',coalesce((SELECT jsonb_agg(s."ItemOfItemSetId") FROM data."ItemItemOfItemSet" s WHERE s."ItemId"=i."Id"),'[]')) ORDER BY i."ItemSlot")
   FROM data."Item" i WHERE i."ItemStorageId"=c."InventoryId" AND i."ItemSlot" BETWEEN 0 AND 11 AND i."DefinitionId" IS NOT NULL
   AND (i."ExpiresAt" IS NULL OR i."ExpiresAt">now())), '[]'),
 'expiresAt',least((SELECT min(i."ExpiresAt") FROM data."Item" i WHERE i."ItemStorageId"=c."InventoryId"
    AND i."ItemSlot" BETWEEN 0 AND 11 AND i."ExpiresAt">now()),(SELECT min(g."ValidUntil") FROM data."AccountAttributeGrant" g
    WHERE g."AccountId"=c."AccountId" AND g."ValidUntil">now())))
FROM data."Character" c WHERE c."Id"=actor;
$$;

DROP FUNCTION IF EXISTS mu_plugins.cp_capture(text,text,text);
CREATE OR REPLACE FUNCTION mu_plugins.cp_capture(VARIADIC models text[]) RETURNS bigint
LANGUAGE plpgsql SET search_path=pg_catalog AS $$
DECLARE snapshots jsonb; family_count integer; new_revision bigint;
BEGIN
    PERFORM pg_advisory_xact_lock(20421,60);
    IF cardinality(models) IS DISTINCT FROM 7 THEN
        RAISE EXCEPTION 'Choose one character from each of the seven class families' USING ERRCODE='22023';
    END IF;
    -- Recapture equipment and learned skills while preserving the fixed level and attributes of each opponent.
    WITH roster AS (
        SELECT profiles FROM mu_plugins.cp_reference WHERE jsonb_array_length(profiles)=7 ORDER BY revision DESC LIMIT 1
    ), builds AS (
        SELECT cc."Number"/4 AS family, mu_plugins.cp_loadout(c."Id") AS build FROM unnest(models) n
        JOIN data."Character" c ON lower(c."Name")=lower(n)
        JOIN config."CharacterClass" cc ON cc."Id"=c."CharacterClassId"
    )
    SELECT jsonb_agg(r.profile || jsonb_build_object('name',b.build->'name','gear',b.build->'gear','skills',b.build->'skills')
                     ORDER BY r.ord), count(DISTINCT b.family) INTO snapshots, family_count
      FROM roster CROSS JOIN LATERAL jsonb_array_elements(profiles) WITH ORDINALITY r(profile,ord)
      JOIN config."CharacterClass" cc ON cc."Id"=(r.profile->>'classId')::uuid
      JOIN builds b ON b.family=cc."Number"/4;
    IF jsonb_array_length(snapshots) IS DISTINCT FROM 7 OR family_count<>7 THEN
        RAISE EXCEPTION 'A reference character is missing, ambiguous or repeats a class family' USING ERRCODE='22023';
    END IF;
    INSERT INTO mu_plugins.cp_reference(profiles) VALUES(snapshots) RETURNING revision INTO new_revision;
    INSERT INTO mu_plugins.cp_dirty(actor) SELECT id FROM mu_plugins.cp_eligible ORDER BY id
        ON CONFLICT(actor) DO UPDATE SET ticket=EXCLUDED.ticket;
    RETURN new_revision;
END $$;

-- Collect changes at persistence time. The worker consumes unique characters, off the game thread.
CREATE OR REPLACE FUNCTION mu_plugins.cp_mark(actors uuid[]) RETURNS void
LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog AS $$
INSERT INTO mu_plugins.cp_dirty(actor) SELECT id FROM mu_plugins.cp_eligible WHERE id=ANY(actors) ORDER BY id
ON CONFLICT(actor) DO UPDATE SET ticket=EXCLUDED.ticket
$$;
CREATE OR REPLACE FUNCTION mu_plugins.cp_changed() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE ids uuid[];
BEGIN
    CASE TG_TABLE_NAME
    WHEN 'Character' THEN ids:=ARRAY[NEW."Id"];
    WHEN 'Account' THEN ids:=ARRAY(SELECT "Id" FROM data."Character" WHERE "AccountId"=NEW."Id");
    WHEN 'SkillEntry' THEN ids:=ARRAY[OLD."CharacterId",NEW."CharacterId"];
    WHEN 'StatAttribute' THEN
        IF NOT EXISTS (SELECT FROM config."AttributeDefinition" d WHERE d."Id" IN (OLD."DefinitionId", NEW."DefinitionId")
          AND d."Designation" NOT IN ('Current Health','Current Mana','Current Shield','Current Ability','Nearby party member count',
          'Flag, if the character is located in a safezone of a game map','Flag, if the character is resting (sitting, leaning or hanging)')) THEN RETURN NULL; END IF;
        ids:=ARRAY[OLD."CharacterId",NEW."CharacterId"] || ARRAY(SELECT "Id" FROM data."Character" WHERE "AccountId" IN (OLD."AccountId",NEW."AccountId"));
    WHEN 'AccountAttributeGrant' THEN ids:=ARRAY(SELECT "Id" FROM data."Character" WHERE "AccountId" IN (OLD."AccountId",NEW."AccountId"));
    WHEN 'Item' THEN ids:=ARRAY(SELECT "Id" FROM data."Character" WHERE
        ("InventoryId"=OLD."ItemStorageId" AND OLD."ItemSlot" BETWEEN 0 AND 11)
        OR ("InventoryId"=NEW."ItemStorageId" AND NEW."ItemSlot" BETWEEN 0 AND 11));
    ELSE ids:=ARRAY(SELECT c."Id" FROM data."Character" c JOIN data."Item" i ON i."ItemStorageId"=c."InventoryId"
        WHERE i."Id" IN (OLD."ItemId",NEW."ItemId") AND i."ItemSlot" BETWEEN 0 AND 11);
    END CASE;
    PERFORM mu_plugins.cp_mark(ids);
    RETURN NULL;
END $$;
DO $triggers$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['Character','Account','SkillEntry','StatAttribute','Item','ItemOptionLink','ItemItemOfItemSet','AccountAttributeGrant'] LOOP
        EXECUTE format('CREATE OR REPLACE TRIGGER cp_dirty AFTER %s ON data.%I FOR EACH ROW EXECUTE FUNCTION mu_plugins.cp_changed()',
           CASE t WHEN 'Character' THEN 'INSERT OR UPDATE OF "CharacterClassId","AccountId","CharacterStatus","InventoryId"'
           WHEN 'Account' THEN 'UPDATE OF "State","IsBot","IsTemplate"'
           WHEN 'Item' THEN 'INSERT OR DELETE OR UPDATE OF "ItemSlot","Durability","ItemStorageId","DefinitionId","HasSkill","Level","SocketCount","PetExperience","ExpiresAt"'
           ELSE 'INSERT OR UPDATE OR DELETE' END,t);
    END LOOP;
END $triggers$;

-- Preserve the last complete board throughout a calibration, including concurrent writes.
CREATE OR REPLACE FUNCTION mu_plugins.cp_publish(v bigint) RETURNS void
LANGUAGE plpgsql SET search_path=pg_catalog AS $$
BEGIN
 IF EXISTS (SELECT FROM mu_plugins.cp_reference r WHERE r.revision=v AND NOT r.active
    AND NOT EXISTS (SELECT FROM mu_plugins.cp_reference newer WHERE newer.revision>v)
    AND NOT EXISTS (SELECT FROM mu_plugins.cp_eligible e WHERE NOT EXISTS
       (SELECT FROM mu_plugins.cp_score s WHERE s.revision=v AND s.actor=e.id))) THEN
    UPDATE mu_plugins.cp_reference SET active=false WHERE active;
    UPDATE mu_plugins.cp_reference SET active=true WHERE revision=v;
 END IF;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.cp_publish(bigint) FROM PUBLIC;

CREATE OR REPLACE FUNCTION mu_plugins.combat_leaderboard(actor uuid, selected smallint[])
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog AS $$
WITH RECURSIVE family(id,next_id,base,number) AS (
 SELECT c."Id",c."NextGenerationClassId",c."Number",c."Number" FROM config."CharacterClass" c
 WHERE NOT EXISTS(SELECT FROM config."CharacterClass" p WHERE p."NextGenerationClassId"=c."Id")
 UNION SELECT c."Id",c."NextGenerationClassId",f.base,c."Number" FROM family f JOIN config."CharacterClass" c ON c."Id"=f.next_id
), placed AS (
 SELECT e.id,e.name,f.base,f.number,s.cp,rank() OVER (ORDER BY s.cp DESC) AS overall,
    rank() OVER (PARTITION BY f.base ORDER BY s.cp DESC) AS family
 FROM mu_plugins.cp_score s JOIN mu_plugins.cp_reference v ON v.revision=s.revision AND v.active
 JOIN mu_plugins.cp_eligible e ON e.id=s.actor JOIN family f ON f.id=e.class_id
), leaders AS (
 SELECT *,rank() OVER (ORDER BY cp DESC) AS position FROM placed WHERE cardinality(selected)=0 OR base=ANY(selected)
 ORDER BY cp DESC,id LIMIT 25
)
SELECT jsonb_build_object('ranking',coalesce((SELECT jsonb_agg(jsonb_build_object('name',name,'classNumber',number,'cp',trunc(cp),'position',position) ORDER BY cp DESC,id) FROM leaders),'[]'),
 'own',(SELECT jsonb_build_object('overall',overall,'family',family,'cp',trunc(cp)) FROM placed WHERE id=actor));
$$;
-- The HUD reads one published score by primary key, independently of the top 25.
CREATE OR REPLACE FUNCTION mu_plugins.character_combat_power(character_id uuid)
RETURNS double precision LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog AS $$
SELECT trunc(s.cp) FROM mu_plugins.cp_reference r JOIN mu_plugins.cp_score s USING(revision)
JOIN mu_plugins.cp_eligible e ON e.id=s.actor WHERE r.active AND s.actor=character_id;
$$;
-- MekkaMU guild ranking: a guild's CP is the sum of its members' published scores (characters
-- the CP board leaves out add nothing), its members are all of them (status 2 is the guild master),
-- and the castle owner rides along.
CREATE OR REPLACE FUNCTION mu_plugins.guild_leaderboard()
RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path=pg_catalog AS $$
WITH scores AS (
 SELECT s.actor,s.cp FROM mu_plugins.cp_score s JOIN mu_plugins.cp_reference v ON v.revision=s.revision AND v.active
 JOIN mu_plugins.cp_eligible e ON e.id=s.actor
), guilds AS (
 SELECT g."Id" AS id,g."Name" AS name,count(m."Id")::int AS members,coalesce(sum(s.cp),0) AS cp,
  max(c."Name") FILTER (WHERE m."Status"=2) AS master
 FROM guild."Guild" g LEFT JOIN guild."GuildMember" m ON m."GuildId"=g."Id"
 LEFT JOIN data."Character" c ON c."Id"=m."Id" LEFT JOIN scores s ON s.actor=m."Id"
 GROUP BY g."Id",g."Name"
), ranked AS (
 SELECT *,rank() OVER (ORDER BY cp DESC) AS position FROM guilds
)
SELECT jsonb_build_object(
 'ranking',coalesce((SELECT jsonb_agg(jsonb_build_object('name',name,'cp',trunc(cp),'members',members,'master',master,'position',position) ORDER BY cp DESC,name)
   FROM (SELECT * FROM ranked ORDER BY cp DESC,name LIMIT 50) top),'[]'),
 'castleOwner',(SELECT jsonb_build_object('name',r.name,'cp',trunc(r.cp),'members',r.members,'master',r.master,'position',r.position)
   FROM data."CastleSiegeData" d JOIN ranked r ON r.id=d."OwnerGuildId" WHERE d."IsOccupied" LIMIT 1));
$$;
REVOKE ALL ON FUNCTION mu_plugins.guild_leaderboard() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.guild_leaderboard() TO guild;
-- The portal reads the same board.
DO $$ BEGIN
    IF EXISTS (SELECT FROM pg_roles WHERE rolname='mekka_portal') THEN
        GRANT USAGE ON SCHEMA mu_plugins TO mekka_portal;
        GRANT EXECUTE ON FUNCTION mu_plugins.guild_leaderboard() TO mekka_portal;
    END IF;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.character_combat_power(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.character_combat_power(uuid) TO guild;
REVOKE ALL ON FUNCTION mu_plugins.cp_capture(text[]), mu_plugins.cp_loadout(uuid), mu_plugins.cp_mark(uuid[]), mu_plugins.cp_changed(),mu_plugins.combat_leaderboard(uuid,smallint[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.combat_leaderboard(uuid,smallint[]) TO guild;
-- The portal's CP page reads the in-game board (without an own character).
DO $$ BEGIN
    IF EXISTS (SELECT FROM pg_roles WHERE rolname='mekka_portal') THEN
        GRANT EXECUTE ON FUNCTION mu_plugins.combat_leaderboard(uuid,smallint[]) TO mekka_portal;
    END IF;
END $$;
DO $$ BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname='mekkamu_cp') THEN CREATE ROLE mekkamu_cp NOLOGIN; END IF;
END $$;
\getenv cp_password CP_DB_PASSWORD
\if :{?cp_password}
ALTER ROLE mekkamu_cp LOGIN PASSWORD :'cp_password';
\endif
GRANT SELECT ON data."ItemStorage",data."Item",data."ItemOptionLink",data."ItemItemOfItemSet" TO mekkamu_cp;
GRANT USAGE ON SCHEMA data,config,mu_plugins TO mekkamu_cp;
GRANT SELECT ON ALL TABLES IN SCHEMA config TO mekkamu_cp;
GRANT SELECT ON mu_plugins.cp_eligible TO mekkamu_cp;
GRANT EXECUTE ON FUNCTION mu_plugins.cp_publish(bigint), mu_plugins.cp_loadout(uuid) TO mekkamu_cp;
GRANT SELECT,INSERT,UPDATE,DELETE ON mu_plugins.cp_score, mu_plugins.cp_dirty, mu_plugins.cp_reference TO mekkamu_cp;
GRANT USAGE ON SEQUENCE mu_plugins.cp_ticket,mu_plugins.cp_reference_revision_seq TO mekkamu_cp;
COMMIT;
