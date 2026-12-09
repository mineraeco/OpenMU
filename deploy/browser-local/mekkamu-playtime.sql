BEGIN;
CREATE TABLE IF NOT EXISTS mu_plugins.play_clock (
 account_id uuid PRIMARY KEY REFERENCES data."Account"("Id") ON DELETE CASCADE, through_at timestamptz NOT NULL);
CREATE TABLE IF NOT EXISTS mu_plugins.play_day (
 account_id uuid REFERENCES data."Account"("Id") ON DELETE CASCADE, day date, seconds double precision NOT NULL CHECK(seconds>=0),
 PRIMARY KEY(account_id,day));
CREATE TABLE IF NOT EXISTS mu_plugins.play_claim (
 account_id uuid REFERENCES data."Account"("Id") ON DELETE CASCADE, period_start date, threshold_minutes integer,
 quantity integer NOT NULL, item_id uuid NOT NULL, PRIMARY KEY(account_id,period_start,threshold_minutes));

-- The game supplies intervals observed on a live connection. Serialize account credit across channels.
CREATE OR REPLACE FUNCTION mu_plugins.credit_play(owner_id uuid, since_at timestamptz, until_at timestamptz)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE cursor_at timestamptz; day_end timestamptz; local_day date; zone_name constant text:='America/Sao_Paulo';
BEGIN
 IF since_at IS NULL OR until_at IS NULL OR until_at<=since_at OR until_at>clock_timestamp()+interval '10 seconds' THEN RETURN; END IF;
 INSERT INTO mu_plugins.play_clock VALUES(owner_id,since_at) ON CONFLICT DO NOTHING;
 SELECT greatest(since_at,through_at) INTO cursor_at FROM mu_plugins.play_clock WHERE account_id=owner_id FOR UPDATE;
 WHILE cursor_at<until_at LOOP
   local_day:=(cursor_at AT TIME ZONE zone_name)::date;
   day_end:=least(until_at,(local_day+1)::timestamp AT TIME ZONE zone_name);
   INSERT INTO mu_plugins.play_day VALUES(owner_id,local_day,extract(epoch FROM day_end-cursor_at))
   ON CONFLICT (account_id,day) DO UPDATE SET seconds=mu_plugins.play_day.seconds+excluded.seconds;
   cursor_at:=day_end;
 END LOOP;
 UPDATE mu_plugins.play_clock SET through_at=greatest(through_at,until_at) WHERE account_id=owner_id;
END $$;

-- Each account can claim each login day once. Missing a day pauses the sequence.
ALTER TABLE mu_plugins.play_claim ALTER COLUMN item_id DROP NOT NULL;
CREATE TABLE IF NOT EXISTS mu_plugins.login_reward (
 account_id uuid REFERENCES data."Account"("Id") ON DELETE CASCADE, day date, step smallint CHECK(step BETWEEN 1 AND 7),
 zen_box uuid REFERENCES data."ItemStorage"("Id") ON DELETE SET NULL, character_id uuid,
 PRIMARY KEY(account_id,step), UNIQUE(account_id,day));
CREATE TABLE IF NOT EXISTS mu_plugins.reward_delivery (
 waiting_id uuid PRIMARY KEY REFERENCES data."WaitingItem"("Id") ON DELETE CASCADE);

CREATE OR REPLACE FUNCTION mu_plugins.play_rewards(owner_id uuid, actor_id uuid, milestone integer, gem text)
RETURNS jsonb LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
DECLARE today date:=(now() AT TIME ZONE 'America/Sao_Paulo')::date; monday date:=today-(extract(isodow FROM today)::int-1);
 daily integer; weekly integer; period date; definition uuid; reward_id uuid; waiting_id uuid; box uuid;
 claimed integer[]; result text:='status'; config_id uuid; done integer; last_login date; step integer;
 vip_attribute constant uuid := '195474d6-59a2-4033-9c30-8628ecc0097e';
 -- Keep the original weekly identifier for client requests and historical receipts.
 weekly_claim_key constant integer := 600;
 weekly_target_minutes constant integer := 24 * 60;
 daily_multiplier integer; claim_quantity integer; claimed_quantities jsonb;
 award record; durability integer; i integer;
