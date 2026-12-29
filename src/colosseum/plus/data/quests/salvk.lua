-- COLOSSEUM+ CPLUS-SALVAGE-7 (cpsalv7): SKYFALL's key item - the AERIE PASS (+ row 0x7E84, plan 4.4: "the camp / ship pass"; the
-- mine took 0x7E80 and keeps 0x7E82 free). Not a tracked quest: it only carries the key (plus/legends/LegendKeys). Quest salv's
-- K5 sets its own flag `salv.rewarded`, listed in `keep`, so the pass is owned from that moment (a quest may only set its own flags).
return {
  kind = "quest",
  id = "salvk",
  title = "The Aerie Pass",
  placeholder = true,
  flags = { "key" },
  legendKey = { item = "aerie_pass", row = 0x7E84, quest = "salvk", keep = { "salv.rewarded" } },
  scripts = {},
}
