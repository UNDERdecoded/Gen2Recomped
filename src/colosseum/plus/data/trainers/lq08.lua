-- COLOSSEUM+ KYOGRE round 9: LQ08 "Silver in the Storm" (Lugia; ns "lq08"; COLOSSEUM_PLUS.md 8 - the row). CAPTAIN MORROW, the
-- gang's ship captain: Shadow LUGIA Lv 70 (the roster's row sh32) + TENTACRUEL / SHARPEDO / MANTINE / LAPRAS (the row's team);
-- a knocked-out LUGIA is met again (morrow2). His crew: SAILOR SKIFF (the shoals' skerry), DECKHAND VANE (the grotto's air
-- cave), BOSUN GAFF (the hold). Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS. AI by reference.
local AI = 8
local TEAM = {
  { species = 249, level = 70, shadow = "sh32" },
  { species = 73, level = 67, moves = { 188, 57, 58, 92 }, item = 142 },    -- Tentacruel (Sludge Bomb, Surf, Ice Beam, Toxic)
  { species = 331, level = 67, moves = { 242, 57, 89, 104 }, item = 183 },  -- Sharpedo (Crunch, Surf, Earthquake, Double Team)
  { species = 226, level = 67, moves = { 57, 58, 17, 109 }, item = 200 },   -- Mantine (Surf, Ice Beam, Wing Attack, Confuse Ray)
  { species = 131, level = 68, moves = { 57, 58, 85, 34 }, item = 141 },    -- Lapras (Surf, Ice Beam, Thunderbolt, Body Slam)
}
return {
  kind = "trainers",
  ns = "lq08",
  list = {
    { id = "skiff", name = "skiff_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "skiff_intro", after = "skiff_after", beaten = "skiff_beaten",
      mons = {
        { species = 310, level = 64, moves = { 57, 58, 17, 239 }, item = 142 },  -- Pelipper (Surf, Ice Beam, Wing Attack, Twister)
        { species = 171, level = 64, moves = { 85, 57, 109, 86 }, item = 198 },  -- Lanturn (Thunderbolt, Surf, Confuse Ray, Thunder Wave)
      } },
    { id = "vane", name = "vane_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 6600, lose = "whiteout", ai = AI,
      intro = "vane_intro", after = "vane_after", beaten = "vane_beaten",
      mons = {
        { species = 224, level = 65, moves = { 56, 58, 63, 60 }, item = 198 },   -- Octillery
        { species = 91, level = 65, moves = { 58, 57, 191, 48 }, item = 141 },   -- Cloyster
      } },
    { id = "gaff", name = "gaff_name", model = "pkx_hunter_m_a1", stage = "D1_labo_B1_bf", prize = 6800, lose = "whiteout", ai = AI,
      intro = "gaff_intro", after = "gaff_after", beaten = "gaff_beaten",
      mons = {
        { species = 327, level = 66, moves = { 152, 242, 14, 57 }, item = 183 }, -- Crawdaunt
        { species = 117, level = 66, moves = { 57, 58, 104, 239 }, item = 198 }, -- Seadra
      } },
    { id = "morrow", double = false, name = "morrow_name", model = "pkx_hunter_m_a1", stage = "D1_labo_B1_bf", prize = 14000, lose = "whiteout", ai = AI,
      after = "morrow_after", mons = TEAM },
    { id = "morrow2", double = false, name = "morrow_name", model = "pkx_hunter_m_a1", stage = "D1_labo_B1_bf", prize = 14000, lose = "whiteout", ai = AI,
      after = "morrow_after", mons = TEAM },
  },
}
