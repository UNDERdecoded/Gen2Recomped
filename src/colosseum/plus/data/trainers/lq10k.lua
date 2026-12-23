-- COLOSSEUM+ KYOGRE round 14: the KEY QUEST's trainer (ns "lq10k"; "The Keystone"): DIGGER BRACK, CRAG's lookout over the
-- SUNKEN SHRINE's east colonnade - + Shadow RHYHORN (sh159). A sight trainer (the drift he watches holds the keystone).
-- The disc's trainer AI by reference (ai = 8). Item rows: 141 LUM, 142 SITRUS, 200 LEFTOVERS.
local AI = 8
return {
  kind = "trainers",
  ns = "lq10k",
  list = {
    { id = "brack", name = "brack_name", model = "pkx_hunter_m_a1", stage = "M1_out_bf", prize = 6200, lose = "whiteout", ai = AI,
      intro = "brack_intro", after = "brack_after", beaten = "brack_beaten",
      mons = {
        { species = 111, level = 64, shadow = "sh159" },
        { species = 76, level = 62, moves = { 89, 157, 153, 120 }, item = 142 },   -- Golem (Earthquake, Rock Slide, Explosion, Self-Destruct; Sitrus)
        { species = 232, level = 62, moves = { 89, 229, 157, 46 }, item = 200 },   -- Donphan (Earthquake, Rapid Spin, Rock Slide, Roar; Leftovers)
      } },
  },
}
