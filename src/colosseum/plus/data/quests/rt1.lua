-- COLOSSEUM+ RT1 (2026-12-30): side quest "Dead Air" - ORRE RADIO, the tower on R8 THE TOWER ROAD. Cipher holds the control deck and
-- plays a hum over the air that makes Shadow POKeMON answer; the clerk in the lobby asks for help, MAJOR STATIC on the fourth
-- floor keeps the switch (Shadow EXPLOUD), DJ WAVE pays with a disc of the station's (HYPER VOICE has no TM: a SOUNDPROOF gift - the SOOTHE
-- BELL's row is taken; PP MAX) once the air is clean.
return {
  kind = "quest",
  id = "rt1",
  title = "Dead Air",
  type = "side",
  chapter = "I8",
  offer = { flag = "rt1.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:rt_f1", x = 0, z = -84, label = "rt1.where" },
  giver = "clerk",
  flags = { "asked", "freed", "done" },
  speakers = { clerk = { name = "clerk_name", npc = "rt_clerk" }, dj = { name = "dj_name", npc = "rt_dj" }, eng = { name = "eng_name", npc = "rt_eng" }, static = { name = "static_name", npc = "rt_static" } },
  steps = {
    { id = "climb", text = "step_climb", flag = "freed", where = { room = "plus:rt_f4", x = 30, z = -66 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:rt_f2", x = 0, z = -96 } },
  },
  scripts = {
    talk_clerk = function(p)
      p.speaker("clerk")
      if p.flag("done") then p.say("clerk_after"); return end
      if p.flag("freed") then p.say("clerk_freed"); return end
      if not p.flag("asked") then p.say("clerk_ask"); p.setFlag("asked"); p.setQuest("active") end
      p.say("clerk_go")
    end,
    talk_dj = function(p)
      p.speaker("dj")
      if p.flag("done") then p.say("dj_after"); return end
      if not p.flag("freed") then p.say("dj_wait"); return end
      p.say("dj_thanks")
      p.giveItem(71, 1)  -- PP MAX
      p.giveItem(110, 2) -- NUGGET x2
      p.say("dj_air")
      p.setFlag("done"); p.setQuest("done")
    end,
    talk_eng = function(p)
      p.speaker("eng")
      p.say(p.flag("freed") and "eng_after" or "eng_line")
    end,
    talk_static = function(p)
      if p.flag("freed") then return end
      p.speaker("static")
      p.say("static_intro")
      if p.trainer("static") ~= "won" then return end
      p.speaker("static")
      p.say("static_off")
      p.setFlag("freed"); if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
      p.speaker(nil)
      p.say("switch_off")
    end,
    line_fan = function(p) p.speaker(nil); p.say(p.flag("done") and "fan_after" or "fan_line") end,
  },
}
