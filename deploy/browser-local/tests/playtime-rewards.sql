BEGIN;
DO $qa$
DECLARE owner uuid; actor uuid; anchor timestamptz; r jsonb; start_queue integer; last_day date:=(now() AT TIME ZONE 'America/Sao_Paulo')::date; monday date:=last_day-(extract(isodow FROM last_day)::int-1); before_qty integer;
 vip_attribute constant uuid := '195474d6-59a2-4033-9c30-8628ecc0097e';
 tier integer; milestone integer; expected integer; baseline integer;
BEGIN
 SELECT c."Id",c."AccountId" INTO STRICT actor,owner FROM data."Character" c WHERE c."AccountId" IS NOT NULL LIMIT 1;
 -- Rehearsal only, always rolled back.
 DELETE FROM data."AccountAttributeGrant" WHERE "AccountId"=owner AND "AttributeId"=vip_attribute;
 DELETE FROM data."StatAttribute" WHERE "AccountId"=owner AND "DefinitionId"=vip_attribute;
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
 r:=mu_plugins.play_rewards(owner,actor,600,'');
 IF r->>'result'<>'locked' OR (r->>'weeklyTargetMinutes')::int IS DISTINCT FROM 1440 THEN RAISE EXCEPTION 'old weekly threshold'; END IF;
 UPDATE mu_plugins.play_day SET seconds=86399 WHERE account_id=owner AND day=last_day;
 IF mu_plugins.play_rewards(owner,actor,600,'')->>'result'<>'locked' THEN RAISE EXCEPTION 'one second early'; END IF;
 UPDATE mu_plugins.play_day SET seconds=86400 WHERE account_id=owner AND day=last_day;
 FOREACH before_qty IN ARRAY ARRAY[30,60,120,240,600] LOOP
   IF before_qty=600 THEN
     INSERT INTO data."AccountAttributeGrant" ("Id","AccountId","AttributeId","Value","ValidUntil")
     VALUES(gen_random_uuid(),owner,vip_attribute,3,now()+interval '1 hour');
   END IF;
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
 -- Existing weekly receipts still count even if the account has only played ten hours.
 UPDATE mu_plugins.play_day SET seconds=36000 WHERE account_id=owner AND day=last_day;
 r:=mu_plugins.play_rewards(owner,actor,600,'');
 IF r->>'result'<>'claimed' OR NOT (r->'claimed' @> '[600]'::jsonb) THEN RAISE EXCEPTION 'old weekly receipt'; END IF;
 -- Expire Gold after testing the weekly and seven-day prizes on that plan.
 UPDATE data."AccountAttributeGrant" SET "ValidUntil"=now()-interval '1 minute'
 WHERE "AccountId"=owner AND "AttributeId"=vip_attribute;
 FOR tier IN 1..3 LOOP
   DELETE FROM mu_plugins.play_claim WHERE account_id=owner AND threshold_minutes<600;
   DELETE FROM data."StatAttribute" WHERE "AccountId"=owner AND "DefinitionId"=vip_attribute;
   DELETE FROM data."AccountAttributeGrant" WHERE "AccountId"=owner AND "AttributeId"=vip_attribute AND "ValidUntil">now();
   INSERT INTO data."StatAttribute" ("Id","AccountId","DefinitionId","Value") VALUES(gen_random_uuid(),owner,vip_attribute,tier-1);
   INSERT INTO data."AccountAttributeGrant" ("Id","AccountId","AttributeId","Value","ValidUntil")
   VALUES(gen_random_uuid(),owner,vip_attribute,1,now()+interval '1 hour');
   FOREACH milestone IN ARRAY ARRAY[30,60,120,240] LOOP
     expected:=(tier+1)*(CASE WHEN milestone=240 THEN 2 ELSE 1 END);
     SELECT count(*) INTO baseline FROM data."WaitingItem" WHERE "CharacterId"=actor;
     r:=mu_plugins.play_rewards(owner,actor,milestone,'');
     IF (r->>'dailyMultiplier')::int IS DISTINCT FROM tier+1 OR (r->'claimedQuantities'->>milestone::text)::int IS DISTINCT FROM expected
       OR r->>'result'<>'delivered' THEN RAISE EXCEPTION 'VIP % milestone %: %',tier,milestone,r; END IF;
     IF mu_plugins.play_rewards(owner,actor,milestone,'')->>'result'<>'claimed' OR
       (SELECT count(*) FROM data."WaitingItem" WHERE "CharacterId"=actor)<>baseline+expected THEN RAISE EXCEPTION 'wrong VIP delivery'; END IF;
   END LOOP;
 END LOOP;
 DELETE FROM data."AccountAttributeGrant" WHERE "AccountId"=owner AND "AttributeId"=vip_attribute AND "ValidUntil">now();
 DELETE FROM data."StatAttribute" WHERE "AccountId"=owner AND "DefinitionId"=vip_attribute;
 r:=mu_plugins.play_rewards(owner,actor,0,'');
 IF (r->>'dailyMultiplier')::int IS DISTINCT FROM 1 OR (r->'claimedQuantities'->>'240')::int IS DISTINCT FROM 8
   THEN RAISE EXCEPTION 'historical quantity after expiration'; END IF;
 BEGIN PERFORM mu_plugins.play_rewards(gen_random_uuid(),actor,30,'soul');RAISE EXCEPTION 'accepted other account'; EXCEPTION WHEN no_data_found THEN NULL; END;
END $qa$;
ROLLBACK;
SELECT 'rewards-ok';
