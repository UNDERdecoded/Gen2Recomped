-- COLOSSEUM+ RAYQUAZA round 7: the trainers of chapter E14 "The Glass Labyrinth" (COLOSSEUM_PLUS.md 3.5 E14, 8 LQ18, 31.18) -
-- the Collector's RETRIEVAL TEAM (new characters): three hands, the TRACKER and the PSYCHIC (their captain VANE is LQ18's -
-- trainers/lq18.lua). Post-game E14 levels (10.4: E11-E14 72-78), the disc's trainer AI by reference (ai = 8), battle floors
-- by reference (the desert valley on the flats, Realgam's dome inside the glass).
-- + Shadows (10.6, appended after the last row): sh152 NIDOKING (RHET), sh153 ESPEON (CELA).
-- Species by the disc's index (Gen 1-2 = their dex numbers). Item rows: 141 LUM, 142 SITRUS, 179 BRIGHTPOWDER, 183 QUICK CLAW,
-- 186 CHOICE BAND, 200 LEFTOVERS, 208 MAGNET, 216 BLACKGLASSES.
-- cpcred1 (user 2026-12-26: Mew / Mewtwo rescued BEFORE the credits): E14 follows E13 in Mt. Battle's window, so the levels
-- moved to that band: 70->41, 71->42, 72->43, 74->44 (marked --[[cpcred1]]).
local AI = 8
local DESERT = "D2_valley_1_bf"
local GLASS = "D4_dome_2_bf"
return {
  kind = "trainers",
  ns = "e14",
  list = {
    -- the hands at the camp (no Shadows)
    { id = "doren", name = "doren_name", model = "pkx_hunter_m_a1", stage = DESERT, prize = 7400, lose = "whiteout", ai = AI,
      intro = "doren_intro", after = "doren_after", beaten = "doren_beaten",
      mons = {
        { species = 28, level = 41 --[[cpcred1]], moves = { 89, 163, 157, 201 }, item = 183 },   -- Sandslash (Earthquake, Slash, Rock Slide, Sandstorm; Quick Claw)
        { species = 42, level = 41 --[[cpcred1]], moves = { 44, 17, 109, 92 }, item = 141 },     -- Golbat (Bite, Wing Attack, Confuse Ray, Toxic; Lum)
        { species = 105, level = 42 --[[cpcred1]], moves = { 89, 157, 155, 37 }, item = 200 },   -- Marowak (Earthquake, Rock Slide, Bonemerang, Thrash; Leftovers)
      } },
    { id = "ivo", name = "ivo_name", model = "pkx_worker_m_a1", stage = DESERT, prize = 7400, lose = "whiteout", ai = AI,
      intro = "ivo_intro", after = "ivo_after", beaten = "ivo_beaten",
      mons = {
        { species = 101, level = 41 --[[cpcred1]], moves = { 85, 86, 129, 153 }, item = 142 },   -- Electrode (Thunderbolt, Thunder Wave, Swift, Explosion; Sitrus)
        { species = 82, level = 42 --[[cpcred1]], moves = { 85, 86, 199, 192 }, item = 208 },    -- Magneton (Thunderbolt, Thunder Wave, Lock-On, Zap Cannon; Magnet)
      } },
    { id = "pell", name = "pell_name", model = "pkx_agent_m_a2", stage = GLASS, prize = 7800, lose = "whiteout", ai = AI,
      intro = "pell_intro", after = "pell_after", beaten = "pell_beaten",
      mons = {
        { species = 89, level = 42 --[[cpcred1]], moves = { 188, 92, 151, 89 }, item = 200 },    -- Muk (Sludge Bomb, Toxic, Acid Armor, Earthquake; Leftovers)
        { species = 121, level = 43 --[[cpcred1]], moves = { 57, 94, 85, 105 }, item = 142 },    -- Starmie (Surf, Psychic, Thunderbolt, Recover; Sitrus)
        { species = 241, level = 42 --[[cpcred1]], moves = { 34, 208, 89, 85 }, item = 141 },    -- Miltank (Body Slam, Milk Drink, Earthquake, Thunderbolt; Lum)
      } },
    -- (round 7 tune after a play loss: the hounds Lv 70 like the camp hands, no BlackGlasses / Quick Claw; Nidoking stays the roster's 72)
    -- TRACKER RHET (the team's tracker - doc: "tracker -> psychic -> captain"): Shadow NIDOKING + his hounds; drops the PSI COMPASS
    { id = "rhet", name = "rhet_name", model = "pkx_hunter_m_a1", stage = GLASS, prize = 9800, lose = "whiteout", ai = AI,
      intro = "rhet_intro", after = "rhet_after", beaten = "rhet_beaten",
      mons = {
        { species = 34, level = 43 --[[cpcred1]], shadow = "sh152" },
        { species = 229, level = 41 --[[cpcred1]], moves = { 53, 242, 185, 269 }, item = 142 },  -- Houndoom (Flamethrower, Crunch, Faint Attack, Taunt; Sitrus - round 7 tune: was BlackGlasses)
        { species = 51, level = 41 --[[cpcred1]], moves = { 89, 157, 163, 91 }, item = 141 },    -- Dugtrio (Earthquake, Rock Slide, Slash, Dig; Lum - round 7 tune: was Quick Claw)
        { species = 22, level = 41 --[[cpcred1]], moves = { 65, 98, 97, 228 }, item = 141 },     -- Fearow (Drill Peck, Quick Attack, Agility, Pursuit; Lum)
      } },
    { id = "rhet2", name = "rhet_name", model = "pkx_hunter_m_a1", stage = GLASS, prize = 9800, lose = "whiteout", ai = AI,
      after = "rhet_after", beaten = "rhet_beaten",
      mons = {
        { species = 229, level = 41 --[[cpcred1]], moves = { 53, 242, 185, 269 }, item = 142 },
        { species = 51, level = 41 --[[cpcred1]], moves = { 89, 157, 163, 91 }, item = 141 },
        { species = 22, level = 41 --[[cpcred1]], moves = { 65, 98, 97, 228 }, item = 141 },
      } },
    -- PSYCHIC CELA (the team's psychic, who folds the room): Shadow ESPEON + her mind-readers
    { id = "cela", name = "cela_name", model = "pkx_agent_f_a1", stage = GLASS, prize = 10400, lose = "whiteout", ai = AI,
      intro = "cela_intro", after = "cela_after", beaten = "cela_beaten",
      mons = {
        { species = 196, level = 44 --[[cpcred1]], shadow = "sh153" },
        { species = 178, level = 43 --[[cpcred1]], moves = { 94, 65, 248, 109 }, item = 179 },   -- Xatu (Psychic, Drill Peck, Future Sight, Confuse Ray; BrightPowder)
        { species = 199, level = 43 --[[cpcred1]], moves = { 94, 57, 58, 133 }, item = 200 },    -- Slowking (Psychic, Surf, Ice Beam, Amnesia; Leftovers)
        { species = 124, level = 43 --[[cpcred1]], moves = { 58, 94, 142, 113 }, item = 142 },   -- Jynx (Ice Beam, Psychic, Lovely Kiss, Light Screen; Sitrus)
      } },
    { id = "cela2", name = "cela_name", model = "pkx_agent_f_a1", stage = GLASS, prize = 10400, lose = "whiteout", ai = AI,
      after = "cela_after", beaten = "cela_beaten",
      mons = {
        { species = 178, level = 43 --[[cpcred1]], moves = { 94, 65, 248, 109 }, item = 179 },
        { species = 199, level = 43 --[[cpcred1]], moves = { 94, 57, 58, 133 }, item = 200 },
        { species = 124, level = 43 --[[cpcred1]], moves = { 58, 94, 142, 113 }, item = 142 },
      } },
  },
}
