-- The vault in tabs (owner, 21 December 2026): the main vault and up to four more tabs, one for each Vault Expansion
-- Certificate bought in the WCoin shop, five vaults in all. A tab is an ItemStorage no account owns; this names it for
-- the account. The game server's plugin (MekkaMU vault tabs of the WCoin shop) gives the tabs, switches the open vault
-- between them and turns the old extension (a main vault of 240 slots) into the first extra tab at the next login.
-- Apply to both a new and a running installation; running it again changes nothing. Prints the number of changed
-- configuration rows; the game server must restart when it is not 0.
BEGIN;
CREATE TEMP TABLE vault_tabs_changed (n int) ON COMMIT DROP;

-- storage_id is chosen when the tab is given; the storage itself is made the first time the tab opens.
CREATE TABLE IF NOT EXISTS mu_plugins.vault_tab (
 account_id uuid NOT NULL REFERENCES data."Account"("Id") ON DELETE CASCADE,
 tab smallint NOT NULL CHECK (tab BETWEEN 1 AND 4),
 storage_id uuid NOT NULL UNIQUE DEFAULT gen_random_uuid(),
 given_at timestamptz NOT NULL DEFAULT now(),
 PRIMARY KEY (account_id, tab));

-- Gives the account its next tab: the tab, or 0 when it has the maximum already.
CREATE OR REPLACE FUNCTION mu_plugins.vault_tab_add(owner_id uuid, maximum integer)
RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE next_tab integer;
BEGIN
 PERFORM pg_advisory_xact_lock(hashtext('vault-tab/'||owner_id));
 SELECT coalesce(max(tab),0)+1 INTO next_tab FROM mu_plugins.vault_tab WHERE account_id=owner_id;
 IF next_tab>least(maximum,4) THEN RETURN 0; END IF;
 INSERT INTO mu_plugins.vault_tab (account_id, tab) VALUES (owner_id, next_tab);
 RETURN next_tab;
END $$;
REVOKE ALL ON FUNCTION mu_plugins.vault_tab_add(uuid,integer) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION mu_plugins.vault_tab_add(uuid,integer) TO guild;
GRANT SELECT, DELETE ON mu_plugins.vault_tab TO guild;
GRANT SELECT ("Id") ON data."ItemStorage" TO guild;

-- OpenMU's own delivery of the certificate doubled the main vault once; the tabs replace it.
WITH changed AS (
 UPDATE config."PlugInConfiguration" SET "IsActive"=false
 WHERE "TypeId"='1f7f1a32-63de-429d-96a5-2eeb1b0f2b5b' AND "IsActive"
 RETURNING 1
) INSERT INTO vault_tabs_changed SELECT * FROM changed;
SELECT count(*) FROM vault_tabs_changed;
COMMIT;
