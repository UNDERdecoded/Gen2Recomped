-- COLOSSEUM+ LEGENDS round 7: side quest SQ19 "Ore Samples" (COL, chapter I3; COLOSSEUM_PLUS.md 4). ASSAYER DELL (new
-- character; a disc character row by reference) at the RUSTGATE MINE HEAD wants three samples from the old seams before
-- anyone decides the mine is worth reopening: one in the ADIT's west face, one on the HAULAGE SHAFT's floor, one at the
-- ORE GALLERY's head. Three samples -> a MOON STONE and a THUNDERSTONE (the section's "evolution stones").
return {
  kind = "quest",
  id = "sq19",
  title = "Ore Samples",
  type = "side",
  chapter = "I3",
  offer = { flag = "i3.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = 80, z = 178, label = "sq19.where" }, -- cprail1: DELL's own spot, here and in the steps (was -96,150: no ground there)
  giver = "dell",
  flags = { "asked", "s1", "s2", "s3", "samples", "done" },
  speakers = { dell = { name = "dell_name", npc = "sq19_dell" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M2_out", x = 80, z = 178 } },
    { id = "s1", text = "step_s1", flag = "s1", where = { room = "plus:i3_adit", x = -86, z = -70 } },
    { id = "s2", text = "step_s2", flag = "s2", where = { room = "plus:i3_haulage", x = 140, z = 20 } },
    { id = "s3", text = "step_s3", flag = "s3", where = { room = "plus:i3_gallery", x = -126, z = -190 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M2_out", x = 80, z = 178 } },
  },
  scripts = {
    talk_dell = function(p)
      p.speaker("dell")
      if p.flag("done") then p.say("dell_after"); return end
      if not p.flag("asked") then p.say("dell_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      local n = (p.flag("s1") and 1 or 0) + (p.flag("s2") and 1 or 0) + (p.flag("s3") and 1 or 0)
      if n < 3 then p.say("dell_wait", { have = n }); return end
      p.setFlag("samples")
      p.say("dell_thanks")
      p.giveItem(94, 1) -- MOON STONE
      p.giveItem(96, 1) -- THUNDERSTONE
      p.setFlag("done"); p.setQuest("done")
    end,
    s1 = function(p) if p.flag("asked") and not p.flag("s1") then p.setFlag("s1"); p.speaker(nil); p.say("got_s1") end end,
    s2 = function(p) if p.flag("asked") and not p.flag("s2") then p.setFlag("s2"); p.speaker(nil); p.say("got_s2") end end,
    s3 = function(p) if p.flag("asked") and not p.flag("s3") then p.setFlag("s3"); p.speaker(nil); p.say("got_s3") end end,
  },
}
