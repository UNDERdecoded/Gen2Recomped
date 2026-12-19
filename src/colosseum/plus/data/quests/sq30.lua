-- COLOSSEUM+ LEGENDS round 9: side quest SQ30 "Tobin's Trails" (INV, chapter I5; COLOSSEUM_PLUS.md 4). OLD TOBIN's trail
-- LOGBOOK came apart in a gale years ago; three of its pages still lie along the old valley trail (Echo Ridge's west
-- knoll, the climber's shelf behind the gully - SQ32's rope - and the overlook's west pines). The first page found starts
-- the quest; all three back to Tobin (a trigger round him: his talk is the chapter's) -> his notes on where the trail's
-- POKeMON feed and drink, and a RARE CANDY he "kept for a trail that deserved it".
local GATE = { flag = "i5.asked" }
return {
  kind = "quest",
  id = "sq30",
  title = "Tobin's Trails",
  type = "side",
  chapter = "I5",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i5_ridge", x = -150, z = 60, label = "sq30.where" },
  giver = "tobin",
  flags = { "asked", "p1", "p2", "p3", "done" },
  speakers = { tobin = { name = "tobin_name", npc = "i5_tobin" } },
  steps = {
    { id = "p1", text = "step_p1", flag = "p1", where = { room = "plus:i5_ridge", x = -150, z = 60 } },
    { id = "p2", text = "step_p2", flag = "p2", where = { room = "plus:i5_ridge", x = 170, z = 60 } },
    { id = "p3", text = "step_p3", flag = "p3", where = { room = "plus:i5_vista", x = -170, z = -180 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "D2_out", x = 60, z = -116 } },
  },
  scripts = {
    -- a page underfoot (the rooms' triggers; the first one starts the quest)
    p1 = function(p) if not p.flag("p1") then if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end; p.setFlag("p1"); p.speaker(nil); p.say("got_p1") end end,
    p2 = function(p) if not p.flag("p2") then if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end; p.setFlag("p2"); p.speaker(nil); p.say("got_p2") end end,
    p3 = function(p) if not p.flag("p3") then if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end; p.setFlag("p3"); p.speaker(nil); p.say("got_p3") end end,
    -- at TOBIN with all three (overlays/D2_out_i5.lua's trigger round him)
    hand_in = function(p)
      if p.flag("done") or not (p.flag("p1") and p.flag("p2") and p.flag("p3")) then return end
      p.speaker("tobin")
      p.say("tobin_pages")
      p.giveItem(68, 1) -- RARE CANDY (the disc's row)
      p.say("tobin_pages2")
      p.setFlag("done"); p.setQuest("done")
    end,
  },
}
