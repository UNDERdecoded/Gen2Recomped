-- COLOSSEUM+ LIGHT round 2: side quest SQ28 "Archive Gaps" (INV, chapter I4; COLOSSEUM_PLUS.md 4). ODA, SEFA's fellow
-- keeper of the archive (new character; the disc's old-man character row by reference), by the RELIC STONE: three pages of
-- the old LIGHT record were carried down into the Hollow when it was sealed and never came back up - one on the stair, one
-- among the roots, one in the ECHO HALL. Bring them -> the LIGHT LORE page (the journal's LIGHT tab keeps it) and Glow for
-- the party (a Light quest: LightField.award, 500).
return {
  kind = "quest",
  id = "sq28",
  title = "Archive Gaps",
  type = "side",
  chapter = "I4",
  offer = { flag = "i4.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_shrine_1F", x = -34, z = -22, label = "sq28.where" },
  giver = "oda",
  flags = { "asked", "page1", "page2", "page3", "done" },
  speakers = { oda = { name = "oda_name", npc = "sq28_oda" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M3_shrine_1F", x = -34, z = -22 } },
    { id = "page1", text = "step_page1", flag = "page1", where = { room = "plus:i4_stair", x = -90, z = 70 } },
    { id = "page2", text = "step_page2", flag = "page2", where = { room = "plus:i4_roots", x = 60, z = -190 } },
    { id = "page3", text = "step_page3", flag = "page3", where = { room = "plus:i4_echo", x = -110, z = -60 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M3_shrine_1F", x = -34, z = -22 } },
  },
  scripts = {
    talk_oda = function(p)
      p.speaker("oda")
      if p.flag("done") then p.say("oda_after"); return end
      if not p.flag("i4.asked") then p.say("oda_idle"); return end
      if not p.flag("asked") then p.say("oda_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not (p.flag("page1") and p.flag("page2") and p.flag("page3")) then p.say("oda_wait"); return end
      p.say("oda_thanks")
      p.say("lore")
      p.setFlag("done"); p.setQuest("done")
      local n = p.lightAward(500, "SQ28 Archive Gaps")
      if n and n > 0 then p.say("oda_glow") end
    end,
    page1 = function(p) if p.flag("asked") and not p.flag("page1") then p.setFlag("page1"); p.speaker(nil); p.say("got_page1") end end,
    page2 = function(p) if p.flag("asked") and not p.flag("page2") then p.setFlag("page2"); p.speaker(nil); p.say("got_page2") end end,
    page3 = function(p) if p.flag("asked") and not p.flag("page3") then p.setFlag("page3"); p.speaker(nil); p.say("got_page3") end end,
  },
}
