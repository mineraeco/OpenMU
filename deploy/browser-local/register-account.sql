\getenv register_password REGISTER_DB_PASSWORD
BEGIN;
SELECT 'CREATE ROLE browser_register LOGIN'
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'browser_register') \gexec
ALTER ROLE browser_register PASSWORD :'register_password';
GRANT USAGE ON SCHEMA data TO browser_register;
GRANT SELECT ("LoginName"), INSERT (
    "Id", "LoginName", "PasswordHash", "SecurityCode", "EMail",
    "RegistrationDate", "State", "TimeZone", "VaultPassword", "IsVaultExtended"
) ON data."Account" TO browser_register;
COMMIT;
