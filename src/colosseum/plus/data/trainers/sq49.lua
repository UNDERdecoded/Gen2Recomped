-- COLOSSEUM+ POSTGAME round 2: SQ49 "Scaffold Sabotage"'s trainer - RIGGER MOSS, who built the new dig's scaffold, with the
-- plan's sh24 Shadow LARVITAR ("the rebuilt hideout's guard", 10.6). Species by the disc's index (Gen 1-2 = dex numbers).
return {
  kind = "trainers",
  ns = "sq49",
  list = {
    { id = "moss", name = "moss_name", model = "pkx_worker_m_a1", stage = "S2_building_1F_2_bf", prize = 3800, lose = "whiteout", ai = 8,
      after = "moss_after_line",
      mons = {
        { species = 246, level = 55, shadow = "sh24" },
        { species = 95, level = 56, moves = { 89, 157, 231, 20 }, item = 142 },  -- Onix (Earthquake, Rock Slide, Iron Tail, Bind; Sitrus)
        { species = 75, level = 56, moves = { 89, 157, 120, 111 }, item = 141 },  -- Graveler (Earthquake, Rock Slide, Self-Destruct, Defense Curl; Lum)
      } },
  },
}
