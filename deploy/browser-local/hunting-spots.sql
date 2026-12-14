-- Additional hunting spots for the browser server. Coordinates are the centers of 5-by-5 spawn areas.
-- Existing spawn areas have their own identities, even when their coordinates overlap.
-- A spot that already exists gets the quantity below; native spawn areas are never touched.
-- Retired spots are deleted, which also takes them out of the Spots menu: the Ice Queen of Devias and the
-- Gorgon of Dungeon 3 (since 14 December 2026; they are map mini-bosses again, see mekkamu-hunting.sql).
WITH retired(map_number, monster_number, x, y) AS (
    VALUES (2, 25, 43, 211), (1, 18, 26, 93)
), removed AS (
    DELETE FROM config."MonsterSpawnArea" a
    USING retired r, config."GameMapDefinition" m
    WHERE m."Number" = r.map_number
      AND a."Id" = md5(concat_ws('/', 'browser/hunting-spot', m."Id", r.monster_number, r.x, r.y))::uuid
    RETURNING 1
), spots(map_number, monster_number, x, y, quantity) AS (
    VALUES
        -- Lorencia
        (0, 3, 185, 125, 7), -- Spider
        (0, 2, 201, 132, 7), -- Budge Dragon
        (0, 6, 134, 180, 7), -- Lich
        (0, 14, 141, 216, 7), -- Skeleton Warrior
        (0, 0, 141, 78, 7), -- Bull Fighter
        (0, 1, 84, 125, 7), -- Hound
        (0, 4, 72, 114, 7), -- Elite Bull Fighter
        (0, 7, 51, 51, 7), -- Giant
        -- Noria
        (3, 26, 165, 75, 7), -- Goblin
        (3, 27, 151, 76, 7), -- Chain Scorpion
        (3, 28, 154, 124, 7), -- Beetle Monster
        (3, 33, 147, 100, 7), -- Elite Goblin
        (3, 29, 138, 128, 7), -- Hunter
        (3, 32, 222, 139, 7), -- Stone Golem
        (3, 31, 200, 155, 7), -- Agon
        (3, 30, 208, 144, 7), -- Forest Monster
        -- Elbeland
        (51, 418, 109, 215, 7), -- Strange Rabbit
        (51, 418, 20, 153, 7), -- Strange Rabbit
        (51, 419, 121, 189, 7), -- Polluted Butterfly
        (51, 420, 139, 143, 7), -- Hideous Rabbit
        (51, 423, 194, 144, 7), -- Totem Golem
        (51, 422, 102, 66, 7), -- Cursed Lich
        (51, 421, 72, 80, 7), -- Werewolf
        (51, 421, 72, 57, 7), -- Werewolf
        (51, 424, 155, 76, 7), -- Grizzly
        (51, 424, 186, 89, 7), -- Grizzly
        (51, 424, 170, 91, 7), -- Grizzly
        (51, 425, 222, 48, 7), -- Captain Grizzly
        (51, 425, 206, 27, 7), -- Captain Grizzly
        (51, 425, 171, 33, 7), -- Captain Grizzly
        -- Devias
        (2, 24, 242, 86, 7), -- Worm
        (2, 24, 197, 85, 7), -- Worm
        (2, 23, 232, 122, 7), -- Hommerd
        (2, 23, 192, 107, 7), -- Hommerd
        (2, 22, 154, 57, 7), -- Ice Monster
        (2, 21, 160, 22, 7), -- Assassin
        (2, 21, 125, 33, 7), -- Assassin
        (2, 19, 36, 13, 7), -- Yeti
        (2, 19, 36, 38, 7), -- Yeti
        (2, 20, 215, 214, 7), -- Elite Yeti
        (2, 20, 238, 214, 7), -- Elite Yeti
        (2, 20, 242, 196, 7), -- Elite Yeti
        (2, 20, 208, 184, 7), -- Elite Yeti
        (2, 20, 199, 239, 7), -- Elite Yeti
        -- Dungeon
        (1, 14, 119, 232, 7), -- Skeleton Warrior
        (1, 14, 88, 241, 7), -- Skeleton Warrior
        (1, 12, 97, 188, 7), -- Larva
        (1, 11, 48, 183, 7), -- Ghost
        (1, 11, 48, 165, 7), -- Ghost
        (1, 15, 230, 173, 7), -- Skeleton Archer
        (1, 17, 232, 108, 7), -- Cyclops
        (1, 15, 181, 124, 7), -- Skeleton Archer
        (1, 5, 157, 120, 7), -- Hell Hound
        (1, 16, 87, 102, 7), -- Elite Skeleton
        (1, 13, 188, 15, 7), -- Hell Spider
        (1, 13, 113, 21, 7), -- Hell Spider
        (1, 8, 119, 45, 7), -- Poison Bull
        (1, 9, 40, 27, 7), -- Thunder Lich
        (1, 9, 6, 6, 7), -- Thunder Lich
        (1, 8, 14, 60, 7), -- Poison Bull
        (1, 10, 35, 57, 7), -- Dark Knight
        (1, 8, 39, 114, 7), -- Poison Bull
        (1, 10, 15, 107, 7), -- Dark Knight
        -- Arena
        (6, 351, 66, 85, 11), -- Splinter Wolf
        (6, 351, 66, 65, 11), -- Splinter Wolf
        (6, 352, 47, 95, 11), -- Iron Rider
        (6, 352, 47, 71, 11), -- Iron Rider
        (6, 353, 47, 56, 11), -- Satyros
        (6, 354, 47, 38, 11), -- Blade Hunter
        (6, 355, 29, 38, 11), -- Kentauros
        (6, 350, 29, 56, 11), -- Berserker
        (6, 356, 29, 75, 11), -- Gigantis
        (6, 357, 29, 92, 11), -- Genocider
        (6, 553, 12, 92, 11), -- Berserker Warrior
        (6, 554, 12, 74, 11), -- Kentauros Warrior
        (6, 555, 12, 56, 11), -- Gigantis Warrior
        (6, 556, 12, 38, 11), -- Genocider Warrior
        -- Atlans
        (7, 46, 51, 21, 7), -- Vepar
        (7, 46, 78, 18, 7), -- Vepar
        (7, 46, 65, 53, 7), -- Vepar
        (7, 46, 44, 67, 7), -- Vepar
        (7, 45, 25, 53, 7), -- Bahamut
        (7, 45, 22, 78, 7), -- Bahamut
        (7, 45, 21, 122, 7), -- Bahamut
        (7, 47, 114, 31, 7), -- Valkyrie
        (7, 47, 125, 17, 7), -- Valkyrie
        (7, 51, 235, 18, 7), -- Great Bahamut
        (7, 51, 234, 48, 7), -- Great Bahamut
        (7, 51, 216, 67, 7), -- Great Bahamut
        (7, 51, 192, 51, 7), -- Great Bahamut
        (7, 51, 172, 59, 7), -- Great Bahamut
        (7, 52, 65, 145, 7), -- Silver Valkyrie
        (7, 52, 65, 181, 7), -- Silver Valkyrie
        (7, 48, 28, 205, 7), -- Lizard King
        (7, 48, 45, 224, 7), -- Lizard King
        -- Tarkan
        (8, 62, 186, 114, 7), -- Mutant
        (8, 62, 161, 136, 7), -- Mutant
        (8, 62, 146, 97, 7), -- Mutant
        (8, 62, 142, 39, 7), -- Mutant
        (8, 60, 103, 88, 7), -- Bloody Wolf
        (8, 60, 102, 66, 7), -- Bloody Wolf
        (8, 60, 102, 42, 7), -- Bloody Wolf
        (8, 60, 122, 79, 7), -- Bloody Wolf
        (8, 57, 76, 85, 7), -- Iron Wheel
        (8, 57, 39, 64, 7), -- Iron Wheel
        (8, 57, 32, 84, 7), -- Iron Wheel
        (8, 58, 86, 125, 7), -- Tantallos
        (8, 58, 66, 141, 7), -- Tantallos
        (8, 58, 37, 166, 7), -- Tantallos
        (8, 61, 164, 191, 7), -- Beam Knight
        -- Lost Tower
        (4, 36, 196, 107, 7), -- Shadow
        (4, 36, 196, 129, 7), -- Shadow
        (4, 36, 210, 105, 7), -- Shadow
        (4, 39, 195, 40, 7), -- Poison Shadow
        (4, 39, 205, 25, 7), -- Poison Shadow
        (4, 39, 204, 57, 7), -- Poison Shadow
        (4, 34, 99, 172, 7), -- Cursed Wizard
        (4, 34, 83, 240, 7), -- Cursed Wizard
        (4, 34, 100, 234, 7), -- Cursed Wizard
        (4, 41, 97, 197, 7), -- Death Cow
        (4, 41, 117, 232, 7), -- Death Cow
        (4, 41, 124, 182, 7), -- Death Cow
        (4, 37, 107, 108, 7), -- Devil
        (4, 40, 128, 33, 7), -- Death Knight
        (4, 40, 99, 25, 7), -- Death Knight
        (4, 40, 42, 41, 7), -- Death Knight
        (4, 40, 33, 17, 7), -- Death Knight
        (4, 40, 17, 40, 7), -- Death Knight
        (4, 40, 53, 91, 7), -- Death Knight
        (4, 35, 12, 102, 7), -- Death Gorgon
        (4, 35, 53, 116, 7), -- Death Gorgon
        (4, 35, 15, 127, 7), -- Death Gorgon
        (4, 35, 37, 171, 7), -- Death Gorgon
        (4, 35, 23, 171, 7), -- Death Gorgon
        -- Icarus
        (10, 69, 18, 35, 8), -- Alquamos
        (10, 69, 39, 29, 8), -- Alquamos
        (10, 71, 73, 38, 8), -- Mega Crust
        (10, 71, 93, 37, 8), -- Mega Crust
        (10, 70, 93, 60, 8), -- Queen Rainer
        (10, 70, 78, 90, 8), -- Queen Rainer
        (10, 73, 33, 69, 8), -- Drakan
        (10, 74, 38, 105, 8), -- Alpha Crust
        (10, 72, 47, 133, 8), -- Phantom Knight
        (10, 72, 50, 168, 8), -- Phantom Knight
        (10, 75, 50, 196, 8), -- Great Drakan
        (10, 75, 43, 218, 8), -- Great Drakan
        -- Aida
        (33, 308, 112, 17, 8), -- Death Tree
        (33, 308, 128, 25, 8), -- Death Tree
        (33, 308, 156, 17, 8), -- Death Tree
        (33, 307, 181, 17, 8), -- Forest Orc
        (33, 307, 166, 80, 8), -- Forest Orc
        (33, 307, 226, 13, 8), -- Forest Orc
        (33, 306, 214, 33, 8), -- Death Rider
        (33, 306, 228, 51, 8), -- Death Rider
        (33, 306, 234, 35, 8), -- Death Rider
        (33, 306, 210, 84, 8), -- Death Rider
        (33, 306, 228, 135, 8), -- Death Rider
        (33, 305, 193, 148, 8), -- Blue Golem
        (33, 305, 99, 156, 8), -- Blue Golem
        (33, 305, 117, 103, 8), -- Blue Golem
        (33, 305, 136, 74, 8), -- Blue Golem
        (33, 550, 198, 201, 8), -- Bloody Death Rider
        (33, 550, 134, 193, 8), -- Bloody Death Rider
        (33, 550, 42, 222, 8), -- Bloody Death Rider
        (33, 549, 222, 234, 8), -- Bloody Orc
        (33, 549, 130, 223, 8), -- Bloody Orc
        (33, 549, 27, 184, 8), -- Bloody Orc
        (33, 551, 159, 232, 8), -- Bloody Golem
        (33, 551, 72, 223, 8), -- Bloody Golem
        (33, 551, 47, 123, 8), -- Bloody Golem
        (33, 552, 28, 133, 8), -- Bloody Witch Queen
        (33, 552, 32, 56, 8), -- Bloody Witch Queen
        -- Kanturu
        (37, 351, 43, 232, 8), -- Splinter Wolf
        (37, 351, 73, 232, 8), -- Splinter Wolf
        (37, 351, 97, 238, 8), -- Splinter Wolf
        (37, 351, 155, 198, 8), -- Splinter Wolf
        (37, 352, 182, 213, 8), -- Iron Rider
        (37, 352, 202, 187, 8), -- Iron Rider
        (37, 352, 171, 164, 8), -- Iron Rider
        (37, 352, 193, 151, 8), -- Iron Rider
        (37, 352, 215, 140, 8), -- Iron Rider
        (37, 353, 234, 96, 8), -- Satyros
        (37, 353, 227, 80, 8), -- Satyros
        (37, 353, 228, 60, 8), -- Satyros
        (37, 353, 213, 40, 8), -- Satyros
        (37, 354, 166, 38, 8), -- Blade Hunter
        (37, 354, 152, 57, 8), -- Blade Hunter
        (37, 355, 181, 21, 8), -- Kentauros
        (37, 355, 86, 32, 8), -- Kentauros
        (37, 350, 140, 44, 8), -- Berserker
        (37, 350, 125, 24, 8), -- Berserker
        (37, 356, 68, 26, 8), -- Gigantis
        (37, 356, 45, 49, 8), -- Gigantis
        (37, 357, 56, 100, 8), -- Genocider
        -- Kanturu 3
        (37, 553, 53, 150, 8), -- Berserker Warrior
        (37, 553, 90, 126, 8), -- Berserker Warrior
        (37, 554, 112, 103, 8), -- Kentauros Warrior
        (37, 554, 146, 89, 8), -- Kentauros Warrior
        (37, 555, 132, 123, 8), -- Gigantis Warrior
        (37, 556, 171, 112, 8), -- Genocider Warrior
        -- Kanturu Relics
        (38, 359, 126, 75, 8), -- Twin Tale
        (38, 359, 134, 98, 8), -- Twin Tale
        (38, 359, 174, 140, 8), -- Twin Tale
        (38, 358, 179, 97, 8), -- Persona
        (38, 358, 190, 141, 8), -- Persona
        (38, 358, 107, 133, 8), -- Persona
        (38, 360, 141, 144, 8), -- Dreadfear
        (38, 360, 108, 151, 8), -- Dreadfear
        -- Raklion
        (57, 456, 168, 186, 6), -- Ice Giant
        (57, 456, 144, 132, 6), -- Ice Giant
        (57, 455, 168, 213, 6), -- Giant Mammoth
        (57, 455, 134, 104, 6), -- Giant Mammoth
        (57, 457, 142, 214, 6), -- Coolutin
        (57, 458, 105, 218, 6), -- Iron Knight
        (57, 562, 107, 104, 6), -- Dark Mammoth
        (57, 562, 120, 39, 6), -- Dark Mammoth
        (57, 563, 66, 137, 6), -- Dark Giant
        (57, 563, 33, 117, 6), -- Dark Giant
        (57, 564, 32, 220, 6), -- Dark Coolutin
        (57, 564, 35, 91, 6), -- Dark Coolutin
        (57, 565, 59, 155, 6), -- Dark Iron Knight
        (57, 565, 90, 27, 6), -- Dark Iron Knight
        -- PeaceSwamp
        (56, 441, 191, 232, 5), -- Sapi-Unus
        (56, 441, 173, 219, 5), -- Sapi-Unus
        (56, 447, 232, 204, 5), -- Thunder Napin
        (56, 447, 222, 177, 5), -- Thunder Napin
        (56, 442, 236, 234, 5), -- Sapi-Duo
        (56, 558, 219, 146, 5), -- Ice Napin
        (56, 557, 191, 145, 5), -- Sapi Queen
        (56, 557, 198, 111, 5), -- Sapi Queen
        (56, 559, 180, 127, 5)  -- Shadow Master
), added AS (
    INSERT INTO config."MonsterSpawnArea" (
        "Id", "GameMapId", "MonsterDefinitionId", "X1", "Y1", "X2", "Y2",
        "Direction", "Quantity", "SpawnTrigger", "WaveNumber"
    )
    SELECT md5(concat_ws('/', 'browser/hunting-spot', m."Id", s.monster_number, s.x, s.y))::uuid,
           m."Id", d."Id", s.x - 2, s.y - 2, s.x + 2, s.y + 2, 0, s.quantity, 0, 0
    FROM spots s
    JOIN config."GameMapDefinition" m ON m."Number" = s.map_number
    JOIN config."MonsterDefinition" d ON d."Number" = s.monster_number
                                    AND d."GameConfigurationId" = m."GameConfigurationId"
    WHERE m."IsActive" AND d."IsActive" AND d."ObjectKind" = 0
      AND m."GameConfigurationId" IN (SELECT "GameConfigurationId" FROM config."GameServerDefinition")
    ON CONFLICT ("Id") DO UPDATE SET "Quantity" = EXCLUDED."Quantity"
        WHERE config."MonsterSpawnArea"."Quantity" IS DISTINCT FROM EXCLUDED."Quantity"
    RETURNING 1
)
SELECT (SELECT count(*) FROM added) + (SELECT count(*) FROM removed);
