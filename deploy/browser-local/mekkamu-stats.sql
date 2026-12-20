-- MekkaMU stat limit (owner, 20 December 2026): no stat (strength, agility, vitality, energy, command) goes past
-- 65,000 points; the client shows the stats in 16 bits. The server refuses the points above it and tells the player.
-- Apply to both a new and a running installation. Prints the number of changed configuration rows; the game server
-- must restart when it is not 0. A second run changes nothing.
BEGIN;
WITH changed AS (
 UPDATE config."AttributeDefinition" SET "MaximumValue"=65000
 WHERE "Id" IN ('123282fe-fead-448e-ad2c-baece939b4b1','1ae9c014-e3cd-4703-bd05-1b65f5f94ceb','6ca5c3a6-b109-45a5-87a7-fdcb107b4982',
   '01b0ef28-f7a0-46b5-97ba-2b624a54cd75','6af2c9df-3ae4-4721-8462-9a8ec7f56fe4')
   AND "MaximumValue" IS DISTINCT FROM 65000
 RETURNING 1)
SELECT count(*) FROM changed;
COMMIT;
