-- Run against an initialized local board. All fixture changes are rolled back.
BEGIN;
DO $test$
DECLARE
    first_actor uuid; second_actor uuid; first_name text;
    expected numeric; guild_id uuid := md5('mekka/test/guild-leaderboard')::uuid;
    board jsonb; row jsonb;
BEGIN
    SELECT s.actor,e.name INTO STRICT first_actor,first_name
      FROM mu_plugins.cp_score s JOIN mu_plugins.cp_reference v ON v.revision=s.revision AND v.active
      JOIN mu_plugins.cp_eligible e ON e.id=s.actor
      WHERE NOT EXISTS (SELECT FROM guild."GuildMember" m WHERE m."Id"=s.actor)
      ORDER BY s.cp DESC,s.actor LIMIT 1;
    SELECT s.actor INTO STRICT second_actor
      FROM mu_plugins.cp_score s JOIN mu_plugins.cp_reference v ON v.revision=s.revision AND v.active
      JOIN mu_plugins.cp_eligible e ON e.id=s.actor
      WHERE NOT EXISTS (SELECT FROM guild."GuildMember" m WHERE m."Id"=s.actor) AND s.actor<>first_actor
      ORDER BY s.cp DESC,s.actor LIMIT 1;
    SELECT trunc(sum(s.cp)) INTO STRICT expected
      FROM mu_plugins.cp_score s JOIN mu_plugins.cp_reference v ON v.revision=s.revision AND v.active
      WHERE s.actor IN (first_actor,second_actor);

    INSERT INTO guild."Guild"("Id","Name","Score") VALUES (guild_id,'zzTestGd',0);
    INSERT INTO guild."GuildMember"("Id","GuildId","Status") VALUES (first_actor,guild_id,2),(second_actor,guild_id,0);

    board:=mu_plugins.guild_leaderboard();
    SELECT r INTO row FROM jsonb_array_elements(board->'ranking') r WHERE r->>'name'='zzTestGd';
    IF row IS NULL OR (row->>'cp')::numeric<>expected OR (row->>'members')::int<>2 OR row->>'master'<>first_name THEN
        RAISE EXCEPTION 'Unexpected guild row %', row;
    END IF;
    IF EXISTS (SELECT FROM jsonb_array_elements(board->'ranking') WITH ORDINALITY r(g,ord)
               JOIN jsonb_array_elements(board->'ranking') WITH ORDINALITY n(h,nord) ON nord=ord+1
               WHERE (g->>'cp')::numeric<(h->>'cp')::numeric) THEN
        RAISE EXCEPTION 'Guilds are not ordered by CP';
    END IF;

    UPDATE data."CastleSiegeData" SET "OwnerGuildId"=guild_id,"IsOccupied"=true;
    IF mu_plugins.guild_leaderboard()->'castleOwner'->>'name' IS DISTINCT FROM 'zzTestGd' THEN
        RAISE EXCEPTION 'The castle owner is missing';
    END IF;
    UPDATE data."CastleSiegeData" SET "IsOccupied"=false;
    IF mu_plugins.guild_leaderboard()->'castleOwner' <> 'null'::jsonb THEN
        RAISE EXCEPTION 'An unoccupied castle has an owner';
    END IF;
END
$test$;
ROLLBACK;
