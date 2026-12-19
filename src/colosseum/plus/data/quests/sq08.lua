-- COLOSSEUM+ LEGENDS round 8: side quest SQ08 "The Busker's Tune" (NPC, chapter I1; COLOSSEUM_PLUS.md 4). FENWICK, a
-- busker by Phenac's south plaza (new character; a disc character row by reference), lost three pages of the tune he is
-- writing for the city when the wind took them out of the gate. One lies at the outskirts trail's foot, one on the north
-- flats beyond the ridge, one in the BRAMBLE POCKET (behind the FIRE type puzzle). The tune finished -> a TM.
return {
  kind = "quest",
  id = "sq08",
  title = "The Busker's Tune",
  type = "side",
  chapter = "I1",
  offer = { discFlag = 992 },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M1_out", x = 146, z = 236, label = "sq08.where" },
  giver = "fenwick",
  flags = { "asked", "p1", "p2", "p3", "done" },
  speakers = { fenwick = { name = "fenwick_name", npc = "sq08_fenwick" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M1_out", x = 146, z = 236 } },
    { id = "p1", text = "step_p1", flag = "p1", where = { room = "plus:i1_trail", x = -120, z = 120 } },
    { id = "p2", text = "step_p2", flag = "p2", where = { room = "plus:i1_trail", x = 60, z = -120 } },
    { id = "p3", text = "step_p3", flag = "p3", where = { room = "plus:i1_trail", x = 180, z = 50 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M1_out", x = 146, z = 236 } },
  },
  scripts = {
    talk_fenwick = function(p)
      p.speaker("fenwick")
      if p.flag("done") then p.say("fenwick_after"); return end
      if not p.flag("asked") then p.say("fenwick_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      local n = (p.flag("p1") and 1 or 0) + (p.flag("p2") and 1 or 0) + (p.flag("p3") and 1 or 0)
      if n < 3 then p.say("fenwick_wait", { have = n }); return end
      p.say("fenwick_plays")
      p.giveItem(298, 1) -- TM10 HIDDEN POWER (the disc's row)
      p.say("fenwick_thanks")
      p.setFlag("done"); p.setQuest("done")
    end,
    p1 = function(p) if p.flag("asked") and not p.flag("p1") then p.setFlag("p1"); p.speaker(nil); p.say("got_p1") end end,
    p2 = function(p) if p.flag("asked") and not p.flag("p2") then p.setFlag("p2"); p.speaker(nil); p.say("got_p2") end end,
    p3 = function(p) if p.flag("asked") and not p.flag("p3") then p.setFlag("p3"); p.speaker(nil); p.say("got_p3") end end,
  },
}
