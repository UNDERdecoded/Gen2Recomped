-- COLOSSEUM+ KYOGRE round 12: the KEY QUEST's trainer of LQ08 (ns "lq08k"; "The Storm Glass"): LOOKOUT CRADDOCK, CAPTAIN
-- MORROW's storm lookout on the Isles' lighthouse knoll - + Shadow GYARADOS (sh158); he carries the STORM GLASS. The disc's
-- trainer AI by reference (ai = 8). Item rows: 141 LUM, 142 SITRUS, 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "lq08k",
  list = {
    { id = "craddock", name = "craddock_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 6600, lose = "whiteout", ai = AI,
      intro = "craddock_battle", after = "craddock_after", beaten = "craddock_lost",
      mons = {
        { species = 130, level = 64, shadow = "sh158" },
        { species = 125, level = 62, moves = { 85, 9, 238, 113 }, item = 142 },  -- Electabuzz (Thunderbolt, Thunder Punch, Cross Chop, Light Screen; Sitrus)
        { species = 178, level = 62, moves = { 94, 95, 248, 109 }, item = 200 }, -- Xatu (Psychic, Hypnosis, Future Sight, Confuse Ray; Leftovers)
      } },
  },
}
