-- COLOSSEUM+ KYOGRE round 12: the KEY QUEST's trainer (ns "lq06k"; "The Boom Key"): BOOM WARDEN GRISK, the net raiders'
-- boom-tender, at the Isles' camp jetty - + Shadow TENTACRUEL (sh156, appended this round); he carries the BOOM KEY.
-- Post-E5 levels, the disc's trainer AI by reference (ai = 8). Item rows: 141 LUM, 142 SITRUS, 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "lq06k",
  list = {
    { id = "grisk", name = "grisk_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 6000, lose = "whiteout", ai = AI,
      intro = "grisk_battle", after = "grisk_after", beaten = "grisk_lost",
      mons = {
        { species = 73, level = 60, shadow = "sh156" },
        { species = 171, level = 58, moves = { 57, 85, 109, 240 }, item = 142 },  -- Lanturn (Surf, Thunderbolt, Confuse Ray, Rain Dance; Sitrus)
        { species = 87, level = 58, moves = { 58, 57, 156, 214 }, item = 200 },   -- Dewgong (Ice Beam, Surf, Rest, Sleep Talk; Leftovers)
      } },
  },
}
