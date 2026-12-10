-- MekkaMU (10/12/2026): agility gives 30% less defense and defense rate, because characters were getting
-- untouchable. The marker row makes the cut run once: 1/7 * 0.7 is 0.1, one of the original factors,
-- so the values alone cannot tell a cut factor from an original one.
CREATE SCHEMA IF NOT EXISTS mu_plugins;
CREATE TABLE IF NOT EXISTS mu_plugins.balance_change (name text PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now());
WITH mark AS (
    INSERT INTO mu_plugins.balance_change (name) VALUES ('agility-defense-70') ON CONFLICT DO NOTHING RETURNING 1
), changed AS (
    UPDATE config."AttributeRelationship" r
    SET "InputOperand" = r."InputOperand" * 0.7
    FROM config."AttributeDefinition" target, config."AttributeDefinition" input
    WHERE EXISTS (SELECT FROM mark)
      AND target."Id" = r."TargetAttributeId" AND input."Id" = r."InputAttributeId"
      AND split_part(input."Designation", '||', 1) = 'Total Agility'
      AND split_part(target."Designation", '||', 1) IN ('Base Defense', 'Stats defense', 'Defense Rate (PvM)', 'Defense Rate (PvP)')
      AND r."InputOperator" = 0 AND r."OperandAttributeId" IS NULL
    RETURNING 1
)
SELECT count(*) FROM changed;
