-- COLOSSEUM+ LEGENDS round 6: side quest SQ12 "Pump Codes" (INV, chapter I2; COLOSSEUM_PLUS.md 4). OLD MOSS, the
-- Waterworks' night keeper (new character; a disc character row by reference), wrote the VALVE CLOSET's code on three
-- brass plates years ago and hung them where the crews would see them - and has forgotten where. Wes reads the three
-- plates (the intake's machine housing, the tunnels' east bore, the cistern's west gantry), punches the code into the
-- closet's lock in the tunnels' north wall: inside, the Waterworks' old master key - MOSS lets Wes keep it (the PUMP
-- KEY, a key item: + row 0x7E61 through plus/legends/LegendKeys' key-item pattern, as the ANNEX DISK) - and a PP UP.
-- The PUMP KEY is the hook for E10's SQ59 "Pump Signature" (the founding-era pump).
return {
  kind = "quest",
  id = "sq12",
  title = "Pump Codes",
  type = "side",
  chapter = "I2",
  offer = { flag = "i2.asked" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:i2_intake", x = -112, z = 96, label = "sq12.where" },
  giver = "moss",
  flags = { "asked", "code1", "code2", "code3", "open", "key", "done" },
  speakers = { moss = { name = "moss_name", npc = "sq12_moss" } },
  legendKey = { item = "pump_key", row = 0x7E61, quest = "sq12", keep = {} },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:i2_intake", x = -112, z = 96 } },
    { id = "code1", text = "step_code1", flag = "code1", where = { room = "plus:i2_intake", x = 124, z = -60 } },
    { id = "code2", text = "step_code2", flag = "code2", where = { room = "plus:i2_tunnels", x = 140, z = 120 } },
    { id = "code3", text = "step_code3", flag = "code3", where = { room = "plus:i2_cistern", x = -130, z = 80 } },
    { id = "open", text = "step_open", flag = "open", where = { room = "plus:i2_tunnels", x = -40, z = -184 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:i2_intake", x = -112, z = 96 } },
  },
  scripts = {
    talk_moss = function(p)
      p.speaker("moss")
      if p.flag("done") then p.say("moss_after"); return end
      if not p.flag("asked") then p.say("moss_ask"); p.setFlag("asked"); p.setQuest("active"); return end
      if p.flag("key") then
        p.say("moss_keep")
        p.setFlag("done"); p.setQuest("done")
        return
      end
      p.say("moss_wait")
    end,
    plate1 = function(p) if not p.flag("code1") then p.setFlag("code1"); p.speaker(nil); p.say("plate1") end end,
    plate2 = function(p) if not p.flag("code2") then p.setFlag("code2"); p.speaker(nil); p.say("plate2") end end,
    plate3 = function(p) if not p.flag("code3") then p.setFlag("code3"); p.speaker(nil); p.say("plate3") end end,
    keypad = function(p)
      if p.flag("open") then return end
      p.speaker(nil)
      p.say("keypad_look")
      local n = (p.flag("code1") and 1 or 0) + (p.flag("code2") and 1 or 0) + (p.flag("code3") and 1 or 0)
      if n < 3 then p.say("keypad_missing", { have = n }); return end
      p.say("keypad_enter")
      p.setFlag("open")
    end,
    closet = function(p)
      if p.flag("key") then return end
      p.speaker(nil)
      p.say("closet_in")
      p.setFlag("key")
      p.say("got_key")
      p.giveItem(69, 1) -- PP UP (the disc's row)
    end,
  },
}
