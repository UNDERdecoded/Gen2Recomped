-- COLOSSEUM+ KYOGRE round 12: the KEY QUESTS' trainers of LQ07 / LQ08 (ns "lq07k" / "lq08k" are two files; this one is
-- "lq07k": "The Boarding Line"): RUNNER TAPP, HASK's crew runner, rowed in to THE SKERRY's beacon - + Shadow SEADRA (sh157);
-- he carries the GRAPNEL. The disc's trainer AI by reference (ai = 8). Item rows: 141 LUM, 142 SITRUS, 198 SCOPE LENS.
local AI = 8
return {
  kind = "trainers",
  ns = "lq07k",
  list = {
    { id = "tapp", name = "tapp_name", model = "pkx_agent_m_a2", stage = "M1_out_bf", prize = 6200, lose = "whiteout", ai = AI,
      intro = "tapp_battle", after = "tapp_after", beaten = "tapp_lost",
      mons = {
        { species = 117, level = 62, shadow = "sh157" },
        { species = 119, level = 60, moves = { 127, 32, 97, 104 }, item = 198 },  -- Seaking (Waterfall, Horn Drill, Agility, Double Team; Scope Lens)
        { species = 229, level = 60, moves = { 53, 242, 46, 185 }, item = 141 },  -- Houndoom (Flamethrower, Crunch, Roar, Faint Attack; Lum)
      } },
  },
}
