-- COLOSSEUM+ LIGHT round 3: side quest SQ29 "Night Glow" (COL, chapter I4; COLOSSEUM_PLUS.md 4 / 7.4). NOOR, Agate's old
-- lamplighter (new character; the disc's row by reference), remembers NIGHTBLOOMS - small flowers that open only after dark
-- where the old Light once ran, glowing gold. Find four of them AT NIGHT (two by the village road, one in
-- the ROOT GALLERY, one at the RELIC CIRCLE; plus/light/LightQuests' { night = true } condition) -> NOOR draws the LIGHT
-- TRAIL MAP (a key item, legends/LegendKeys' row pattern): where the wild Light POKeMON live (7.4).
return {
  kind = "quest",
  id = "sq29",
  title = "Night Glow",
  type = "side",
  chapter = "I4",
  offer = { flag = "light.unlocked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M3_out", x = -146, z = 110, label = "sq29.where" },
  giver = "noor",
  flags = { "asked", "bloom1", "bloom2", "bloom3", "bloom4", "key", "done" },
  speakers = { noor = { name = "noor_name", npc = "sq29_noor" } },
  legendKey = { item = "light_trail_map", row = 0x7E70, quest = "sq29", keep = {} },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M3_out", x = -146, z = 110 } },
    { id = "b1", text = "step_b1", flag = "bloom1", where = { room = "M3_out", x = -142, z = 160 } },
    { id = "b2", text = "step_b2", flag = "bloom2", where = { room = "M3_out", x = -114, z = 104 } },
    { id = "b3", text = "step_b3", flag = "bloom3", where = { room = "plus:i4_roots", x = 130, z = -14 } },
    { id = "b4", text = "step_b4", flag = "bloom4", where = { room = "plus:relic_circle", x = -146, z = 60 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "M3_out", x = -146, z = 110 } },
  },
  scripts = {
    talk_noor = function(p)
      p.speaker("noor")
      if p.flag("done") then p.say("noor_after"); return end
      if not p.flag("asked") then
        p.say("noor_ask"); p.setFlag("asked"); p.setQuest("active")
        if not p.lightNight() then p.say("noor_day") end
        return
      end
      local n = 0
      for i = 1, 4 do if p.flag("bloom" .. i) then n = n + 1 end end
      if n < 4 then p.say(p.lightNight() and "noor_wait_night" or "noor_wait_day", { n = tostring(4 - n) }); return end
      p.say("noor_map")
      p.setFlag("key")
      p.say("got_map")
      p.lightAward(500, "SQ29 Night Glow")
      p.setFlag("done"); p.setQuest("done")
    end,
    bloom1 = function(p) p.speaker(nil); if p.flag("bloom1") then return end; p.setFlag("bloom1"); p.say("bloom_got") end,
    bloom2 = function(p) p.speaker(nil); if p.flag("bloom2") then return end; p.setFlag("bloom2"); p.say("bloom_got") end,
    bloom3 = function(p) p.speaker(nil); if p.flag("bloom3") then return end; p.setFlag("bloom3"); p.say("bloom_got") end,
    bloom4 = function(p) p.speaker(nil); if p.flag("bloom4") then return end; p.setFlag("bloom4"); p.say("bloom_got") end,
  },
}
