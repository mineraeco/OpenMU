-- WCoin loans of the Clã Bancário (owner, 21 December 2026): a player buys WCoin at R$ 0,01 each, at least 500, through
-- the same Stripe Checkout as the VIP. Each purchase is a loan of its own. Who pays back the WCoin plus 20% to the
-- Emissário do Clã Bancário (Zyro, 568) within 168 hours, in as many parts as wanted, gets the payment refunded; after
-- that the money stays with the server, and what was paid back so far comes back less its share of the interest.
-- The marketplace's webhook calls loan_grant; the game server's plugin (MekkaMU WCoin loans) calls loan_pay; the
-- marketplace's refund worker calls loan_refunds_due and loan_refund_done / loan_refund_failed.
-- Apply to both a new and a running installation; running it again changes nothing. Prints the number of changed
-- configuration rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE loan_changed (n int) ON COMMIT DROP;

-- One row for each paid checkout. owed is the WCoin to pay back (coins plus the interest, rounded up), paid what was paid
-- back so far. refund_state: none until it is repaid, then pending; approved when the owner lets a pending one go out
-- (only needed when automatic refunds are switched off, LOAN_AUTOMATIC_REFUNDS=false); done or failed once the marketplace asked Stripe.
CREATE TABLE IF NOT EXISTS mu_plugins.wcoin_loan (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 session_id text NOT NULL UNIQUE,
 payment_intent text,
 account_id uuid NOT NULL REFERENCES data."Account"("Id") ON DELETE CASCADE,
 coins integer NOT NULL CHECK (coins>0),
 cents integer NOT NULL CHECK (cents>0),
 owed integer NOT NULL CHECK (owed>=coins),
 paid integer NOT NULL DEFAULT 0 CHECK (paid>=0 AND paid<=owed),
 created_at timestamptz NOT NULL DEFAULT now(),
 due_at timestamptz NOT NULL,
 repaid_at timestamptz,
 announced boolean NOT NULL DEFAULT false,
 refund_state text NOT NULL DEFAULT 'none' CHECK (refund_state IN ('none','pending','approved','done','failed')),
 refund_id text,
 refund_cents integer,
 refund_error text,
 refunded_at timestamptz);
-- What went back: the payment less the fee Stripe kept on it (owner, 21 December 2026).
ALTER TABLE mu_plugins.wcoin_loan ADD COLUMN IF NOT EXISTS refund_cents integer;
-- A loan not paid back in time gives back what was paid of it less its share of the interest (owner, 21 December
-- 2026: "os juros valem"): paid × coins ÷ owed, rounded down. expired_at is set once, with the WCoin given back.
ALTER TABLE mu_plugins.wcoin_loan ADD COLUMN IF NOT EXISTS expired_at timestamptz;
ALTER TABLE mu_plugins.wcoin_loan ADD COLUMN IF NOT EXISTS returned integer;
CREATE INDEX IF NOT EXISTS wcoin_loan_account ON mu_plugins.wcoin_loan (account_id, created_at DESC);
CREATE INDEX IF NOT EXISTS wcoin_loan_refund ON mu_plugins.wcoin_loan (refund_state) WHERE refund_state IN ('pending','approved');

-- Every part paid back, with the character who paid it.
CREATE TABLE IF NOT EXISTS mu_plugins.wcoin_loan_payment (
 id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
 loan_id uuid NOT NULL REFERENCES mu_plugins.wcoin_loan(id) ON DELETE CASCADE,
 character_name text NOT NULL,
 amount integer NOT NULL CHECK (amount>0),
 paid_at timestamptz NOT NULL DEFAULT now());
CREATE INDEX IF NOT EXISTS wcoin_loan_payment_loan ON mu_plugins.wcoin_loan_payment (loan_id);

