-- COLOSSEUM+ CPLUS-MINE-4 (cpmine4, user 2026-12-26): side quest SQ73 "Lamp Oil" (chapter I9, THE BRIGHTVEIN; plan 4.7). It starts
-- only when Wes talks to MINER BETTE again after freeing her in B2's sunshaft chamber (rooms/i9_galleries.lua row sq73_bette):
-- her old brass lamp - her father's - is dry, and the only oil down here is in the Cipher generator's fuel drums in B3 (A at the
-- drums once asked). Back to BETTE -> a SOOTHE BELL.
return {
  kind = "quest",
  id = "sq73",
  title = "Lamp Oil",
  type = "side",
  chapter = "I9",
  offer = { flag = "i9.bette" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i9_galleries", x = -166, z = 172, label = "sq73.where" },
  giver = "bette",
  flags = { "asked", "oil", "done" },
  speakers = { bette = { name = "bette_name", npc = "sq73_bette" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:i9_galleries", x = -166, z = 172 } },
    { id = "oil", text = "step_oil", flag = "oil", where = { room = "plus:i9_seam", x = -214, z = -126 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:i9_galleries", x = -166, z = 172 } },
  },
  scripts = {
    talk_bette = function(p)
      p.speaker("bette")
      if p.flag("done") then p.say("bette_done"); return end
      if not p.flag("asked") then p.say("bette_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not p.flag("oil") then p.say("bette_wait"); return end
      p.say("bette_thanks")
      if p.giveItem(184, 1) then p.setFlag("done"); p.setQuest("done") else p.say("bag_full") end -- SOOTHE BELL
    end,
    oil = function(p)
      p.speaker(nil)
      if not p.flag("asked") or p.flag("oil") then p.say("drums_look"); return end
      p.setFlag("oil"); p.say("got_oil")
    end,
  },
}
