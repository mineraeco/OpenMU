-- Additional hunting spots for the browser server. Coordinates are the centers of 5-by-5 spawn areas.
-- Existing spawn areas have their own identities, even when their coordinates overlap.
WITH spots(map_number, monster_number, x, y, quantity) AS (
    VALUES
        -- Lorencia
        (0, 3, 185, 125, 5), -- Spider
        (0, 2, 201, 132, 5), -- Budge Dragon
        (0, 6, 134, 180, 5), -- Lich
        (0, 14, 141, 216, 5), -- Skeleton Warrior
        (0, 0, 141, 78, 5), -- Bull Fighter
        (0, 1, 84, 125, 5), -- Hound
        (0, 4, 72, 114, 5), -- Elite Bull Fighter
        (0, 7, 51, 51, 5), -- Giant
        -- Noria
        (3, 26, 165, 75, 5), -- Goblin
        (3, 27, 151, 76, 5), -- Chain Scorpion
        (3, 28, 154, 124, 5), -- Beetle Monster
        (3, 33, 147, 100, 5), -- Elite Goblin
        (3, 29, 138, 128, 5), -- Hunter
        (3, 32, 222, 139, 5), -- Stone Golem
        (3, 31, 200, 155, 5), -- Agon
        (3, 30, 208, 144, 5), -- Forest Monster
        -- Elbeland
        (51, 418, 109, 215, 5), -- Strange Rabbit
        (51, 418, 20, 153, 5), -- Strange Rabbit
        (51, 419, 121, 189, 5), -- Polluted Butterfly
        (51, 420, 139, 143, 5), -- Hideous Rabbit
        (51, 423, 194, 144, 5), -- Totem Golem
        (51, 422, 102, 66, 5), -- Cursed Lich
        (51, 421, 72, 80, 5), -- Werewolf
        (51, 421, 72, 57, 5), -- Werewolf
        (51, 424, 155, 76, 5), -- Grizzly
        (51, 424, 186, 89, 5), -- Grizzly
        (51, 424, 170, 91, 5), -- Grizzly
        (51, 425, 222, 48, 5), -- Captain Grizzly
        (51, 425, 206, 27, 5), -- Captain Grizzly
        (51, 425, 171, 33, 5), -- Captain Grizzly
        -- Devias
        (2, 24, 242, 86, 5), -- Worm
        (2, 24, 197, 85, 5), -- Worm
        (2, 23, 232, 122, 5), -- Hommerd
        (2, 23, 192, 107, 5), -- Hommerd
        (2, 22, 154, 57, 5), -- Ice Monster
        (2, 21, 160, 22, 5), -- Assassin
        (2, 21, 125, 33, 5), -- Assassin
        (2, 19, 36, 13, 5), -- Yeti
        (2, 19, 36, 38, 5), -- Yeti
        (2, 20, 215, 214, 5), -- Elite Yeti
        (2, 20, 238, 214, 5), -- Elite Yeti
        (2, 20, 242, 196, 5), -- Elite Yeti
        (2, 20, 208, 184, 5), -- Elite Yeti
        (2, 20, 199, 239, 5), -- Elite Yeti
        (2, 25, 43, 211, 5), -- Ice Queen
        -- Dungeon
        (1, 14, 119, 232, 5), -- Skeleton Warrior
        (1, 14, 88, 241, 5), -- Skeleton Warrior
        (1, 12, 97, 188, 5), -- Larva
        (1, 11, 48, 183, 5), -- Ghost
        (1, 11, 48, 165, 5), -- Ghost
        (1, 15, 230, 173, 5), -- Skeleton Archer
        (1, 17, 232, 108, 5), -- Cyclops
        (1, 15, 181, 124, 5), -- Skeleton Archer
        (1, 5, 157, 120, 5), -- Hell Hound
        (1, 16, 87, 102, 5), -- Elite Skeleton
        (1, 13, 188, 15, 5), -- Hell Spider
        (1, 13, 113, 21, 5), -- Hell Spider
        (1, 8, 119, 45, 5), -- Poison Bull
        (1, 9, 40, 27, 5), -- Thunder Lich
        (1, 9, 6, 6, 5), -- Thunder Lich
        (1, 8, 14, 60, 5), -- Poison Bull
        (1, 10, 35, 57, 5), -- Dark Knight
        (1, 18, 26, 93, 5), -- Gorgon
        (1, 8, 39, 114, 5), -- Poison Bull
        (1, 10, 15, 107, 5), -- Dark Knight
        -- Arena
        (6, 351, 66, 85, 7), -- Splinter Wolf
        (6, 351, 66, 65, 7), -- Splinter Wolf
        (6, 352, 47, 95, 7), -- Iron Rider
        (6, 352, 47, 71, 7), -- Iron Rider
        (6, 353, 47, 56, 7), -- Satyros
        (6, 354, 47, 38, 7), -- Blade Hunter
        (6, 355, 29, 38, 7), -- Kentauros
        (6, 350, 29, 56, 7), -- Berserker
        (6, 356, 29, 75, 7), -- Gigantis
        (6, 357, 29, 92, 7), -- Genocider
        (6, 553, 12, 92, 7), -- Berserker Warrior
        (6, 554, 12, 74, 7), -- Kentauros Warrior
        (6, 555, 12, 56, 7), -- Gigantis Warrior
        (6, 556, 12, 38, 7), -- Genocider Warrior
        -- Atlans
        (7, 46, 51, 21, 5), -- Vepar
        (7, 46, 78, 18, 5), -- Vepar
        (7, 46, 65, 53, 5), -- Vepar
        (7, 46, 44, 67, 5), -- Vepar
        (7, 45, 25, 53, 5), -- Bahamut
        (7, 45, 22, 78, 5), -- Bahamut
        (7, 45, 21, 122, 5), -- Bahamut
        (7, 47, 114, 31, 5), -- Valkyrie
        (7, 47, 125, 17, 5), -- Valkyrie
        (7, 51, 235, 18, 5), -- Great Bahamut
        (7, 51, 234, 48, 5), -- Great Bahamut
        (7, 51, 216, 67, 5), -- Great Bahamut
        (7, 51, 192, 51, 5), -- Great Bahamut
        (7, 51, 172, 59, 5), -- Great Bahamut
        (7, 52, 65, 145, 5), -- Silver Valkyrie
        (7, 52, 65, 181, 5), -- Silver Valkyrie
        (7, 48, 28, 205, 5), -- Lizard King
        (7, 48, 45, 224, 5), -- Lizard King
        -- Tarkan
        (8, 62, 186, 114, 5), -- Mutant
        (8, 62, 161, 136, 5), -- Mutant
        (8, 62, 146, 97, 5), -- Mutant
        (8, 62, 142, 39, 5), -- Mutant
        (8, 60, 103, 88, 5), -- Bloody Wolf
        (8, 60, 102, 66, 5), -- Bloody Wolf
        (8, 60, 102, 42, 5), -- Bloody Wolf
        (8, 60, 122, 79, 5), -- Bloody Wolf
        (8, 57, 76, 85, 5), -- Iron Wheel
        (8, 57, 39, 64, 5), -- Iron Wheel
        (8, 57, 32, 84, 5), -- Iron Wheel
        (8, 58, 86, 125, 5), -- Tantallos
        (8, 58, 66, 141, 5), -- Tantallos
        (8, 58, 37, 166, 5), -- Tantallos
        (8, 61, 164, 191, 5), -- Beam Knight
        -- Lost Tower
        (4, 36, 196, 107, 5), -- Shadow
        (4, 36, 196, 129, 5), -- Shadow
        (4, 36, 210, 105, 5), -- Shadow
        (4, 39, 195, 40, 5), -- Poison Shadow
        (4, 39, 205, 25, 5), -- Poison Shadow
        (4, 39, 204, 57, 5), -- Poison Shadow
        (4, 34, 99, 172, 5), -- Cursed Wizard
        (4, 34, 83, 240, 5), -- Cursed Wizard
        (4, 34, 100, 234, 5), -- Cursed Wizard
        (4, 41, 97, 197, 5), -- Death Cow
        (4, 41, 117, 232, 5), -- Death Cow
        (4, 41, 124, 182, 5), -- Death Cow
        (4, 37, 107, 108, 5), -- Devil
        (4, 40, 128, 33, 5), -- Death Knight
        (4, 40, 99, 25, 5), -- Death Knight
        (4, 40, 42, 41, 5), -- Death Knight
        (4, 40, 33, 17, 5), -- Death Knight
        (4, 40, 17, 40, 5), -- Death Knight
        (4, 40, 53, 91, 5), -- Death Knight
        (4, 35, 12, 102, 5), -- Death Gorgon
        (4, 35, 53, 116, 5), -- Death Gorgon
        (4, 35, 15, 127, 5), -- Death Gorgon
        (4, 35, 37, 171, 5), -- Death Gorgon
        (4, 35, 23, 171, 5), -- Death Gorgon
        -- Icarus
        (10, 69, 18, 35, 5), -- Alquamos
        (10, 69, 39, 29, 5), -- Alquamos
        (10, 71, 73, 38, 5), -- Mega Crust
        (10, 71, 93, 37, 5), -- Mega Crust
        (10, 70, 93, 60, 5), -- Queen Rainer
        (10, 70, 78, 90, 5), -- Queen Rainer
        (10, 73, 33, 69, 5), -- Drakan
        (10, 74, 38, 105, 5), -- Alpha Crust
        (10, 72, 47, 133, 5), -- Phantom Knight
        (10, 72, 50, 168, 5), -- Phantom Knight
        (10, 75, 50, 196, 5), -- Great Drakan
        (10, 75, 43, 218, 5), -- Great Drakan
        -- Aida
        (33, 308, 112, 17, 5), -- Death Tree
        (33, 308, 128, 25, 5), -- Death Tree
        (33, 308, 156, 17, 5), -- Death Tree
        (33, 307, 181, 17, 5), -- Forest Orc
        (33, 307, 166, 80, 5), -- Forest Orc
        (33, 307, 226, 13, 5), -- Forest Orc
        (33, 306, 214, 33, 5), -- Death Rider
        (33, 306, 228, 51, 5), -- Death Rider
        (33, 306, 234, 35, 5), -- Death Rider
        (33, 306, 210, 84, 5), -- Death Rider
        (33, 306, 228, 135, 5), -- Death Rider
        (33, 305, 193, 148, 5), -- Blue Golem
        (33, 305, 99, 156, 5), -- Blue Golem
        (33, 305, 117, 103, 5), -- Blue Golem
        (33, 305, 136, 74, 5), -- Blue Golem
        (33, 550, 198, 201, 5), -- Bloody Death Rider
        (33, 550, 134, 193, 5), -- Bloody Death Rider
        (33, 550, 42, 222, 5), -- Bloody Death Rider
        (33, 549, 222, 234, 5), -- Bloody Orc
        (33, 549, 130, 223, 5), -- Bloody Orc
        (33, 549, 27, 184, 5), -- Bloody Orc
        (33, 551, 159, 232, 5), -- Bloody Golem
        (33, 551, 72, 223, 5), -- Bloody Golem
        (33, 551, 47, 123, 5), -- Bloody Golem
        (33, 552, 28, 133, 5), -- Bloody Witch Queen
        (33, 552, 32, 56, 5), -- Bloody Witch Queen
        -- Kanturu
        (37, 351, 43, 232, 5), -- Splinter Wolf
        (37, 351, 73, 232, 5), -- Splinter Wolf
        (37, 351, 97, 238, 5), -- Splinter Wolf
        (37, 351, 155, 198, 5), -- Splinter Wolf
        (37, 352, 182, 213, 5), -- Iron Rider
        (37, 352, 202, 187, 5), -- Iron Rider
        (37, 352, 171, 164, 5), -- Iron Rider
        (37, 352, 193, 151, 5), -- Iron Rider
        (37, 352, 215, 140, 5), -- Iron Rider
        (37, 353, 234, 96, 5), -- Satyros
        (37, 353, 227, 80, 5), -- Satyros
        (37, 353, 228, 60, 5), -- Satyros
        (37, 353, 213, 40, 5), -- Satyros
        (37, 354, 166, 38, 5), -- Blade Hunter
        (37, 354, 152, 57, 5), -- Blade Hunter
        (37, 355, 181, 21, 5), -- Kentauros
        (37, 355, 86, 32, 5), -- Kentauros
        (37, 350, 140, 44, 5), -- Berserker
        (37, 350, 125, 24, 5), -- Berserker
        (37, 356, 68, 26, 5), -- Gigantis
        (37, 356, 45, 49, 5), -- Gigantis
        (37, 357, 56, 100, 5), -- Genocider
        -- Kanturu 3
        (37, 553, 53, 150, 5), -- Berserker Warrior
        (37, 553, 90, 126, 5), -- Berserker Warrior
        (37, 554, 112, 103, 5), -- Kentauros Warrior
        (37, 554, 146, 89, 5), -- Kentauros Warrior
        (37, 555, 132, 123, 5), -- Gigantis Warrior
        (37, 556, 171, 112, 5), -- Genocider Warrior
        -- Kanturu Relics
        (38, 359, 126, 75, 5), -- Twin Tale
        (38, 359, 134, 98, 5), -- Twin Tale
        (38, 359, 174, 140, 5), -- Twin Tale
        (38, 358, 179, 97, 5), -- Persona
        (38, 358, 190, 141, 5), -- Persona
        (38, 358, 107, 133, 5), -- Persona
        (38, 360, 141, 144, 5), -- Dreadfear
        (38, 360, 108, 151, 5), -- Dreadfear
        -- Raklion
        (57, 456, 168, 186, 3), -- Ice Giant
        (57, 456, 144, 132, 3), -- Ice Giant
        (57, 455, 168, 213, 3), -- Giant Mammoth
        (57, 455, 134, 104, 3), -- Giant Mammoth
        (57, 457, 142, 214, 3), -- Coolutin
        (57, 458, 105, 218, 3), -- Iron Knight
        (57, 562, 107, 104, 3), -- Dark Mammoth
        (57, 562, 120, 39, 3), -- Dark Mammoth
        (57, 563, 66, 137, 3), -- Dark Giant
        (57, 563, 33, 117, 3), -- Dark Giant
        (57, 564, 32, 220, 3), -- Dark Coolutin
        (57, 564, 35, 91, 3), -- Dark Coolutin
        (57, 565, 59, 155, 3), -- Dark Iron Knight
        (57, 565, 90, 27, 3), -- Dark Iron Knight
        -- PeaceSwamp
        (56, 441, 191, 232, 3), -- Sapi-Unus
        (56, 441, 173, 219, 3), -- Sapi-Unus
        (56, 447, 232, 204, 3), -- Thunder Napin
        (56, 447, 222, 177, 3), -- Thunder Napin
        (56, 442, 236, 234, 3), -- Sapi-Duo
        (56, 558, 219, 146, 3), -- Ice Napin
        (56, 557, 191, 145, 3), -- Sapi Queen
        (56, 557, 198, 111, 3), -- Sapi Queen
        (56, 559, 180, 127, 3)  -- Shadow Master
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
    ON CONFLICT ("Id") DO NOTHING
    RETURNING 1
)
SELECT count(*) FROM added;
