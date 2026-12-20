-- COLOSSEUM+ KYOGRE round 7: LQ06 "Nets over the Isles" (Latias; ns "lq06"; COLOSSEUM_PLUS.md 8). HASK, a Snagem poacher,
-- and his crew on the Saltwind Isles' outer isles. HASK: Shadow LATIAS Lv 64 (the roster's own row sh30) + PELIPPER /
-- SHARPEDO / CRAWDAUNT (the row's team). A knocked-out LATIAS is met again (hask2: the rematch, as ONDRA's KYOGRE).
-- Item rows: 141 LUM, 142 SITRUS, 183 QUICK CLAW, 198 SCOPE LENS, 200 LEFTOVERS. The disc's trainer AI by reference (8).
local AI = 8
local TEAM = {
  { species = 407, level = 64, shadow = "sh30" },
  { species = 310, level = 62, moves = { 57, 58, 17, 239 }, item = 142 },   -- Pelipper (Surf, Ice Beam, Wing Attack, Twister; Sitrus)
  { species = 331, level = 62, moves = { 242, 57, 89, 104 }, item = 183 },  -- Sharpedo (Crunch, Surf, Earthquake, Double Team; Quick Claw)
  { species = 327, level = 62, moves = { 152, 242, 14, 58 }, item = 141 },  -- Crawdaunt (Crabhammer, Crunch, Swords Dance, Ice Beam; Lum)
}
return {
  kind = "trainers",
  ns = "lq06",
  list = {
    { id = "dorry", name = "dorry_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 5400, lose = "whiteout", ai = AI,
      intro = "dorry_intro", after = "dorry_after", beaten = "dorry_beaten",
      mons = {
        { species = 119, level = 58, moves = { 127, 32, 97, 104 }, item = 198 },  -- Seaking (Waterfall, Horn Drill, Agility, Double Team)
        { species = 91, level = 58, moves = { 58, 57, 191, 48 }, item = 141 },    -- Cloyster (Ice Beam, Surf, Spikes, Supersonic)
      } },
    { id = "prue", name = "prue_name", model = "pkx_akami_f_a1", stage = "M1_out_bf", prize = 5600, lose = "whiteout", ai = AI,
      intro = "prue_intro", after = "prue_after", beaten = "prue_beaten",
      mons = {
        { species = 73, level = 59, moves = { 188, 57, 58, 92 }, item = 142 },     -- Tentacruel
        { species = 224, level = 59, moves = { 56, 58, 63, 60 }, item = 198 },     -- Octillery
      } },
    { id = "cole", name = "cole_name", model = "pkx_agent_m_a2", stage = "M1_out_bf", prize = 5800, lose = "whiteout", ai = AI,
      intro = "cole_intro", after = "cole_after", beaten = "cole_beaten",
      mons = {
        { species = 327, level = 60, moves = { 152, 242, 14, 57 }, item = 183 },  -- Crawdaunt
        { species = 22, level = 60, moves = { 65, 97, 161, 98 }, item = 141 },    -- Fearow
        { species = 117, level = 60, moves = { 57, 58, 104, 239 }, item = 198 },  -- Seadra
      } },
    { id = "hask", double = false, name = "hask_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "hask_after", mons = TEAM },
    { id = "hask2", double = false, name = "hask_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 12000, lose = "whiteout", ai = AI,
      after = "hask_after", mons = TEAM },
  },
}
