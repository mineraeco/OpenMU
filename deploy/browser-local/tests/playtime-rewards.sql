BEGIN;
DO $qa$
DECLARE owner uuid; actor uuid; anchor timestamptz; r jsonb; start_queue integer; last_day date:=(now() AT TIME ZONE 'America/Sao_Paulo')::date; monday date:=last_day-(extract(isodow FROM last_day)::int-1); before_qty integer;
BEGIN
 SELECT c."Id",c."AccountId" INTO STRICT actor,owner FROM data."Character" c WHERE c."AccountId" IS NOT NULL LIMIT 1;
 -- Rehearsal only, always rolled back.
 DELETE FROM mu_plugins.login_reward WHERE account_id=owner;
 DELETE FROM mu_plugins.play_day WHERE account_id=owner;
 DELETE FROM mu_plugins.play_clock WHERE account_id=owner;
 DELETE FROM mu_plugins.play_claim WHERE account_id=owner;
 SELECT count(*) INTO start_queue FROM data."WaitingItem" WHERE "CharacterId"=actor;
 anchor:=(monday-7)::timestamp AT TIME ZONE 'America/Sao_Paulo';
 PERFORM mu_plugins.credit_play(owner,anchor-interval '45 sec',anchor+interval '15 sec');
 PERFORM mu_plugins.credit_play(owner,anchor-interval '45 sec',anchor+interval '15 sec');
 IF (SELECT seconds FROM mu_plugins.play_day WHERE account_id=owner AND day=monday-8)<>45 OR
 (SELECT seconds FROM mu_plugins.play_day WHERE account_id=owner AND day=monday-7)<>15 THEN RAISE EXCEPTION 'midnight or duplicate error'; END IF;
 r:=mu_plugins.play_rewards(owner,actor,30,'life');IF r->>'result'<>'locked' THEN RAISE EXCEPTION 'early claim'; END IF;
 INSERT INTO mu_plugins.play_day VALUES(owner,last_day,36000);
 FOREACH before_qty IN ARRAY ARRAY[30,60,120,240,600] LOOP
   r:=mu_plugins.play_rewards(owner,actor,before_qty,'bless');IF r->>'result'<>'delivered' THEN RAISE EXCEPTION 'no claim %',before_qty; END IF;
   r:=mu_plugins.play_rewards(owner,actor,before_qty,'soul');IF r->>'result'<>'claimed' THEN RAISE EXCEPTION 'duplicate %',before_qty; END IF;
 END LOOP;
 IF (SELECT count(*) FROM data."WaitingItem" WHERE "CharacterId"=actor)<>start_queue+5 OR jsonb_array_length(r->'claimed')<>5 OR jsonb_array_length(r->'pending')<5 THEN RAISE EXCEPTION 'delivery mismatch'; END IF;
 IF NOT EXISTS(SELECT FROM data."CashShopCoinGrant" WHERE "AccountId"=owner AND "Amount"=200 AND "Reference"='playtime/'||owner||'/'||monday) THEN RAISE EXCEPTION 'weekly WCoin'; END IF;
 IF EXISTS (SELECT FROM mu_plugins.play_claim c JOIN config."ItemDefinition" d ON d."Id"=c.item_id
     WHERE c.account_id=owner AND (d."Number",c.quantity)<>(CASE threshold_minutes WHEN 30 THEN 15 WHEN 60 THEN 14 WHEN 120 THEN 16 ELSE 13 END,CASE threshold_minutes WHEN 240 THEN 2 ELSE 1 END)) THEN RAISE EXCEPTION 'daily items'; END IF;
 FOR before_qty IN 1..7 LOOP
   UPDATE mu_plugins.login_reward SET day=day-1 WHERE account_id=owner;
   r:=mu_plugins.play_rewards(owner,actor,-before_qty,'');
   IF r->>'result'<>'delivered' OR (r->>'loginDays')::int<>before_qty OR (r->>'loginReady')::bool THEN RAISE EXCEPTION 'login claim %: %',before_qty,r; END IF;
   IF before_qty=1 AND (SELECT "Money" FROM data."ItemStorage" WHERE "Id"=(r->>'zenBox')::uuid)<>1000000 THEN RAISE EXCEPTION 'Zen'; END IF;
   IF mu_plugins.play_rewards(owner,actor,-before_qty,'')->>'result'<>'claimed' THEN RAISE EXCEPTION 'duplicate login day'; END IF;
   IF before_qty<7 AND mu_plugins.play_rewards(owner,actor,-before_qty-1,'')->>'result'<>'locked' THEN RAISE EXCEPTION 'two awards today'; END IF;
 END LOOP;
 IF (SELECT count(*) FROM data."WaitingItem" w JOIN data."Item" i ON i."Id"=w."ItemId" JOIN config."ItemDefinition" d ON d."Id"=i."DefinitionId"
     JOIN mu_plugins.reward_delivery q ON q.waiting_id=w."Id" WHERE w."CharacterId"=actor AND (d."Group",d."Number",i."Level")=(14,11,12))<>2 THEN RAISE EXCEPTION 'two +5 boxes'; END IF;
 BEGIN PERFORM mu_plugins.play_rewards(gen_random_uuid(),actor,30,'soul');RAISE EXCEPTION 'accepted other account'; EXCEPTION WHEN no_data_found THEN NULL; END;
END $qa$;
ROLLBACK;
SELECT 'rewards-ok';
