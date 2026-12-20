-- COLOSSEUM+ REGISTEEL round 1: the trainer of LQ12's key quest "The Winding Key" (new character: VOSSLER's winchman at the
-- OLD SHAFT, Pyrite). Post-game E7 levels (10.4: E7 Shadows 60-68). Pyrite's own battle floor (M2_out_bf, by reference).
-- Species by the disc's index (Gen 1-2 = their dex numbers). The + Shadow: sh106 GRAVELER (10.6, appended).
-- Item rows: 142 SITRUS, 200 LEFTOVERS, 222 SOFT SAND.
return {
  kind = "trainers",
  ns = "lq12k",
  list = {
    { id = "dray", name = "dray_name", model = "pkx_worker_m_a1", stage = "M2_out_bf", prize = 4800, lose = "whiteout", ai = 8,
      intro = "dray_intro", after = "dray_after", beaten = "dray_beaten",
      mons = {
        { species = 75, level = 60, shadow = "sh106" },
        { species = 208, level = 60, moves = { 89, 231, 157, 103 }, item = 142 },  -- Steelix (Earthquake, Iron Tail, Rock Slide, Screech; Sitrus)
        { species = 232, level = 59, moves = { 89, 157, 229, 34 }, item = 222 },   -- Donphan (Earthquake, Rock Slide, Rapid Spin, Body Slam; Soft Sand)
      } },
  },
}
