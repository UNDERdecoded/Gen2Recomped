-- COLOSSEUM+ POSTGAME round 1: the trainers of chapter E2 "Recovery Squad" (COLOSSEUM_PLUS.md 3.5 E2, 10.6) - the
-- Cipher survivors' RECOVERY SQUAD under BRASK (new characters; BRASK and DACE return from I3 / I1). Eight hidden CELLS
-- across Orre, one cell hand at the door (sight) and one CELL BOSS each (talk), BRASK last. Post-game levels (10.4: E2
-- after the credits, before E3-E8: 52-60). The disc's trainer AI by reference (`ai`, as E17).
-- Shadows (the roster): the plan's E2 rows sh20 DRATINI (cell 2), sh21 BAGON (cell 4), sh22 BELDUM (cell 6), sh23 SCIZOR
-- (BRASK, cell 8) and POSTGAME r1's sh77 SCYTHER (cell 1), sh78 PARASECT (cell 3; roster r1: was HERACROSS, the disc's own Shadow), sh79 SHELGON (cell 5), sh80 METANG
-- (DACE, cell 7). Every CELL BOSS is also a RECOVERY holder: `reissue = { slots, chapter = "E2", recover = true }` -
-- the 3.7 rows still owed (knocked out once) AND the gone ones (re-issued and knocked out again) come back in front of
-- his own team (plus/postgame/Recovery; PlusShadow.reissueExpand), cell after cell, until each one is snagged - 2 levels
-- up (postgame1 play: at +5 BRASK's double whited out the post-credits party twice).
-- Species by the disc's index (Gen 1-2 = their dex numbers; Hoenn = the disc's index: 396 SHELGON, 399 METANG).
-- Items: 142 SITRUS, 141 LUM, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS, 208 MAGNET, 211 POISON BARB, 215 CHARCOAL.
local AI = 8
local REC1 = { slots = 1, chapter = "E2", levels = 2, recover = true }
local REC2 = { slots = 2, chapter = "E2", levels = 2, recover = true }
return {
  kind = "trainers",
  ns = "e2",
  list = {
    -- CELL 1: THE FUEL CELLAR (Outskirt Stand)
    { id = "lida", name = "lida_name", model = "pkx_agent_f_a1", stage = "S1_out_bf", prize = 3200, lose = "whiteout", ai = AI,
      intro = "lida_intro", after = "lida_after", beaten = "lida_beaten",
      mons = {
        { species = 59, level = 51, moves = { 53, 242, 98, 46 }, item = 215 },         -- Arcanine (Flamethrower, Crunch, Quick Attack, Roar; Charcoal)
        { species = 125, level = 51, moves = { 9, 7, 129, 86 }, item = 183 },          -- Electabuzz (ThunderPunch, Fire Punch, Swift, Thunder Wave; Quick Claw)
      } },
    { id = "rusk", name = "rusk_name", model = "pkx_agent_m_a2", stage = "S1_out_bf", prize = 4400, lose = "whiteout", ai = AI,
      after = "rusk_after", reissue = REC1,
      mons = {
        { species = 123, level = 54, shadow = "sh77" },
        { species = 82, level = 53, moves = { 85, 86, 103, 129 }, item = 208 },        -- Magneton (Thunderbolt, Thunder Wave, Screech, Swift; Magnet)
        { species = 76, level = 54, moves = { 89, 157, 153, 46 }, item = 142 },        -- Golem (Earthquake, Rock Slide, Explosion, Roar; Sitrus)
      } },
    -- CELL 2: THE COLD STORE (Pyrite)
    { id = "nola", name = "nola_name", model = "pkx_kenkyuin_a1", stage = "M2_out_bf", prize = 3300, lose = "whiteout", ai = AI,
      intro = "nola_intro", after = "nola_after", beaten = "nola_beaten",
      mons = {
        { species = 87, level = 52, moves = { 58, 57, 156, 32 }, item = 200 },         -- Dewgong (Ice Beam, Surf, Rest, Horn Drill)
        { species = 124, level = 52, moves = { 8, 94, 142, 95 }, item = 141 },         -- Jynx (Ice Punch, Psychic, Lovely Kiss, Hypnosis... Lum)
      } },
    { id = "voss", name = "voss_name", model = "pkx_agent_m_a3", stage = "M2_out_bf", prize = 4500, lose = "whiteout", ai = AI,
      after = "voss_after", reissue = REC1,
      mons = {
        { species = 147, level = 55, shadow = "sh20" },
        { species = 131, level = 55, moves = { 58, 85, 57, 109 }, item = 142 },        -- Lapras (Ice Beam, Thunderbolt, Surf, Confuse Ray; Sitrus)
        { species = 91, level = 54, moves = { 58, 191, 153, 128 }, item = 183 },       -- Cloyster (Ice Beam, Spikes, Explosion, Clamp; Quick Claw)
      } },
    -- CELL 3: THE ROOT CELLAR (Agate)
    { id = "fern", name = "fern_name", model = "pkx_hunter_f_a2", stage = "M3_out_bf", prize = 3300, lose = "whiteout", ai = AI,
      intro = "fern_intro", after = "fern_after", beaten = "fern_beaten",
      mons = {
        { species = 49, level = 52, moves = { 94, 188, 78, 324 }, item = 141 },        -- Venomoth (Psychic, Sludge Bomb, Stun Spore, Signal Beam)
        { species = 47, level = 53, moves = { 202, 147, 163, 92 }, item = 200 },       -- Parasect (Giga Drain, Spore, Slash, Toxic)
      } },
    { id = "holle", name = "holle_name", model = "pkx_agent_f_a1", stage = "M3_out_bf", prize = 4600, lose = "whiteout", ai = AI,
      after = "holle_after", reissue = REC1,
      mons = {
        { species = 47, level = 55, shadow = "sh78" },
        { species = 45, level = 55, moves = { 76, 188, 78, 241 }, item = 142 },        -- Vileplume (SolarBeam, Sludge Bomb, Stun Spore, Sunny Day; Sitrus)
        { species = 168, level = 54, moves = { 188, 324, 101, 92 }, item = 211 },      -- Ariados (Sludge Bomb, Signal Beam, Night Shade, Toxic; Poison Barb)
      } },
    -- CELL 4: THE QUARRY HUT (Mt. Battle)
    { id = "tobe", name = "tobe_name", model = "pkx_worker_m_a1", stage = "D2_out_bf", prize = 3400, lose = "whiteout", ai = AI,
      intro = "tobe_intro", after = "tobe_after", beaten = "tobe_beaten",
      mons = {
        { species = 112, level = 54, moves = { 89, 157, 23, 30 }, item = 142 },        -- Rhydon (Earthquake, Rock Slide, Stomp, Horn Attack)
        { species = 28, level = 53, moves = { 89, 163, 157, 14 }, item = 183 },        -- Sandslash (Earthquake, Slash, Rock Slide, Swords Dance)
      } },
    { id = "garnet", name = "garnet_name", model = "pkx_agent_m_a4", stage = "D2_out_bf", prize = 4800, lose = "whiteout", ai = AI,
      after = "garnet_after", reissue = REC1,
      mons = {
        { species = 395, level = 55, shadow = "sh21" },
        { species = 230, level = 56, moves = { 57, 58, 225, 97 }, item = 142 },       -- Kingdra (Surf, Ice Beam, DragonBreath, Agility; Sitrus)
        { species = 130, level = 56, moves = { 57, 242, 89, 46 }, item = 141 },        -- Gyarados (Surf, Crunch, Earthquake, Roar; Lum)
      } },
    -- CELL 5: THE PUMP ROOM (the Under): the squad's clerk keeps the "lost" Shadows' cages - two recovery slots
    { id = "ira", name = "ira_name", model = "pkx_agent_m_a1", stage = "M4_out_bf", prize = 3500, lose = "whiteout", ai = AI,
      intro = "ira_intro", after = "ira_after", beaten = "ira_beaten",
      mons = {
        { species = 195, level = 54, moves = { 89, 57, 92, 156 }, item = 200 },        -- Quagsire (Earthquake, Surf, Toxic, Rest)
        { species = 171, level = 54, moves = { 85, 57, 109, 86 }, item = 141 },        -- Lanturn (Thunderbolt, Surf, Confuse Ray, Thunder Wave)
      } },
    { id = "mott", name = "mott_name", model = "pkx_kenkyuin_a1", stage = "M4_out_bf", prize = 5000, lose = "whiteout", ai = AI,
      after = "mott_after", reissue = REC2,
      mons = {
        { species = 396, level = 56, shadow = "sh79" },
        { species = 233, level = 56, moves = { 94, 85, 58, 105 }, item = 200 },       -- Porygon2 (Psychic, Thunderbolt, Ice Beam, Recover; Leftovers)
        { species = 82, level = 55, moves = { 85, 86, 103, 129 }, item = 208 },        -- Magneton
      } },
    -- CELL 6: THE SERVICE BAY (Realgam Tower)
    { id = "wyn", name = "wyn_name", model = "pkx_agent_f_a1", stage = "D4_dome_2_bf", prize = 3600, lose = "whiteout", ai = AI,
      intro = "wyn_intro", after = "wyn_after", beaten = "wyn_beaten",
      mons = {
        { species = 178, level = 55, moves = { 94, 332, 109, 95 }, item = 141 },       -- Xatu (Psychic, Aerial Ace, Confuse Ray, Hypnosis... )
        { species = 203, level = 54, moves = { 94, 85, 242, 97 }, item = 142 },        -- Girafarig (Psychic, Thunderbolt, Crunch, Agility)
      } },
    { id = "esker", name = "esker_name", model = "pkx_agent_m_a6", stage = "D4_dome_2_bf", prize = 5200, lose = "whiteout", ai = AI,
      after = "esker_after", reissue = REC1,
      mons = {
        { species = 398, level = 55, shadow = "sh22" },
        { species = 205, level = 56, moves = { 191, 229, 89, 153 }, item = 200 },     -- Forretress (Spikes, Rapid Spin, Earthquake, Explosion)
        { species = 208, level = 57, moves = { 89, 231, 157, 103 }, item = 142 },      -- Steelix (Earthquake, Iron Tail, Rock Slide, Screech)
      } },
    -- CELL 7: DACE's SCRAP SHACK (the Snagem hideout's yard): his lookout, then DACE (the third egg from I1)
    { id = "skiv", name = "skiv_name", model = "pkx_thief_m_a1", stage = "S1_out_bf", prize = 3600, lose = "whiteout", ai = AI,
      intro = "skiv_intro", after = "skiv_after", beaten = "skiv_beaten",
      mons = {
        { species = 229, level = 55, moves = { 53, 242, 261, 46 }, item = 215 },      -- Houndoom (Flamethrower, Crunch, Will-O-Wisp, Roar)
        { species = 110, level = 55, moves = { 188, 261, 114, 85 }, item = 200 },     -- Weezing (Sludge Bomb, Will-O-Wisp, Haze, Thunderbolt)
      } },
    { id = "dace", name = "dace_name", model = "pkx_agent_m_a1", stage = "S1_out_bf", prize = 5300, lose = "whiteout", ai = AI,
      after = "dace_after", reissue = REC1,
      mons = {
        { species = 399, level = 57, shadow = "sh80" },
        { species = 97, level = 55, moves = { 94, 95, 138, 9 }, item = 141 },         -- Hypno (Psychic, Hypnosis, Dream Eater, ThunderPunch)
        { species = 89, level = 56, moves = { 188, 7, 8, 153 }, item = 183 },         -- Muk (Sludge Bomb, Fire Punch, Ice Punch, Explosion)
      } },
    -- CELL 8: BRASK's PIT (the Cipher Lab's mesa): the pit guard, then BRASK himself (a double; two recovery slots)
    { id = "rolf", name = "rolf_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 3800, lose = "whiteout", ai = AI,
      intro = "rolf_intro", after = "rolf_after", beaten = "rolf_beaten",
      mons = {
        { species = 68, level = 57, moves = { 280, 7, 157, 89 }, item = 142 },        -- Machamp (Brick Break, Fire Punch, Rock Slide, Earthquake)
        { species = 217, level = 57, moves = { 216, 89, 242, 14 }, item = 183 },      -- Ursaring (Return, Earthquake, Crunch, Swords Dance)
      } },
    { id = "brask", name = "brask_name", model = "pkx_agent_m_a3", stage = "D1_labo_B1_bf", prize = 9000, lose = "whiteout", ai = AI, double = true,
      after = "brask_after", reissue = REC2,
      mons = {
        { species = 212, level = 57, shadow = "sh23" },
        { species = 208, level = 55, moves = { 89, 231, 157, 103 }, item = 142 },     -- Steelix
        { species = 229, level = 55, moves = { 53, 242, 261, 46 }, item = 215 },      -- Houndoom
        -- (postgame1 play: with two recovery slots a six-strong double whited out the post-credits party; three of his own)
      } },
  },
}