-- The plugin's rules as the admin panel saved them, or the owner's defaults: the interest in percent and the hours to pay back.
CREATE OR REPLACE FUNCTION mu_plugins.loan_terms(OUT interest integer, OUT hours integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
SELECT coalesce((c->>'InterestPercent')::integer, 20), coalesce((c->>'RepayHours')::integer, 168)
FROM (SELECT (SELECT "CustomConfiguration"::jsonb FROM config."PlugInConfiguration"
  WHERE "TypeId"='57d728a3-e0e7-499c-9689-4f05a71d7bbf' AND "CustomConfiguration" IS NOT NULL LIMIT 1) AS c) rules;
$$;

-- A paid checkout: saves the loan once and gives its WCoin (C) as a coin grant the game server applies. The terms are
-- fixed now, from the confirmation on. A repeated confirmation of the same checkout changes nothing.
CREATE OR REPLACE FUNCTION mu_plugins.loan_grant(payment text, intent text, owner_id uuid, loan_coins integer, loan_cents integer)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE loan uuid := gen_random_uuid(); terms record;
BEGIN
 IF payment IS NULL OR payment='' OR loan_coins IS NULL OR loan_coins<=0 OR loan_cents IS NULL OR loan_cents<=0 THEN
   RAISE EXCEPTION 'Invalid WCoin loan';
 END IF;
 PERFORM 1 FROM data."Account" WHERE "Id"=owner_id;
 IF NOT FOUND THEN RAISE EXCEPTION 'Unknown WCoin loan account'; END IF;
 SELECT * INTO terms FROM mu_plugins.loan_terms();
 INSERT INTO mu_plugins.wcoin_loan (id, session_id, payment_intent, account_id, coins, cents, owed, due_at)
 VALUES (loan, payment, nullif(intent,''), owner_id, loan_coins, loan_cents,
   (loan_coins::bigint*(100+terms.interest)+99)/100, now()+make_interval(hours => terms.hours))
 ON CONFLICT (session_id) DO NOTHING;
 IF NOT FOUND THEN RETURN; END IF;
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","GrantedBy","Reference")
 VALUES (gen_random_uuid(), owner_id, 0, loan_coins, now(), 'Clã Bancário, loan', 'marketplace', 'loan/'||loan||'/grant');
END $$;
REVOKE ALL ON FUNCTION mu_plugins.loan_grant(text,text,uuid,integer,integer) FROM PUBLIC;

-- Pays back part of a loan with the character's account WCoin, taken as a coin grant the game server applies at once.
-- 0 when it went through, 1 when the loan is not the account's, 2 when its time is over, 3 when it is paid back
-- already, 4 when the amount is not between 1 and what is left. The last part starts the refund.
CREATE OR REPLACE FUNCTION mu_plugins.loan_pay(actor uuid, loan uuid, amount integer)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE owner_id uuid; owner_name text; held mu_plugins.wcoin_loan;
BEGIN
 SELECT c."AccountId", c."Name" INTO owner_id, owner_name FROM data."Character" c WHERE c."Id"=actor;
 SELECT * INTO held FROM mu_plugins.wcoin_loan WHERE id=loan FOR UPDATE;
 IF owner_id IS NULL OR held.id IS NULL OR held.account_id<>owner_id THEN RETURN 1; END IF;
 IF held.repaid_at IS NOT NULL THEN RETURN 3; END IF;
 IF held.due_at<=now() THEN RETURN 2; END IF;
 IF amount IS NULL OR amount<=0 OR amount>held.owed-held.paid THEN RETURN 4; END IF;
 INSERT INTO mu_plugins.wcoin_loan_payment (loan_id, character_name, amount) VALUES (loan, owner_name, amount);
 INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","GrantedBy","Reference")
 VALUES (gen_random_uuid(), owner_id, 0, -amount, now(), 'Clã Bancário, payment', owner_name, 'loan/'||loan||'/pay/'||gen_random_uuid());
 UPDATE mu_plugins.wcoin_loan SET paid=paid+amount,
   repaid_at=CASE WHEN paid+amount=owed THEN now() END,
   refund_state=CASE WHEN paid+amount=owed THEN 'pending' ELSE refund_state END
 WHERE id=loan;
 RETURN 0;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.loan_pay(uuid,uuid,integer) FROM PUBLIC;

-- Settles the loans whose time ran out: each gives back the WCoin paid of it less their share of the interest, as a
-- coin grant the game server applies. Returns them, once; another server running it at the same time gets none of them.
CREATE OR REPLACE FUNCTION mu_plugins.loan_expire()
RETURNS TABLE (id uuid, account_id uuid, coins integer, returned integer)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
BEGIN
 RETURN QUERY
 WITH due AS (
   SELECT l.id FROM mu_plugins.wcoin_loan l
   WHERE l.repaid_at IS NULL AND l.expired_at IS NULL AND l.due_at<=now()
   FOR UPDATE SKIP LOCKED),
 settled AS (
   UPDATE mu_plugins.wcoin_loan l SET expired_at=now(), returned=(l.paid::bigint*l.coins/l.owed)::integer
   FROM due WHERE l.id=due.id
   RETURNING l.id, l.account_id, l.coins, l.returned),
 grants AS (
   INSERT INTO data."CashShopCoinGrant" ("Id","AccountId","CoinType","Amount","CreatedAt","Reason","GrantedBy","Reference")
   SELECT gen_random_uuid(), s.account_id, 0, s.returned, now(), 'Clã Bancário, payments back', 'loan', 'loan/'||s.id||'/returned'
   FROM settled s WHERE s.returned>0
   RETURNING 1)
 SELECT s.id, s.account_id, s.coins, s.returned FROM settled s;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.loan_expire() FROM PUBLIC;

-- The loans whose refund may go out now: approved ones, and pending ones too when refunds are automatic.
CREATE OR REPLACE FUNCTION mu_plugins.loan_refunds_due(automatic boolean)
RETURNS TABLE (id uuid, session_id text, payment_intent text, cents integer)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog AS $$
SELECT l.id, l.session_id, l.payment_intent, l.cents FROM mu_plugins.wcoin_loan l
WHERE l.refund_state='approved' OR (automatic AND l.refund_state='pending')
ORDER BY l.repaid_at LIMIT 20;
$$;
REVOKE ALL ON FUNCTION mu_plugins.loan_refunds_due(boolean) FROM PUBLIC;

DROP FUNCTION IF EXISTS mu_plugins.loan_refund_done(uuid,text);
CREATE OR REPLACE FUNCTION mu_plugins.loan_refund_done(loan uuid, refund text, amount integer DEFAULT 0)
RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS $$
UPDATE mu_plugins.wcoin_loan SET refund_state='done', refund_id=refund, refund_cents=amount, refund_error=NULL, refunded_at=now()
WHERE id=loan AND refund_state IN ('pending','approved');
$$;
REVOKE ALL ON FUNCTION mu_plugins.loan_refund_done(uuid,text,integer) FROM PUBLIC;

CREATE OR REPLACE FUNCTION mu_plugins.loan_refund_failed(loan uuid, error text)
RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS $$
UPDATE mu_plugins.wcoin_loan SET refund_state='failed', refund_error=left(error, 500)
WHERE id=loan AND refund_state IN ('pending','approved');
$$;
REVOKE ALL ON FUNCTION mu_plugins.loan_refund_failed(uuid,text) FROM PUBLIC;

-- The owner lets a refund go out (pending → approved), or sends a failed one again (failed → approved).
CREATE OR REPLACE FUNCTION mu_plugins.loan_refund_approve(loan uuid)
RETURNS boolean LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS $$
WITH changed AS (UPDATE mu_plugins.wcoin_loan SET refund_state='approved'
  WHERE id=loan AND refund_state IN ('pending','failed') RETURNING 1)
SELECT EXISTS (SELECT FROM changed);
$$;
REVOKE ALL ON FUNCTION mu_plugins.loan_refund_approve(uuid) FROM PUBLIC;

-- The webhook and the refund worker run as vip_fulfillment (mekkamu-rules.sql), the game server as guild.
DO $$ BEGIN
 IF NOT EXISTS(SELECT FROM pg_roles WHERE rolname='vip_fulfillment') THEN CREATE ROLE vip_fulfillment NOLOGIN; END IF;
END $$;
GRANT USAGE ON SCHEMA mu_plugins TO vip_fulfillment;
GRANT EXECUTE ON FUNCTION mu_plugins.loan_grant(text,text,uuid,integer,integer) TO vip_fulfillment;
GRANT EXECUTE ON FUNCTION mu_plugins.loan_refunds_due(boolean) TO vip_fulfillment;
GRANT EXECUTE ON FUNCTION mu_plugins.loan_refund_done(uuid,text,integer) TO vip_fulfillment;
GRANT EXECUTE ON FUNCTION mu_plugins.loan_refund_failed(uuid,text) TO vip_fulfillment;
GRANT EXECUTE ON FUNCTION mu_plugins.loan_pay(uuid,uuid,integer) TO guild;
GRANT EXECUTE ON FUNCTION mu_plugins.loan_expire() TO guild;
GRANT SELECT, UPDATE (announced) ON mu_plugins.wcoin_loan TO guild;
GRANT SELECT ON mu_plugins.wcoin_loan_payment TO guild;

-- Zyro, the wandering merchant, is the Emissário do Clã Bancário now (owner). His window is the plugin's: only an NPC
-- without a window of its own (NpcWindow 0) is handed to the talk plugins; his old one was the NPC dialog (27).
WITH changed AS (
 UPDATE config."MonsterDefinition"
 SET "Designation"='Emissary of the Banking Clan||pt=Emissário do Clã Bancário||es=Emisario del Clan Bancario', "NpcWindow"=0
 WHERE "Number"=568 AND ("Designation" IS DISTINCT FROM 'Emissary of the Banking Clan||pt=Emissário do Clã Bancário||es=Emisario del Clan Bancario'
   OR "NpcWindow"<>0)
 RETURNING 1
) INSERT INTO loan_changed SELECT * FROM changed;
-- The Emissário stands still in Lorencia (owner, 21 December 2026), where players find him to pay back: his spawn there
-- is always on instead of wandering, and his wandering places in Devias and Elbeland are gone.
WITH changed AS (
 UPDATE config."MonsterSpawnArea" s SET "SpawnTrigger"=0
 FROM config."MonsterDefinition" m, config."GameMapDefinition" g
 WHERE m."Id"=s."MonsterDefinitionId" AND g."Id"=s."GameMapId" AND m."Number"=568 AND g."Number"=0 AND s."SpawnTrigger"<>0
 RETURNING 1
) INSERT INTO loan_changed SELECT * FROM changed;
WITH changed AS (
 DELETE FROM config."MonsterSpawnArea" s
 USING config."MonsterDefinition" m, config."GameMapDefinition" g
 WHERE m."Id"=s."MonsterDefinitionId" AND g."Id"=s."GameMapId" AND m."Number"=568 AND g."Number"<>0
 RETURNING 1
) INSERT INTO loan_changed SELECT * FROM changed;
SELECT count(*) FROM loan_changed;
COMMIT;