BEGIN
 SELECT k."GameConfigurationId" INTO STRICT config_id FROM data."Character" c JOIN config."CharacterClass" k ON k."Id"=c."CharacterClassId" WHERE c."Id"=actor_id AND c."AccountId"=owner_id;
 IF milestone<>0 THEN PERFORM pg_advisory_xact_lock(hashtextextended(owner_id::text,318)); END IF;
 -- Account VIP is the sum of permanent attributes and grants which have not expired.
 SELECT 1 + greatest(0, least(3, trunc(
   coalesce((SELECT sum("Value") FROM data."StatAttribute"
     WHERE "AccountId"=owner_id AND "DefinitionId"=vip_attribute),0)
   + coalesce((SELECT sum("Value") FROM data."AccountAttributeGrant"
     WHERE "AccountId"=owner_id AND "AttributeId"=vip_attribute AND ("ValidUntil" IS NULL OR "ValidUntil">now())),0)
 )::int)) INTO daily_multiplier;
 SELECT count(*),max(day) INTO done,last_login FROM mu_plugins.login_reward WHERE account_id=owner_id;
 SELECT floor(coalesce(sum(seconds) FILTER(WHERE day=today),0)),floor(coalesce(sum(seconds),0)) INTO daily,weekly FROM mu_plugins.play_day WHERE account_id=owner_id AND day BETWEEN monday AND today;
 IF milestone<0 THEN
   step:=-milestone;
   IF step NOT BETWEEN 1 AND 7 THEN RAISE EXCEPTION 'Unknown login day'; END IF;
   IF step<=done THEN result:='claimed';
   ELSIF step<>done+1 OR last_login=today THEN result:='locked';
   ELSE
     IF step=1 THEN
       box:=gen_random_uuid();
       INSERT INTO data."ItemStorage" ("Id","Money") VALUES(box,1000000);
     END IF;
     INSERT INTO mu_plugins.login_reward VALUES(owner_id,today,step,box,actor_id);
     done:=step; last_login:=today; result:='delivered';
   END IF;
 ELSIF milestone<>0 THEN
   IF milestone NOT IN (30,60,120,240,weekly_claim_key) THEN RAISE EXCEPTION 'Unknown milestone'; END IF;
   period:=CASE WHEN milestone=weekly_claim_key THEN monday ELSE today END;
   IF milestone=weekly_claim_key AND EXISTS (SELECT FROM mu_plugins.play_claim
       WHERE account_id=owner_id AND period_start=monday AND threshold_minutes=weekly_claim_key) THEN result:='claimed';
   ELSIF (milestone=weekly_claim_key AND weekly<weekly_target_minutes*60)
      OR (milestone<>weekly_claim_key AND daily<milestone*60) THEN result:='locked';
   ELSE
     -- The weekly WCoin grows with the VIP level like the daily rewards.
    claim_quantity:=CASE milestone WHEN weekly_claim_key THEN 200*daily_multiplier WHEN 240 THEN 2*daily_multiplier ELSE daily_multiplier END;
     INSERT INTO mu_plugins.play_claim (account_id,period_start,threshold_minutes,quantity,item_id)
       VALUES(owner_id,period,milestone,claim_quantity,NULL) ON CONFLICT DO NOTHING;
     IF FOUND THEN result:='delivered'; ELSE result:='claimed'; END IF;
     IF result='delivered' AND milestone=weekly_claim_key THEN
       INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
       VALUES(gen_random_uuid(),owner_id,0,claim_quantity,now(),'Weekly playtime','playtime/'||owner_id||'/'||monday);
     END IF;
   END IF;
 END IF;
 IF result='delivered' THEN
   FOR award IN SELECT * FROM (VALUES
     (30,12,15,0,NULL),(60,14,14,0,NULL),(120,14,16,0,NULL),(240,14,13,0,NULL),
     (-2,12,15,0,2),(-3,14,13,0,2),(-4,13,14,0,1),(-5,14,14,0,3),(-6,14,16,0,3),
     (-7,14,13,0,5),(-7,14,11,12,2)) v(m,g,n,l,q) WHERE m=milestone LOOP
     SELECT "Id","Durability" INTO STRICT definition,durability FROM config."ItemDefinition" WHERE "GameConfigurationId"=config_id AND "IsActive" AND ("Group","Number")=(award.g,award.n);
     IF milestone>0 THEN UPDATE mu_plugins.play_claim SET item_id=definition WHERE account_id=owner_id AND period_start=period AND threshold_minutes=milestone; END IF;
     FOR i IN 1..coalesce(award.q,claim_quantity) LOOP
       reward_id:=gen_random_uuid(); waiting_id:=gen_random_uuid();
       INSERT INTO data."Item" ("Id","DefinitionId","ItemSlot","Durability","Level","HasSkill","SocketCount") VALUES(reward_id,definition,0,greatest(1,durability),award.l,false,0);
       INSERT INTO data."WaitingItem" ("Id","ItemId","CharacterId","Reason","AddedAt") VALUES(waiting_id,reward_id,actor_id,0,now());
       INSERT INTO mu_plugins.reward_delivery VALUES(waiting_id);
     END LOOP;
   END LOOP;
 END IF;
 SELECT coalesce(array_agg(threshold_minutes ORDER BY threshold_minutes),'{}'),
   coalesce(jsonb_object_agg(threshold_minutes,quantity),'{}'::jsonb)
 INTO claimed,claimed_quantities FROM mu_plugins.play_claim
 WHERE account_id=owner_id AND ((threshold_minutes<weekly_claim_key AND period_start=today) OR (threshold_minutes=weekly_claim_key AND period_start=monday));
 SELECT zen_box INTO box FROM mu_plugins.login_reward WHERE account_id=owner_id AND login_reward.step=1 AND character_id=actor_id;
 RETURN jsonb_build_object('daily',daily,'weekly',weekly,'weeklyTargetMinutes',weekly_target_minutes,'dailyMultiplier',daily_multiplier,'claimedQuantities',claimed_quantities,'claimed',claimed,'result',result,'day',today,
   'loginDays',done,'loginReady',done<7 AND last_login IS DISTINCT FROM today,'zenBox',box,
   'pending',coalesce((SELECT jsonb_agg(w."Id") FROM data."WaitingItem" w
      JOIN data."Item" i ON i."Id"=w."ItemId" WHERE w."CharacterId"=actor_id AND i."ItemStorageId" IS NULL
      AND (EXISTS (SELECT FROM mu_plugins.reward_delivery d WHERE d.waiting_id=w."Id")
        OR EXISTS (SELECT FROM mu_plugins.play_claim c WHERE c.account_id=owner_id AND c.item_id=i."DefinitionId"))), '[]'::jsonb));
