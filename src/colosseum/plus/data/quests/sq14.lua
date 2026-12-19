-- COLOSSEUM+ LEGENDS round 6: side quest SQ14 "Fountain Coins" (COL, chapter I2; COLOSSEUM_PLUS.md 4). PIPPA (a Phenac
-- girl; a disc character row by reference) threw her four lucky coins into the south plaza's water channels, one for
-- each wish; with the pressure down the channels sank and the coins lie in the dry spots round the plaza. Wes finds the
-- four (walk-in finds on the plaza: overlays/M1_out_i2.lua) and brings them back: a LUCKY EGG (the EXP-boost item).
return {
  kind = "quest",
  id = "sq14",
  title = "Fountain Coins",
  type = "side",
  chapter = "I2",
  offer = { all = { { discFlag = 1015 }, { discFlag = 2468 }, { flag = "i2.asked" } } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_out", x = -46, z = 320, label = "sq14.where" },
  giver = "pippa",
  flags = { "asked", "got1", "got2", "got3", "got4", "coins", "done" },
  speakers = { pippa = { name = "pippa_name", npc = "sq14_pippa" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M1_out", x = -46, z = 320 } },
    { id = "coins", text = "step_coins", flag = "coins", where = { room = "M1_out", x = 0, z = 280 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M1_out", x = -46, z = 320 } },
  },
  scripts = {
    talk_pippa = function(p)
      p.speaker("pippa")
      if p.flag("done") then p.say("pippa_after"); return end
      if not p.flag("asked") then p.say("pippa_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      local n = 0
      for i = 1, 4 do if p.flag("got" .. i) then n = n + 1 end end
      if n < 4 then p.say("pippa_wait", { have = n }); return end
      p.say("pippa_thanks")
      p.giveItem(197, 1) -- LUCKY EGG (the disc's row)
      p.setFlag("done"); p.setQuest("done")
    end,
    -- one coin each (`got<n>`); the step "coins" holds once all four are found
    coin1 = function(p) if not p.flag("got1") then p.setFlag("got1"); p.speaker(nil); p.say("coin_found", { n = 1 }) end; if p.flag("got1") and p.flag("got2") and p.flag("got3") and p.flag("got4") then p.setFlag("coins") end end,
    coin2 = function(p) if not p.flag("got2") then p.setFlag("got2"); p.speaker(nil); p.say("coin_found", { n = 2 }) end; if p.flag("got1") and p.flag("got2") and p.flag("got3") and p.flag("got4") then p.setFlag("coins") end end,
    coin3 = function(p) if not p.flag("got3") then p.setFlag("got3"); p.speaker(nil); p.say("coin_found", { n = 3 }) end; if p.flag("got1") and p.flag("got2") and p.flag("got3") and p.flag("got4") then p.setFlag("coins") end end,
    coin4 = function(p) if not p.flag("got4") then p.setFlag("got4"); p.speaker(nil); p.say("coin_found", { n = 4 }) end; if p.flag("got1") and p.flag("got2") and p.flag("got3") and p.flag("got4") then p.setFlag("coins") end end,
  },
}
