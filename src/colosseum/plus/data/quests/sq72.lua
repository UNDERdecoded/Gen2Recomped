-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4, user 2026-12-26): side quest SQ72 "Assay Samples" (chapter I9, THE BRIGHTVEIN; plan 4.7).
-- It starts only when Wes talks to TOMAS DELL again after freeing him on the far gallery's bank (rooms/i9_gallery2.lua row
-- sq72_tomas; the user's rule: side quests open when you talk to the person who has them). An assayer's son, he wants proof for
-- the Pyrite council: an untouched LIGHT CRYSTAL sample from B2's sunshaft spire, a DROWNED-SEAM sample from B3's generator nook,
-- and a SHADOW CRYSTAL from beside B4's press (A at each spot once asked). Back to TOMAS (the far bank, or the claim yard once
-- the mine is shut) -> MOON STONE + SUN STONE.
return {
  kind = "quest",
  id = "sq72",
  title = "Assay Samples",
  type = "side",
  chapter = "I9",
  offer = { flag = "i9.tomas" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i9_gallery2", x = 36, z = -266, label = "sq72.where" },
  giver = "tomas",
  flags = { "asked", "s_b2", "s_b3", "s_b4", "done" },
  speakers = { tomas = { name = "tomas_name", npc = "sq72_tomas" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:i9_gallery2", x = 36, z = -266 } },
    { id = "b2", text = "step_b2", flag = "s_b2", where = { room = "plus:i9_galleries", x = -236, z = 170 } },
    { id = "b3", text = "step_b3", flag = "s_b3", where = { room = "plus:i9_seam", x = -254, z = -126 } },
    { id = "b4", text = "step_b4", flag = "s_b4", where = { room = "plus:i9_press", x = -104, z = 36 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:i9_gallery2", x = 36, z = -266 } },
  },
  scripts = {
    talk_tomas = function(p)
      p.speaker("tomas")
      if p.flag("done") then p.say("tomas_done"); return end
      if not p.flag("asked") then p.say("tomas_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      local n = (p.flag("s_b2") and 1 or 0) + (p.flag("s_b3") and 1 or 0) + (p.flag("s_b4") and 1 or 0)
      if n < 3 then p.say("tomas_wait", { have = n }); return end
      p.say("tomas_thanks")
      p.giveItem(94, 1) -- MOON STONE
      p.giveItem(93, 1) -- SUN STONE
      p.setFlag("done"); p.setQuest("done")
    end,
    b2 = function(p) if p.flag("asked") and not p.flag("s_b2") then p.setFlag("s_b2"); p.speaker(nil); p.say("got_b2") end end,
    b3 = function(p) if p.flag("asked") and not p.flag("s_b3") then p.setFlag("s_b3"); p.speaker(nil); p.say("got_b3") end end,
    b4 = function(p) if p.flag("asked") and not p.flag("s_b4") then p.setFlag("s_b4"); p.speaker(nil); p.say("got_b4") end end,
  },
}
