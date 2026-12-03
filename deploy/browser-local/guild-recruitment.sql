BEGIN;
CREATE SCHEMA IF NOT EXISTS mu_plugins;
CREATE TABLE IF NOT EXISTS mu_plugins.guild_recruitment (
    guild_id uuid PRIMARY KEY REFERENCES guild."Guild"("Id") ON DELETE CASCADE,
    accepting boolean NOT NULL DEFAULT false
);
CREATE TABLE IF NOT EXISTS mu_plugins.guild_application (
    guild_id uuid NOT NULL REFERENCES mu_plugins.guild_recruitment(guild_id) ON DELETE CASCADE,
    character_id uuid NOT NULL REFERENCES data."Character"("Id") ON DELETE CASCADE,
    created timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (guild_id, character_id)
);
CREATE INDEX IF NOT EXISTS guild_application_character ON mu_plugins.guild_application(character_id);
CREATE OR REPLACE FUNCTION mu_plugins.clear_guild_applications() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    DELETE FROM mu_plugins.guild_application WHERE character_id = NEW."Id";
    RETURN NEW;
END;
$$;
CREATE OR REPLACE TRIGGER clear_guild_applications AFTER INSERT ON guild."GuildMember"
    FOR EACH ROW EXECUTE FUNCTION mu_plugins.clear_guild_applications();
GRANT USAGE ON SCHEMA mu_plugins, data TO guild;
GRANT SELECT, INSERT, UPDATE ON mu_plugins.guild_recruitment TO guild;
GRANT SELECT, INSERT, DELETE ON mu_plugins.guild_application TO guild;
GRANT SELECT ("Id", "Name") ON data."Character" TO guild;
GRANT SELECT ("Value", "CharacterId", "DefinitionId") ON data."StatAttribute" TO guild;
GRANT SELECT ("Gens", "CharacterId", "LeftAt") ON data."GensMember" TO guild;
COMMIT;
