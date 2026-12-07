-- Identify the character's payout wallet without exposing account credentials.
GRANT SELECT ("Id", "LoginName", "WCoinC") ON data."Account" TO config;
GRANT SELECT ("AccountId", "Name", "InventoryId") ON data."Character" TO config;
GRANT SELECT ("AccountId", "AttributeId", "Value", "ValidUntil") ON data."AccountAttributeGrant" TO config;
GRANT SELECT ("AccountId", "DefinitionId", "Value") ON data."StatAttribute" TO config;
GRANT SELECT ("TypeId", "IsActive", "CustomConfiguration") ON config."PlugInConfiguration" TO config;
-- The running paid VIP pass, for the plan panel's upgrade price.
GRANT USAGE ON SCHEMA mu_plugins TO config;
GRANT SELECT (account_id, tier, starts_at, ends_at) ON mu_plugins.vip_payment TO config;
