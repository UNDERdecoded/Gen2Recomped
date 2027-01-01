-- COLOSSEUM+ CPLUS-MINE-2 (cpmine2, user 2026-12-26): the trainers of chapter I9 "THE BRIGHTVEIN" - R16 THE BRIGHTVEIN CUT,
-- the CLAIM YARD, B1 THE OLD WORKINGS and B2 THE GLOWING GALLERIES (MINE-3 adds B3 / the refinery, MINE-4 the Heartvein and
-- REFINER-ADMIN CAIRN). Cipher behind a fake "ORRE MINERAL SURVEY CO.": surveyors, mine guards, harvesters, scientists, drill
-- foremen, and a few rogue miners working for Cipher's pay. USER: "many npcs with battles and shadow pokemon there that don't
-- repeat any others in the game already with tough teams" -> full teams of 4-5, Lv 45-50 rising with depth (the chapter opens
-- at disc flag 1117, after EIN 46-48 / VANE's MEWTWO 46), competitive Gen 3 sets (level-up / TM / tutor moves, held items,
-- natures, coverage; doubles with Fake Out / screens / spread moves / Levitate-safe EARTHQUAKE). Every Shadow (`shadow =
-- "sh1xx"`) is a species that is a Shadow nowhere else (data/shadow/roster.lua rows sh169-sh177; tests/colosseum_cpmine2_test.lua
-- checks the + data, plus/dex/ShadowUnique the disc's own rows at run time). Shadow POKeMON carry no hand set (roster policy
-- "levelup+shadow"). Species by the disc's index (Gen 1-2 = national number, Hoenn = the GBA internal order); moves / items by
-- the disc's rows; nature = the Gen 3 nature number (3 ADAMANT, 7 RELAXED, 8 IMPISH, 10 TIMID, 13 JOLLY, 15 MODEST, 20 CALM).
-- Original design data.
local ROAD = "M2_out_bf"
local CAVE = "M2_cave_3F_1_bf"
return {
  kind = "trainers",
  ns = "i9",
  list = {
    -- R16 THE BRIGHTVEIN CUT: the SURVEY CHECKPOINT (two "surveyors" = Cipher peons in hard hats) and a rogue prospector
    { id = "holt", name = "i9.holt_name", model = "pkx_agent_m_a1", stage = ROAD, prize = 4600, lose = "whiteout", ai = 8, intro = "holt_intro", beaten = "holt_after", after = "holt_beaten",
      mons = { { species = 231, level = 45, shadow = "sh169" },                                                        -- Shadow PHANPY
        { species = 28, level = 46, moves = { 89, 157, 163, 14 }, item = 203, nature = 3 },                          -- Sandslash (Earthquake, Rock Slide, Slash, Swords Dance; Soft Sand)
        { species = 319, level = 46, moves = { 89, 94, 115, 113 }, item = 200, nature = 7 },                         -- Claydol (Earthquake, Psychic, Reflect, Light Screen; Leftovers)
        { species = 227, level = 46, moves = { 211, 65, 191, 92 }, item = 142, nature = 8 } } },                     -- Skarmory (Steel Wing, Drill Peck, Spikes, Toxic; Sitrus)
    { id = "maren", name = "i9.maren_name", model = "pkx_agent_f_a1", stage = ROAD, prize = 4600, lose = "whiteout", ai = 8, intro = "maren_intro", beaten = "maren_after", after = "maren_beaten",
      mons = { { species = 51, level = 46, moves = { 89, 157, 163, 28 }, item = 183, nature = 13 },                  -- Dugtrio (Earthquake, Rock Slide, Slash, Sand-Attack; Quick Claw)
        { species = 345, level = 46, moves = { 202, 185, 302, 191 }, item = 205, nature = 3 },                       -- Cacturne (Giga Drain, Faint Attack, Needle Arm, Spikes; Miracle Seed)
        { species = 321, level = 46, moves = { 315, 34, 133, 182 }, item = 215, nature = 15 },                       -- Torkoal (Overheat, Body Slam, Amnesia, Protect; Charcoal)
        { species = 334, level = 47, moves = { 89, 337, 242, 157 }, item = 216, nature = 3 } } },                    -- Flygon (Earthquake, Dragon Claw, Crunch, Rock Slide; Dragon Fang)
    { id = "roan", name = "i9.roan_name", model = "pkx_worker_m_a1", stage = ROAD, prize = 4200, lose = "whiteout", ai = 8, intro = "roan_intro", beaten = "roan_after", after = "roan_beaten",
      mons = { { species = 105, level = 46, moves = { 155, 157, 14, 38 }, item = 224, nature = 3 },                  -- Marowak (Bonemerang, Rock Slide, Swords Dance, Double-Edge; Thick Club)
        { species = 112, level = 47, moves = { 224, 89, 157, 32 }, item = 204, nature = 3 },                         -- Rhydon (Megahorn, Earthquake, Rock Slide, Horn Drill; Hard Stone)
        { species = 208, level = 47, moves = { 231, 89, 242, 201 }, item = 199, nature = 8 },                        -- Steelix (Iron Tail, Earthquake, Crunch, Sandstorm; Metal Coat)
        { species = 76, level = 47, moves = { 153, 89, 157, 38 }, item = 196, nature = 3 } } },                      -- Golem (Explosion, Earthquake, Rock Slide, Double-Edge; Focus Band)
    -- THE CLAIM YARD
    { id = "pik", name = "i9.pik_name", model = "pkx_agent_m_a2", stage = ROAD, prize = 5000, lose = "whiteout", ai = 8, intro = "pik_intro", beaten = "pik_after", after = "pik_beaten",
      mons = { { species = 66, level = 46, shadow = "sh170" },                                                         -- Shadow MACHOP
        { species = 336, level = 47, moves = { 238, 282, 252, 157 }, item = 142, nature = 3 },                       -- Hariyama (Cross Chop, Knock Off, Fake Out, Rock Slide; Sitrus)
        { species = 307, level = 46, moves = { 147, 183, 327, 73 }, item = 141, nature = 3 },                        -- Breloom (Spore, Mach Punch, Sky Uppercut, Leech Seed; Lum)
        { species = 237, level = 46, moves = { 252, 136, 229, 197 }, item = 187, nature = 13 },                      -- Hitmontop (Fake Out, Hi Jump Kick, Rapid Spin, Detect; King's Rock)
        { species = 68, level = 47, moves = { 238, 157, 89, 339 }, item = 207, nature = 3 } } },                     -- Machamp (Cross Chop, Rock Slide, Earthquake, Bulk Up; Black Belt)
    { id = "gate_crew", name = "i9.gate_crew_name", model = "pkx_agent_m_a3", stage = ROAD, prize = 5200, lose = "whiteout", ai = 8, double = true, intro = "gate_crew_intro", beaten = "gate_crew_after", after = "gate_crew_beaten",
      mons = { { species = 82, level = 47, moves = { 85, 86, 103, 182 }, item = 208, nature = 15 },                  -- Magneton (Thunderbolt, Thunder Wave, Screech, Protect; Magnet)
        { species = 208, level = 47, moves = { 231, 157, 242, 182 }, item = 200, nature = 3 },                       -- Steelix (Iron Tail, Rock Slide, Crunch, Protect; Leftovers)
        { species = 101, level = 46, moves = { 153, 85, 113, 115 }, item = 179, nature = 10 },                       -- Electrode (Explosion, Thunderbolt, Light Screen, Reflect; BrightPowder)
        { species = 171, level = 46, moves = { 57, 85, 109, 58 }, item = 209, nature = 15 } } },                     -- Lanturn (Surf, Thunderbolt, Confuse Ray, Ice Beam; Mystic Water)
    -- B1 THE OLD WORKINGS
    { id = "brisco", name = "i9.brisco_name", model = "pkx_worker_m_a1", stage = CAVE, prize = 5200, lose = "whiteout", ai = 8, intro = "brisco_intro", beaten = "brisco_after", after = "brisco_beaten",
      mons = { { species = 382, level = 46, shadow = "sh171" },                                                        -- Shadow ARON
        { species = 384, level = 48, moves = { 231, 89, 157, 334 }, item = 200, nature = 3 },                        -- Aggron (Iron Tail, Earthquake, Rock Slide, Iron Defense; Leftovers)
        { species = 76, level = 47, moves = { 153, 89, 157, 205 }, item = 183, nature = 3 },                         -- Golem (Explosion, Earthquake, Rock Slide, Rollout; Quick Claw)
        { species = 115, level = 47, moves = { 252, 34, 89, 157 }, item = 217, nature = 3 } } },                     -- Kangaskhan (Fake Out, Body Slam, Earthquake, Rock Slide; Silk Scarf)
    { id = "lisk", name = "i9.lisk_name", model = "pkx_agent_m_a3", stage = CAVE, prize = 5400, lose = "whiteout", ai = 8, intro = "lisk_intro", beaten = "lisk_after", after = "lisk_beaten",
      mons = { { species = 301, level = 47, shadow = "sh172" },                                                        -- Shadow NINCADA
        { species = 302, level = 48, moves = { 14, 226, 163, 182 }, item = 168, nature = 13 },                       -- Ninjask (Swords Dance, Baton Pass, Slash, Protect; Liechi)
        { species = 212, level = 48, moves = { 232, 14, 98, 318 }, item = 199, nature = 3 },                         -- Scizor (Metal Claw, Swords Dance, Quick Attack, Silver Wind; Metal Coat)
        { species = 214, level = 47, moves = { 224, 280, 157, 203 }, item = 170, nature = 13 } } },                  -- Heracross (Megahorn, Brick Break, Rock Slide, Endure; Salac)
    { id = "guards", name = "i9.guards_name", model = "pkx_agent_m_a4", stage = CAVE, prize = 5600, lose = "whiteout", ai = 8, double = true, intro = "guards_intro", beaten = "guards_after", after = "guards_beaten",
      mons = { { species = 74, level = 47, shadow = "sh173" },                                                         -- Shadow GEODUDE
        { species = 110, level = 47, moves = { 188, 261, 114, 126 }, item = 200, nature = 15 },                      -- Weezing (Sludge Bomb, Will-O-Wisp, Haze, Fire Blast; Leftovers) - Levitate beside... (cpmine2 r3: Explosion -> Haze, Lv 48 -> 47: lost 2 of 3 runs)
        { species = 112, level = 47, moves = { 89, 157, 224, 182 }, item = 141, nature = 3 },                        -- ...Rhydon's Earthquake (Earthquake, Rock Slide, Megahorn, Protect; Lum)
        { species = 169, level = 48, moves = { 188, 314, 109, 182 }, item = 142, nature = 13 } } },                  -- Crobat (Sludge Bomb, Air Cutter, Confuse Ray, Protect; Sitrus)
    { id = "graff", name = "i9.graff_name", model = "pkx_worker_m_a1", stage = CAVE, prize = 5000, lose = "whiteout", ai = 8, intro = "graff_intro", beaten = "graff_after", after = "graff_beaten",
      mons = { { species = 208, level = 48, moves = { 201, 89, 231, 242 }, item = 200, nature = 8 },                 -- Steelix (Sandstorm, Earthquake, Iron Tail, Crunch; Leftovers)
        { species = 28, level = 47, moves = { 14, 89, 157, 163 }, item = 183, nature = 3 },                          -- Sandslash (Swords Dance, Earthquake, Rock Slide, Slash; Quick Claw)
        { species = 345, level = 47, moves = { 191, 302, 185, 201 }, item = 179, nature = 3 },                       -- Cacturne (Spikes, Needle Arm, Faint Attack, Sandstorm; BrightPowder)
        { species = 391, level = 48, moves = { 350, 232, 246, 332 }, item = 204, nature = 3 } } },                   -- Armaldo (Rock Blast, Metal Claw, AncientPower, Aerial Ace; Hard Stone)
    { id = "corin", name = "i9.corin_name", model = "pkx_kenkyuin_a1", stage = CAVE, prize = 5600, lose = "whiteout", ai = 8, intro = "corin_intro", beaten = "corin_after", after = "corin_beaten",
      mons = { { species = 82, level = 48, moves = { 85, 86, 319, 182 }, item = 208, nature = 15 },                  -- Magneton (Thunderbolt, Thunder Wave, Metal Sound, Protect; Magnet)
        { species = 233, level = 48, moves = { 161, 85, 58, 105 }, item = 200, nature = 15 },                        -- Porygon2 (Tri Attack, Thunderbolt, Ice Beam, Recover; Leftovers)
        { species = 101, level = 47, moves = { 153, 87, 240, 113 }, item = 179, nature = 10 },                       -- Electrode (Explosion, Thunder, Rain Dance, Light Screen; BrightPowder)
        { species = 171, level = 48, moves = { 57, 87, 240, 109 }, item = 209, nature = 15 } } },                    -- Lanturn (Surf, Thunder, Rain Dance, Confuse Ray; Mystic Water)
    -- B1 HAULAGE DRIFT (cpmine2: VOSKA + AURIEN placed there this round); then B2 THE GLOWING GALLERIES (branko, nim: placed in MINE-3)
    { id = "voska", name = "i9.voska_name", model = "pkx_agent_f_a1", stage = CAVE, prize = 6000, lose = "whiteout", ai = 8, intro = "voska_intro", beaten = "voska_after", after = "voska_beaten",
      mons = { { species = 361, level = 48, shadow = "sh174" },                                                        -- Shadow DUSKULL
        { species = 362, level = 49, moves = { 261, 101, 109, 174 }, item = 200, nature = 8 },                       -- Dusclops (Will-O-Wisp, Night Shade, Confuse Ray, Curse; Leftovers)
        { species = 378, level = 49, moves = { 247, 261, 282, 285 }, item = 213, nature = 3 },                       -- Banette (Shadow Ball, Will-O-Wisp, Knock Off, Skill Swap; Spell Tag)
        { species = 200, level = 49, moves = { 195, 212, 60, 182 }, item = 142, nature = 10 },                       -- Misdreavus (Perish Song, Mean Look, Psybeam, Protect; Sitrus)
        { species = 94, level = 50, moves = { 247, 85, 95, 138 }, item = 179, nature = 10 } } },                     -- Gengar (Shadow Ball, Thunderbolt, Hypnosis, Dream Eater; BrightPowder)
    { id = "aurien", name = "i9.aurien_name", model = "pkx_kenkyuin_a1", stage = CAVE, prize = 6000, lose = "whiteout", ai = 8, intro = "aurien_intro", beaten = "aurien_after", after = "aurien_beaten",
      mons = { { species = 393, level = 48, shadow = "sh175" },                                                        -- Shadow KIRLIA
        { species = 319, level = 49, moves = { 89, 94, 115, 153 }, item = 141, nature = 7 },                         -- Claydol (Earthquake, Psychic, Reflect, Explosion; Lum)
        { species = 65, level = 49, moves = { 94, 7, 9, 105 }, item = 214, nature = 10 },                            -- Alakazam (Psychic, Fire Punch, ThunderPunch, Recover; TwistedSpoon)
        { species = 196, level = 50, moves = { 94, 234, 115, 247 }, item = 141, nature = 10 },                       -- Espeon (Psychic, Morning Sun, Reflect, Shadow Ball; Lum)
        { species = 394, level = 50, moves = { 94, 347, 85, 247 }, item = 200, nature = 15 } } },                    -- Gardevoir (Psychic, Calm Mind, Thunderbolt, Shadow Ball; Leftovers)
    -- cpmine3: B2 THE GLOWING GALLERIES (plus:i9_galleries: KORVO, NIM, DUNN) + THE FAR GALLERY (plus:i9_gallery2: MAEVE, SABLE, BRANKO)
    { id = "korvo", name = "i9.korvo_name", model = "pkx_worker_m_a1", stage = CAVE, prize = 6600, lose = "whiteout", ai = 8, double = true, intro = "korvo_intro", beaten = "korvo_after", after = "korvo_beaten",
      mons = { { species = 377, level = 49, shadow = "sh176" },                                                        -- Shadow SHUPPET
        { species = 178, level = 49, moves = { 94, 113, 115, 109 }, item = 200, nature = 20 },                       -- Xatu (Psychic, Light Screen, Reflect, Confuse Ray; Leftovers)
        { species = 357, level = 50, moves = { 136, 247, 157, 339 }, item = 170, nature = 3 },                       -- Medicham (Hi Jump Kick, Shadow Ball, Rock Slide, Bulk Up; Salac)
        { species = 340, level = 50, moves = { 257, 157, 133, 182 }, item = 215, nature = 15 },                      -- Camerupt (Heat Wave, Rock Slide, Amnesia, Protect; Charcoal)
        { species = 399, level = 50, moves = { 309, 94, 89, 97 }, item = 141, nature = 3 } } },                      -- Metang (Meteor Mash, Psychic, Earthquake, Agility; Lum)
    { id = "maeve", name = "i9.maeve_name", model = "pkx_agent_f_a1", stage = CAVE, prize = 6400, lose = "whiteout", ai = 8, intro = "maeve_intro", beaten = "maeve_after", after = "maeve_beaten",
      mons = { { species = 390, level = 49, shadow = "sh177" },                                                        -- Shadow ANORITH
        { species = 389, level = 50, moves = { 202, 246, 109, 275 }, item = 200, nature = 20 },                      -- Cradily (Giga Drain, AncientPower, Confuse Ray, Ingrain; Leftovers)
        { species = 139, level = 50, moves = { 57, 58, 246, 191 }, item = 209, nature = 15 },                        -- Omastar (Surf, Ice Beam, AncientPower, Spikes; Mystic Water)
        { species = 141, level = 50, moves = { 163, 157, 57, 14 }, item = 183, nature = 3 },                         -- Kabutops (Slash, Rock Slide, Surf, Swords Dance; Quick Claw)
        { species = 142, level = 51, moves = { 157, 89, 17, 63 }, item = 187, nature = 13 } } },                     -- Aerodactyl (Rock Slide, Earthquake, Wing Attack, Hyper Beam; King's Rock)
    { id = "dunn", name = "i9.dunn_name", model = "pkx_agent_m_a3", stage = CAVE, prize = 6200, lose = "whiteout", ai = 8, intro = "dunn_intro", beaten = "dunn_after", after = "dunn_beaten",
      mons = { { species = 388, level = 48, shadow = "sh178" },                                                        -- Shadow LILEEP
        { species = 391, level = 50, moves = { 157, 89, 163, 14 }, item = 204, nature = 3 },                         -- Armaldo (Rock Slide, Earthquake, Slash, Swords Dance; Hard Stone)
        { species = 232, level = 49, moves = { 89, 157, 229, 182 }, item = 200, nature = 3 },                        -- Donphan (Earthquake, Rock Slide, Rapid Spin, Protect; Leftovers)
        { species = 348, level = 50, moves = { 94, 58, 347, 156 }, item = 141, nature = 15 } } },                    -- Lunatone (Psychic, Ice Beam, Calm Mind, Rest; Lum)
    { id = "sable", name = "i9.sable_name", model = "pkx_agent_f_a1", stage = CAVE, prize = 6600, lose = "whiteout", ai = 8, intro = "sable_intro", beaten = "sable_after", after = "sable_beaten",
      mons = { { species = 205, level = 49, moves = { 191, 229, 153, 89 }, item = 200, nature = 7 },                 -- Forretress (Spikes, Rapid Spin, Explosion, Earthquake; Leftovers)
        { species = 101, level = 49, moves = { 85, 153, 113, 86 }, item = 208, nature = 10 },                        -- Electrode (Thunderbolt, Explosion, Light Screen, Thunder Wave; Magnet)
        { species = 181, level = 50, moves = { 85, 86, 7, 182 }, item = 200, nature = 15 },                          -- Ampharos (Thunderbolt, Thunder Wave, Fire Punch, Protect; Leftovers)
        { species = 212, level = 50, moves = { 211, 318, 14, 98 }, item = 141, nature = 3 },                         -- Scizor (Steel Wing, Silver Wind, Swords Dance, Quick Attack; Lum)
        { species = 233, level = 50, moves = { 161, 85, 58, 105 }, item = 200, nature = 15 } } },                    -- Porygon2 (Tri Attack, Thunderbolt, Ice Beam, Recover; Leftovers)
    { id = "branko", name = "i9.branko_name", model = "pkx_agent_m_a2", stage = CAVE, prize = 6400, lose = "whiteout", ai = 8, double = true, intro = "branko_intro", beaten = "branko_after", after = "branko_beaten",
      -- cpmine5 (MINE-4 balance: BRANKO beat the Lv 48-52 fixture party from full HP in r2-r5): no Dragon Dance snowball,
      -- one Explosion user (Golem) instead of two; Tyranitar Lv 49. Still the B2 double that tests a team.
      mons = { { species = 248, level = 49, moves = { 157, 242, 89, 44 }, item = 141, nature = 3 },                  -- Tyranitar (Rock Slide, Crunch, Earthquake, Bite; Lum) - its Sand Stream... (cpmine5: was Lv 50 + Dragon Dance)
        { species = 227, level = 49, moves = { 191, 211, 65, 182 }, item = 142, nature = 8 },                        -- ...and Skarmory (Spikes, Steel Wing, Drill Peck, Protect; Sitrus) clear of the quake
        { species = 347, level = 49, moves = { 58, 242, 196, 182 }, item = 212, nature = 10 },                       -- Glalie (Ice Beam, Crunch, Icy Wind, Protect; NeverMeltIce) (cpmine5: was Explosion)
        { species = 76, level = 50, moves = { 153, 157, 89, 182 }, item = 204, nature = 3 } } },                     -- Golem (Explosion, Rock Slide, Earthquake, Protect; Hard Stone)
    { id = "nim", name = "i9.nim_name", model = "pkx_kenkyuin_a1", stage = CAVE, prize = 6200, lose = "whiteout", ai = 8, intro = "nim_intro", beaten = "nim_after", after = "nim_beaten",
      mons = { { species = 121, level = 50, moves = { 57, 85, 58, 105 }, item = 200, nature = 10 },                  -- Starmie (Surf, Thunderbolt, Ice Beam, Recover; Leftovers)
        { species = 124, level = 49, moves = { 142, 58, 94, 113 }, item = 141, nature = 10 },                        -- Jynx (Lovely Kiss, Ice Beam, Psychic, Light Screen; Lum)
        { species = 103, level = 50, moves = { 94, 202, 79, 153 }, item = 142, nature = 15 },                        -- Exeggutor (Psychic, Giga Drain, Sleep Powder, Explosion; Sitrus)
        { species = 80, level = 50, moves = { 57, 94, 347, 156 }, item = 200, nature = 5 } } },                      -- Slowbro (Surf, Psychic, Calm Mind, Rest; Leftovers)
    -- cpmine4: B3 THE DROWNED SEAM (rooms/i9_seam.lua) - Lv 49-51; Shadow CHINCHOU (sh181) + Shadow KABUTO (sh182)
    { id = "fenn", name = "i9.fenn_name", model = "pkx_worker_m_a1", stage = CAVE, prize = 6400, lose = "whiteout", ai = 8, intro = "fenn_intro", beaten = "fenn_beaten", after = "fenn_after",
      mons = { { species = 232, level = 50, moves = { 89, 157, 229, 34 }, item = 183, nature = 3 },                  -- Donphan (Earthquake, Rock Slide, Rapid Spin, Body Slam; Quick Claw)
        { species = 327, level = 50, moves = { 152, 242, 14, 182 }, item = 187, nature = 3 },                        -- Crawdaunt (Crabhammer, Crunch, Swords Dance, Protect; King's Rock)
        { species = 391, level = 50, moves = { 246, 232, 89, 14 }, item = 204, nature = 3 },                         -- Armaldo (AncientPower, Metal Claw, Earthquake, Swords Dance; Hard Stone)
        { species = 106, level = 50, moves = { 136, 157, 280, 98 }, item = 207, nature = 13 } } },                   -- Hitmonlee (Hi Jump Kick, Rock Slide, Brick Break, Quick Attack; Black Belt)
    { id = "oda", name = "i9.oda_name", model = "pkx_agent_m_a1", stage = CAVE, prize = 6600, lose = "whiteout", ai = 8, intro = "oda_intro", beaten = "oda_beaten", after = "oda_after",
      mons = { { species = 170, level = 49, shadow = "sh181" },                                                        -- Shadow CHINCHOU
        { species = 324, level = 50, moves = { 89, 57, 58, 156 }, item = 200, nature = 8 },                          -- Whiscash (Earthquake, Surf, Ice Beam, Rest; Leftovers)
        { species = 310, level = 50, moves = { 57, 58, 332, 182 }, item = 142, nature = 15 },                        -- Pelipper (Surf, Ice Beam, Aerial Ace, Protect; Sitrus)
        { species = 338, level = 50, moves = { 85, 86, 351, 182 }, item = 208, nature = 10 },                        -- Manectric (Thunderbolt, Thunder Wave, Shock Wave, Protect; Magnet)
        { species = 224, level = 50, moves = { 190, 58, 126, 92 }, item = 209, nature = 15 } } },                    -- Octillery (Octazooka, Ice Beam, Fire Blast, Toxic; Mystic Water)
    { id = "varga", name = "i9.varga_name", model = "pkx_kenkyuin_a1", stage = CAVE, prize = 6600, lose = "whiteout", ai = 8, intro = "varga_intro", beaten = "varga_beaten", after = "varga_after",
      mons = { { species = 125, level = 50, moves = { 9, 7, 8, 280 }, item = 208, nature = 3 },                      -- Electabuzz (ThunderPunch, Fire Punch, Ice Punch, Brick Break; Magnet)
        { species = 233, level = 50, moves = { 161, 85, 58, 105 }, item = 200, nature = 15 },                        -- Porygon2 (Tri Attack, Thunderbolt, Ice Beam, Recover; Leftovers)
        { species = 205, level = 50, moves = { 153, 191, 229, 89 }, item = 141, nature = 7 },                        -- Forretress (Explosion, Spikes, Rapid Spin, Earthquake; Lum)
        { species = 181, level = 51, moves = { 85, 9, 86, 182 }, item = 142, nature = 15 } } },                      -- Ampharos (Thunderbolt, ThunderPunch, Thunder Wave, Protect; Sitrus)
    { id = "sall", name = "i9.sall_name", model = "pkx_agent_f_a1", stage = CAVE, prize = 6800, lose = "whiteout", ai = 8, intro = "sall_intro", beaten = "sall_beaten", after = "sall_after",
      mons = { { species = 140, level = 49, shadow = "sh182" },                                                        -- Shadow KABUTO
        { species = 139, level = 50, moves = { 57, 58, 246, 191 }, item = 209, nature = 15 },                        -- Omastar (Surf, Ice Beam, AncientPower, Spikes; Mystic Water)
        { species = 230, level = 51, moves = { 57, 58, 349, 225 }, item = 200, nature = 15 },                        -- Kingdra (Surf, Ice Beam, Dragon Dance, DragonBreath; Leftovers)
        { species = 381, level = 50, moves = { 246, 89, 281, 156 }, item = 142, nature = 8 },                        -- Relicanth (AncientPower, Earthquake, Yawn, Rest; Sitrus)
        { species = 91, level = 50, moves = { 58, 57, 191, 153 }, item = 212, nature = 3 } } },                      -- Cloyster (Ice Beam, Surf, Spikes, Explosion; NeverMeltIce)
    { id = "divers", name = "i9.divers_name", model = "pkx_agent_m_a3", stage = CAVE, prize = 7200, lose = "whiteout", ai = 8, double = true, intro = "divers_intro", beaten = "divers_beaten", after = "divers_after",
      mons = { { species = 297, level = 50, moves = { 252, 57, 202, 58 }, item = 142, nature = 15 },                 -- Ludicolo (Fake Out, Surf, Giga Drain, Ice Beam; Sitrus) - its Swift Swim...
        { species = 130, level = 51, moves = { 127, 89, 349, 182 }, item = 141, nature = 3 },                        -- ...Gyarados (Waterfall, Earthquake, Dragon Dance, Protect; Lum) - Intimidate
        { species = 331, level = 50, moves = { 242, 127, 89, 182 }, item = 198, nature = 13 },                       -- Sharpedo (Crunch, Waterfall, Earthquake, Protect; Scope Lens)
        { species = 343, level = 51, moves = { 58, 57, 89, 156 }, item = 200, nature = 15 },                         -- Walrein (Ice Beam, Surf, Earthquake, Rest; Leftovers)
        { species = 226, level = 50, moves = { 57, 58, 240, 182 }, item = 200, nature = 10 },                        -- Mantine (Surf, Ice Beam, Rain Dance, Protect; Leftovers)
        { species = 374, level = 50, moves = { 242, 57, 58, 14 }, item = 209, nature = 3 } } },                      -- Huntail (Crunch, Surf, Ice Beam, Swords Dance; Mystic Water)
    -- cpmine4: B4 THE WORKS (rooms/i9_press.lua, rooms/i9_cradles.lua) - Lv 50-52; Shadow DROWZEE (sh183) + Shadow PUPITAR (sh184)
    { id = "press_crew", name = "i9.press_crew_name", model = "pkx_agent_m_a4", stage = CAVE, prize = 7400, lose = "whiteout", ai = 8, double = true, intro = "press_crew_intro", beaten = "press_crew_beaten", after = "press_crew_after",
      mons = { { species = 357, level = 51, moves = { 136, 94, 9, 7 }, item = 207, nature = 3 },                     -- Medicham (Hi Jump Kick, Psychic, ThunderPunch, Fire Punch; Black Belt) - Pure Power
        { species = 340, level = 51, moves = { 89, 53, 153, 182 }, item = 142, nature = 15 },                        -- Camerupt (Earthquake, Flamethrower, Explosion, Protect; Sitrus)
        { species = 126, level = 51, moves = { 53, 280, 9, 94 }, item = 215, nature = 10 },                          -- Magmar (Flamethrower, Brick Break, ThunderPunch, Psychic; Charcoal)
        { species = 229, level = 51, moves = { 53, 242, 269, 182 }, item = 215, nature = 10 },                       -- Houndoom (Flamethrower, Crunch, Taunt, Protect; Charcoal)
        { species = 89, level = 51, moves = { 188, 7, 8, 174 }, item = 200, nature = 3 },                            -- Muk (Sludge Bomb, Fire Punch, Ice Punch, Curse; Leftovers)
        { species = 38, level = 51, moves = { 53, 261, 109, 182 }, item = 141, nature = 10 } } },                    -- Ninetales (Flamethrower, Will-O-Wisp, Confuse Ray, Protect; Lum)
    { id = "nax", name = "i9.nax_name", model = "pkx_kenkyuin_a1", stage = CAVE, prize = 7200, lose = "whiteout", ai = 8, intro = "nax_intro", beaten = "nax_beaten", after = "nax_after",
      mons = { { species = 65, level = 51, moves = { 94, 247, 7, 347 }, item = 214, nature = 10 },                   -- Alakazam (Psychic, Shadow Ball, Fire Punch, Calm Mind; TwistedSpoon)
        { species = 97, level = 51, moves = { 95, 94, 9, 8 }, item = 200, nature = 15 },                             -- Hypno (Hypnosis, Psychic, ThunderPunch, Ice Punch; Leftovers)
        { species = 352, level = 51, moves = { 94, 247, 347, 156 }, item = 200, nature = 10 },                       -- Grumpig (Psychic, Shadow Ball, Calm Mind, Rest; Leftovers)
        { species = 178, level = 51, moves = { 94, 332, 113, 115 }, item = 141, nature = 10 },                       -- Xatu (Psychic, Aerial Ace, Light Screen, Reflect; Lum)
        { species = 349, level = 52, moves = { 157, 94, 115, 153 }, item = 142, nature = 3 } } },                    -- Solrock (Rock Slide, Psychic, Reflect, Explosion; Sitrus)
    { id = "vell", name = "i9.vell_name", model = "pkx_kenkyuin_a1", stage = CAVE, prize = 7400, lose = "whiteout", ai = 8, intro = "vell_intro", beaten = "vell_beaten", after = "vell_after",
      mons = { { species = 96, level = 50, shadow = "sh183" },                                                         -- Shadow DROWZEE
        { species = 199, level = 51, moves = { 57, 94, 58, 347 }, item = 200, nature = 15 },                         -- Slowking (Surf, Psychic, Ice Beam, Calm Mind; Leftovers)
        { species = 394, level = 51, moves = { 94, 85, 247, 95 }, item = 141, nature = 15 },                         -- Gardevoir (Psychic, Thunderbolt, Shadow Ball, Hypnosis; Lum)
        { species = 202, level = 51, moves = { 68, 243, 194, 227 }, item = 142, nature = 8 },                        -- Wobbuffet (Counter, Mirror Coat, Destiny Bond, Encore; Sitrus)
        { species = 203, level = 51, moves = { 94, 89, 242, 347 }, item = 200, nature = 15 } } },                    -- Girafarig (Psychic, Earthquake, Crunch, Calm Mind; Leftovers)
    { id = "oriel", name = "i9.oriel_name", model = "pkx_kenkyuin_a1", stage = CAVE, prize = 7600, lose = "whiteout", ai = 8, intro = "oriel_intro", beaten = "oriel_beaten", after = "oriel_after",
      mons = { { species = 131, level = 52, moves = { 57, 58, 85, 109 }, item = 200, nature = 15 },                  -- Lapras (Surf, Ice Beam, Thunderbolt, Confuse Ray; Leftovers)
        { species = 149, level = 52, moves = { 337, 89, 53, 240 }, item = 141, nature = 3 },                         -- Dragonite (Dragon Claw, Earthquake, Flamethrower, Rain Dance; Lum)
        { species = 143, level = 52, moves = { 34, 89, 156, 214 }, item = 200, nature = 8 },                         -- Snorlax (Body Slam, Earthquake, Rest, Sleep Talk; Leftovers)
        { species = 142, level = 52, moves = { 157, 89, 242, 97 }, item = 187, nature = 13 },                        -- Aerodactyl (Rock Slide, Earthquake, Crunch, Agility; King's Rock)
        { species = 329, level = 52, moves = { 57, 58, 105, 109 }, item = 200, nature = 10 } } },                    -- Milotic (Surf, Ice Beam, Recover, Confuse Ray; Leftovers)
    { id = "gramm", name = "i9.gramm_name", model = "pkx_agent_m_a2", stage = CAVE, prize = 8000, lose = "whiteout", ai = 8, intro = "gramm_intro", beaten = "gramm_beaten", after = "gramm_after",
      mons = { { species = 247, level = 51, shadow = "sh184" },                                                        -- Shadow PUPITAR
        { species = 185, level = 52, moves = { 157, 89, 9, 120 }, item = 204, nature = 3 },                          -- Sudowoodo (Rock Slide, Earthquake, ThunderPunch, Selfdestruct; Hard Stone)
        { species = 141, level = 52, moves = { 14, 163, 246, 89 }, item = 168, nature = 13 },                        -- Kabutops (Swords Dance, Slash, AncientPower, Earthquake; Liechi)
        { species = 68, level = 52, moves = { 238, 157, 89, 7 }, item = 207, nature = 3 },                           -- Machamp (Cross Chop, Rock Slide, Earthquake, Fire Punch; Black Belt)
        { species = 348, level = 52, moves = { 94, 246, 58, 95 }, item = 141, nature = 15 } } },                     -- Lunatone (Psychic, AncientPower, Ice Beam, Hypnosis; Lum)
    -- cpmine4: B5 THE HEARTVEIN (rooms/i9_heart.lua) - WARDEN SKARN (Lv 52-53) and REFINER-ADMIN CAIRN, the boss: a double, Lv 52-54,
    -- Shadow SLOWKING (sh185) + Shadow SALAMENCE (sh186, the ace) - the hardest team in this part of the game
    { id = "skarn", name = "i9.skarn_name", model = "pkx_agent_m_a4", stage = CAVE, prize = 8400, lose = "whiteout", ai = 8, intro = "skarn_intro", beaten = "skarn_beaten", after = "skarn_after",
      mons = { { species = 334, level = 53, moves = { 337, 89, 53, 157 }, item = 141, nature = 3 },                  -- Flygon (Dragon Claw, Earthquake, Flamethrower, Rock Slide; Lum) - was Salamence, CAIRN's Shadow now
        { species = 169, level = 52, moves = { 188, 332, 109, 182 }, item = 200, nature = 13 },                      -- Crobat (Sludge Bomb, Aerial Ace, Confuse Ray, Protect; Leftovers)
        { species = 94, level = 53, moves = { 247, 85, 95, 138 }, item = 213, nature = 10 },                         -- Gengar (Shadow Ball, Thunderbolt, Hypnosis, Dream Eater; Spell Tag)
        { species = 359, level = 52, moves = { 337, 349, 89, 156 }, item = 200, nature = 3 },                        -- Altaria (Dragon Claw, Dragon Dance, Earthquake, Rest; Leftovers)
        { species = 300, level = 52, moves = { 76, 185, 14, 98 }, item = 205, nature = 3 } } },                      -- Shiftry (SolarBeam, Faint Attack, Swords Dance, Quick Attack; Miracle Seed)
    { id = "cairn", name = "i9.cairn_name", model = "pkx_kenkyuin_a1", stage = CAVE, prize = 12000, lose = "whiteout", ai = 8, double = true, intro = "cairn_intro", beaten = "cairn_beaten", after = "cairn_after",
      mons = { { species = 397, level = 54, shadow = "sh186" },                                                        -- Shadow SALAMENCE (the ace; it evolves at 50)
        { species = 199, level = 52, shadow = "sh185" },                                                               -- Shadow SLOWKING (no starters as Shadows: user 2026-12-31)
        { species = 319, level = 53, moves = { 89, 94, 115, 113 }, item = 200, nature = 15 },                        -- Claydol (Earthquake, Psychic, Reflect, Light Screen; Leftovers) - Levitate
        { species = 110, level = 53, moves = { 188, 261, 85, 182 }, item = 200, nature = 15 },                        -- Weezing (Sludge Bomb, Will-O-Wisp, Thunderbolt, Protect; Leftovers) - Levitate
        { species = 384, level = 53, moves = { 231, 89, 157, 334 }, item = 142, nature = 3 },                        -- Aggron (Iron Tail, Earthquake, Rock Slide, Iron Defense; Sitrus)
        { species = 389, level = 53, moves = { 246, 202, 89, 275 }, item = 200, nature = 8 } } },                    -- Cradily (AncientPower, Giga Drain, Earthquake, Ingrain; Leftovers)
    -- cpmine7: B5 had 2 trainers (rule: 5-7+ per level) -> three more on the way in: CRYSTAL TECH ILSE (the west chamber),
    -- EMITTER CHIEF VOSS (the harvested east chamber), the SIDING GUARDS PELL & ROOK (a double by Cairn's carts). Lv 52-53.
    { id = "ilse", name = "i9.ilse_name", model = "pkx_kenkyuin_a1", stage = CAVE, prize = 7800, lose = "whiteout", ai = 8, intro = "ilse_intro", beaten = "ilse_beaten", after = "ilse_after",
      mons = { { species = 121, level = 52, moves = { 57, 94, 85, 105 }, item = 200, nature = 10 },                   -- Starmie (Surf, Psychic, Thunderbolt, Recover; Leftovers)
        { species = 124, level = 52, moves = { 58, 94, 142, 182 }, item = 142, nature = 15 },                        -- Jynx (Ice Beam, Psychic, Lovely Kiss, Protect; Sitrus)
        { species = 82, level = 52, moves = { 85, 86, 199, 192 }, item = 200, nature = 15 },                         -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Zap Cannon; Leftovers)
        { species = 230, level = 53, moves = { 57, 58, 349, 156 }, item = 141, nature = 3 } } },                     -- Kingdra (Surf, Ice Beam, Dragon Dance, Rest; Lum)
    { id = "voss", name = "i9.voss_name", model = "pkx_agent_m_a4", stage = CAVE, prize = 8000, lose = "whiteout", ai = 8, intro = "voss_intro", beaten = "voss_beaten", after = "voss_after",
      mons = { { species = 212, level = 53, moves = { 232, 14, 98, 280 }, item = 141, nature = 3 },                  -- Scizor (Metal Claw, Swords Dance, Quick Attack, Brick Break; Lum)
        { species = 229, level = 52, moves = { 53, 185, 242, 182 }, item = 200, nature = 15 },                       -- Houndoom (Flamethrower, Faint Attack, Crunch, Protect; Leftovers)
        { species = 248, level = 53, moves = { 157, 89, 242, 349 }, item = 142, nature = 3 },                        -- Tyranitar (Rock Slide, Earthquake, Crunch, Dragon Dance; Sitrus)
        { species = 131, level = 52, moves = { 58, 85, 57, 109 }, item = 200, nature = 15 } } },                     -- Lapras (Ice Beam, Thunderbolt, Surf, Confuse Ray; Leftovers)
    { id = "siding", name = "i9.siding_name", model = "pkx_agent_m_a4", stage = CAVE, prize = 7600, lose = "whiteout", ai = 8, double = true, intro = "siding_intro", beaten = "siding_beaten", after = "siding_after",
      mons = { { species = 68, level = 52, moves = { 238, 157, 89, 182 }, item = 142, nature = 3 },                  -- Machamp (Cross Chop, Rock Slide, Earthquake, Protect; Sitrus)
        { species = 103, level = 52, moves = { 76, 94, 79, 241 }, item = 205, nature = 15 },                         -- Exeggutor (SolarBeam, Psychic, Sleep Powder, Sunny Day; Miracle Seed)
        { species = 130, level = 53, moves = { 57, 349, 89, 58 }, item = 141, nature = 3 },                          -- Gyarados (Surf, Dragon Dance, Earthquake, Ice Beam; Lum)
        { species = 208, level = 52, moves = { 89, 231, 201, 182 }, item = 200, nature = 8 } } },                    -- Steelix (Earthquake, Iron Tail, Sandstorm, Protect; Leftovers)
  },
}
