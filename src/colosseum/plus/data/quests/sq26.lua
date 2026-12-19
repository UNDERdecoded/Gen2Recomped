-- COLOSSEUM+ LIGHT round 2: side quest SQ26 "Healing Herbs" (COL, chapter I4; COLOSSEUM_PLUS.md 4). LIO, SEFA's young
-- apprentice (new character; the disc's boy character row by reference), keeps watch at the stone while she is below. The
-- old salve for SEFA's knees needs GLOWCAP, a moss that grows only where the Relic Stone's spring seeps through: three
-- patches in the ROOT GALLERY. Bring them -> herbs (section 4's reward: HEAL POWDER x3, REVIVAL HERB).
return {
  kind = "quest",
  id = "sq26",
  title = "Healing Herbs",
  type = "side",
  chapter = "I4",
  offer = { flag = "i4.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_shrine_1F", x = -36, z = 14, label = "sq26.where" },
  giver = "lio",
  flags = { "asked", "moss1", "moss2", "moss3", "done" },
  speakers = { lio = { name = "lio_name", npc = "sq26_lio" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M3_shrine_1F", x = -36, z = 14 } },
    { id = "moss1", text = "step_moss", flag = "moss1", where = { room = "plus:i4_roots", x = -130, z = 120 } },
    { id = "moss2", text = "step_moss", flag = "moss2", where = { room = "plus:i4_roots", x = 140, z = -60 } },
    { id = "moss3", text = "step_moss", flag = "moss3", where = { room = "plus:i4_roots", x = -120, z = -170 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M3_shrine_1F", x = -36, z = 14 } },
  },
  scripts = {
    talk_lio = function(p)
      p.speaker("lio")
      if p.flag("done") then p.say("lio_after"); return end
      if not p.flag("i4.asked") then p.say("lio_idle"); return end
      if not p.flag("asked") then p.say("lio_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not (p.flag("moss1") and p.flag("moss2") and p.flag("moss3")) then p.say("lio_wait"); return end
      p.say("lio_thanks")
      p.giveItem(32, 3) -- HEAL POWDER x3 (the disc's row)
      p.giveItem(33, 1) -- REVIVAL HERB (the disc's row)
      p.lightAward(300, "SQ26 Healing Herbs")
      p.setFlag("done"); p.setQuest("done")
    end,
    moss1 = function(p) if p.flag("asked") and not p.flag("moss1") then p.setFlag("moss1"); p.speaker(nil); p.say("got_moss") end end,
    moss2 = function(p) if p.flag("asked") and not p.flag("moss2") then p.setFlag("moss2"); p.speaker(nil); p.say("got_moss") end end,
    moss3 = function(p) if p.flag("asked") and not p.flag("moss3") then p.setFlag("moss3"); p.speaker(nil); p.say("got_moss") end end,
  },
}
