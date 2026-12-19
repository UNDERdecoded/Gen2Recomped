-- COLOSSEUM+ LIGHT round 2: side quest SQ24 "Elder's Tea" (DEL, chapter I4; COLOSSEUM_PLUS.md 4). ELDER MAUDE, one of
-- Agate's elders (new character; the disc's older-woman character row by reference) who keeps the RELIC STONE's sanctuary, brews the elders' tea only with water
-- from the spring under the Relic Stone - the ROOT GALLERY's clear pool, out of reach since the Hollow was sealed. Bring a
-- flask of it -> a SOOTHE BELL (section 4's reward; the LIGHT gate's friendship grows faster with it).
return {
  kind = "quest",
  id = "sq24",
  title = "Elder's Tea",
  type = "side",
  chapter = "I4",
  offer = { flag = "i4.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_shrine_1F", x = 16, z = 30, label = "sq24.where" },
  giver = "maude",
  flags = { "asked", "water", "done" },
  speakers = { maude = { name = "maude_name", npc = "sq24_maude" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M3_shrine_1F", x = 16, z = 30 } },
    { id = "water", text = "step_water", flag = "water", where = { room = "plus:i4_roots", x = 110, z = 40 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M3_shrine_1F", x = 16, z = 30 } },
  },
  scripts = {
    talk_maude = function(p)
      p.speaker("maude")
      if p.flag("done") then p.say("maude_after"); return end
      if not p.flag("i4.asked") then p.say("maude_idle"); return end
      if not p.flag("asked") then p.say("maude_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if not p.flag("water") then p.say("maude_wait"); return end
      p.say("maude_thanks")
      p.giveItem(184, 1) -- SOOTHE BELL (the disc's row)
      p.lightAward(300, "SQ24 Elder's Tea")
      p.setFlag("done"); p.setQuest("done")
    end,
    spring = function(p)
      p.speaker(nil)
      if p.flag("water") or not p.flag("asked") then p.say("spring_look"); return end
      p.setFlag("water"); p.say("got_water")
    end,
  },
}
