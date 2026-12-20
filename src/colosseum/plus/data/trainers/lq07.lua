-- COLOSSEUM+ KYOGRE round 8: LQ07 "The Wreck Reef" (Latios; ns "lq07"; COLOSSEUM_PLUS.md 8). RELL, HASK's partner, in the
-- poachers' half-sunk ship: Shadow LATIOS Lv 64 (the roster's row sh31) + GYARADOS / OCTILLERY / MIGHTYENA (the row's team);
-- a knocked-out LATIOS is met again (rell2). His crew: DECKHAND TACK (the deck), DECKHAND BRINE (the hold).
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS. The disc's trainer AI by reference (8).
local AI = 8
local TEAM = {
  { species = 408, level = 64, shadow = "sh31" },
  { species = 130, level = 62, moves = { 127, 242, 89, 349 }, item = 200 },  -- Gyarados (Waterfall, Crunch, Earthquake, Dragon Dance)
  { species = 224, level = 62, moves = { 56, 58, 63, 60 }, item = 198 },     -- Octillery (Hydro Pump, Ice Beam, Hyper Beam, Psybeam)
  { species = 287, level = 62, moves = { 242, 36, 46, 98 }, item = 183 },    -- Mightyena (Crunch, Take Down, Roar, Quick Attack)
}
return {
  kind = "trainers",
  ns = "lq07",
  list = {
    { id = "tack", name = "tack_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 5800, lose = "whiteout", ai = AI,
      intro = "tack_intro", after = "tack_after", beaten = "tack_beaten",
      mons = {
        { species = 73, level = 60, moves = { 188, 57, 58, 92 }, item = 142 },   -- Tentacruel
        { species = 119, level = 60, moves = { 127, 32, 97, 104 }, item = 198 }, -- Seaking
      } },
    { id = "brine", name = "brine_name", model = "pkx_agent_m_a2", stage = "D1_labo_B1_bf", prize = 6000, lose = "whiteout", ai = AI,
      intro = "brine_intro", after = "brine_after", beaten = "brine_beaten",
      mons = {
        { species = 331, level = 61, moves = { 242, 57, 89, 104 }, item = 183 }, -- Sharpedo
        { species = 171, level = 61, moves = { 85, 57, 109, 86 }, item = 142 },  -- Lanturn
      } },
    { id = "rell", double = false, name = "rell_name", model = "pkx_hunter_m_a1", stage = "D1_labo_B1_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "rell_after", mons = TEAM },
    { id = "rell2", double = false, name = "rell_name", model = "pkx_hunter_m_a1", stage = "D1_labo_B1_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "rell_after", mons = TEAM },
  },
}
