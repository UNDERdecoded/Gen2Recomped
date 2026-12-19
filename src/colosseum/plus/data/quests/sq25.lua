-- COLOSSEUM+ LIGHT round 3: side quest SQ25 "Fence for the Yard" (COL, chapter I4; COLOSSEUM_PLUS.md 4 / 6). BRAM, Agate's
-- carpenter (new character; the disc's hiker row by reference), was asked by ORWIN to fence the Day-Care's SECOND PEN,
-- but the village's timber went to the shrine's scaffolds. Three SOUND PLANKS lie on the way down to the Relic Circle
-- (the village road, the HOLLOW STAIR's landing, the ROOT GALLERY's fallen log). Bring them -> the second pen is fenced
-- EARLY (plus/light/LightQuests: before this, the Day-Care takes one POKeMON until chapter I5 is done or the credits).
local OFFER = { flag = "i4.asked" }
return {
  kind = "quest",
  id = "sq25",
  title = "Fence for the Yard",
  type = "side",
  chapter = "I4",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_out", x = -110, z = 150, label = "sq25.where" },
  giver = "bram",
  flags = { "asked", "plank1", "plank2", "plank3", "done" },
  speakers = { bram = { name = "bram_name", npc = "sq25_bram" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M3_out", x = -110, z = 150 } },
    { id = "p1", text = "step_p1", flag = "plank1", where = { room = "M3_out", x = -122, z = 118 } },
    { id = "p2", text = "step_p2", flag = "plank2", where = { room = "plus:i4_stair", x = 70, z = 170 } },
    { id = "p3", text = "step_p3", flag = "plank3", where = { room = "plus:i4_roots", x = -106, z = 70 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M3_out", x = -110, z = 150 } },
  },
  scripts = {
    talk_bram = function(p)
      p.speaker("bram")
      if p.flag("done") then p.say("bram_after"); return end
      if not p.flag("asked") then p.say("bram_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      local n = (p.flag("plank1") and 1 or 0) + (p.flag("plank2") and 1 or 0) + (p.flag("plank3") and 1 or 0)
      if n < 3 then p.say("bram_wait", { n = tostring(3 - n) }); return end
      p.say("bram_build")
      p.fade("out", 0.6); p.wait(0.4); p.fade("in", 0.6)
      p.say("bram_done")
      p.lightAward(400, "SQ25 Fence for the Yard")
      p.setFlag("done"); p.setQuest("done")
    end,
    -- the three planks (walked onto; once each)
    plank1 = function(p) p.speaker(nil); if not p.flag("asked") then p.say("plank_look"); return end; if p.flag("plank1") then return end; p.setFlag("plank1"); p.say("plank_got_1") end,
    plank2 = function(p) p.speaker(nil); if not p.flag("asked") then p.say("plank_look"); return end; if p.flag("plank2") then return end; p.setFlag("plank2"); p.say("plank_got_2") end,
    plank3 = function(p) p.speaker(nil); if not p.flag("asked") then p.say("plank_look"); return end; if p.flag("plank3") then return end; p.setFlag("plank3"); p.say("plank_got_3") end,
  },
}
