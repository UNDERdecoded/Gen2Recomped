-- COLOSSEUM+ KYOGRE round 10: TIDEWRACK ATOLL's salvage crew (ns "tw"). SALVAGER DREDGE: Shadow KINGDRA Lv 64 (the roster's
-- row sh145, appended this round) + CLOYSTER / WALREIN / STARMIE / CRAWDAUNT; a knocked-out KINGDRA is met again (dredge2).
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS. The disc's trainer AI by reference (8).
local AI = 8
local TEAM = {
  { species = 230, level = 64, shadow = "sh145" },
  { species = 91, level = 62, moves = { 58, 57, 191, 48 }, item = 141 },   -- Cloyster (Ice Beam, Surf, Spikes, Supersonic)
  { species = 343, level = 62, moves = { 58, 57, 34, 156 }, item = 200 },  -- Walrein (Ice Beam, Surf, Body Slam, Rest)
  { species = 121, level = 62, moves = { 57, 85, 94, 105 }, item = 142 },  -- Starmie (Surf, Thunderbolt, Psychic, Recover)
  { species = 327, level = 63, moves = { 152, 242, 14, 57 }, item = 183 }, -- Crawdaunt (Crabhammer, Crunch, Swords Dance, Surf)
}
return {
  kind = "trainers",
  ns = "tw",
  list = {
    { id = "rook", name = "rook_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 6000, lose = "whiteout", ai = AI,
      intro = "rook_intro", after = "rook_after", beaten = "rook_beaten",
      mons = {
        { species = 73, level = 61, moves = { 188, 57, 58, 92 }, item = 142 },   -- Tentacruel
        { species = 310, level = 61, moves = { 57, 58, 17, 239 }, item = 198 },  -- Pelipper
      } },
    { id = "marlo", name = "marlo_name", model = "pkx_agent_m_a2", stage = "M1_out_bf", prize = 6200, lose = "whiteout", ai = AI,
      intro = "marlo_intro", after = "marlo_after", beaten = "marlo_beaten",
      mons = {
        { species = 224, level = 62, moves = { 56, 58, 63, 60 }, item = 198 },   -- Octillery
        { species = 119, level = 62, moves = { 127, 32, 97, 104 }, item = 142 }, -- Seaking
      } },
    { id = "gant", name = "gant_name", model = "pkx_hunter_m_a1", stage = "M2_cave_3F_1_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "gant_intro", after = "gant_after", beaten = "gant_beaten",
      mons = {
        { species = 171, level = 62, moves = { 85, 57, 109, 86 }, item = 141 },  -- Lanturn
        { species = 331, level = 62, moves = { 242, 57, 89, 104 }, item = 183 }, -- Sharpedo
      } },
    { id = "holl", name = "holl_name", model = "pkx_agent_m_a1", stage = "M2_cave_3F_1_bf", prize = 6400, lose = "whiteout", ai = AI,
      intro = "holl_intro", after = "holl_after", beaten = "holl_beaten",
      mons = {
        { species = 117, level = 63, moves = { 57, 58, 104, 239 }, item = 198 }, -- Seadra
        { species = 222, level = 63, moves = { 57, 58, 105, 156 }, item = 200 }, -- Corsola
      } },
    { id = "dredge", double = false, name = "dredge_name", model = "pkx_hunter_m_a1", stage = "M2_cave_3F_1_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "dredge_after", mons = TEAM },
    { id = "dredge2", double = false, name = "dredge_name", model = "pkx_hunter_m_a1", stage = "M2_cave_3F_1_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "dredge_after", mons = TEAM },
  },
}