END $$;
REVOKE ALL ON FUNCTION mu_plugins.credit_play(uuid,timestamptz,timestamptz),mu_plugins.play_rewards(uuid,uuid,integer,text) FROM PUBLIC;
GRANT USAGE ON SCHEMA mu_plugins TO guild;
GRANT EXECUTE ON FUNCTION mu_plugins.credit_play(uuid,timestamptz,timestamptz),mu_plugins.play_rewards(uuid,uuid,integer,text) TO guild;
-- Event prizes in WCoin (Devil Square ranks): one grant per reference, applied like the weekly prize.
CREATE OR REPLACE FUNCTION mu_plugins.grant_event_wcoin(owner_id uuid, amount integer, reason text, reference text)
RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog AS $$
BEGIN
 IF amount IS NULL OR amount<=0 OR amount>1000 OR reference IS NULL THEN RETURN false; END IF;
 IF EXISTS (SELECT FROM data."CashShopCoinGrant" WHERE "Reference"=reference) THEN RETURN false; END IF;
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","Reference")
 VALUES(gen_random_uuid(),owner_id,0,amount,now(),reason,reference);
 RETURN true;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.grant_event_wcoin(uuid,integer,text,text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.grant_event_wcoin(uuid,integer,text,text) TO guild;
COMMIT;
