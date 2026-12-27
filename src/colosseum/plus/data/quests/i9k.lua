-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4): THE BRIGHTVEIN's key item - the LUMEN HEART (+ row 0x7E80, plan 3.6; a fist-sized shard of
-- the relit Heartstone). Not a tracked quest: it only carries the key (plus/legends/LegendKeys). Quest i9's dawn epilogue sets its
-- own flag `i9.lumen`, listed in `keep`, so the key is owned from that moment (a quest may only set its own flags).
-- Its effects (Glow +20 %, faster Relic Stone purification - the plan's proposals) are MINE-5's.
return {
  kind = "quest",
  id = "i9k",
  title = "The Lumen Heart",
  placeholder = true,
  flags = { "key" },
  legendKey = { item = "lumen_heart", row = 0x7E80, quest = "i9k", keep = { "i9.lumen" } },
  scripts = {},
}
