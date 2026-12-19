-- COLOSSEUM+ LEGENDS round 7: side quest SQ23 "Quill's Lamp" (NPC, chapter I3; COLOSSEUM_PLUS.md 4). MARA QUILL (the
-- retired miner; gym 1's lobby has her too - the same disc character row) stands at the RUSTGATE MINE HEAD, the mine she
-- worked for forty years. Her old carbide LAMP still hangs on its hook at the bottom of the HAULAGE SHAFT, where she left
-- it the day they closed the mine. Bring it up -> the GEODUDE that kept her company in the drifts (section 4's reward).
return {
  kind = "quest",
  id = "sq23",
  title = "Quill's Lamp",
  type = "side",
  chapter = "I3",
  offer = { flag = "i3.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = -70, z = 140, label = "sq23.where" },
  giver = "mara",
  flags = { "asked", "lamp", "geodude", "done" },
  speakers = { mara = { name = "mara_name", npc = "sq23_mara" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M2_out", x = -70, z = 140 } },
    { id = "lamp", text = "step_lamp", flag = "lamp", where = { room = "plus:i3_haulage", x = -60, z = 90 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M2_out", x = -70, z = 140 } },
  },
  scripts = {
    talk_mara = function(p)
      p.speaker("mara")
      if p.flag("done") then p.say("mara_after"); return end
      if not p.flag("asked") then p.say("mara_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not p.flag("lamp") then p.say("mara_wait"); return end
      p.say("mara_thanks")
      local got = p.givePokemon(74, 26) -- GEODUDE (the disc's species row); six along: the PC
      if got then
        p.setFlag("geodude")
        p.say(got == "pc" and "geodude_pc" or "geodude_joined")
        p.setFlag("done"); p.setQuest("done")
      else
        p.say("geodude_full")
      end
    end,
    lamp = function(p)
      if p.flag("lamp") or not p.flag("asked") then return end
      p.setFlag("lamp")
      p.speaker(nil); p.say("got_lamp")
    end,
  },
}
