-- COLOSSEUM+ LEGENDS round 10: side quest SQ36 "Sable's Bargain" (NPC, chapter I6; COLOSSEUM_PLUS.md 4). Beaten on the
-- roof and left behind when Wes pulled the transmitter's crystal, the signals officer SABLE waits by the service road on
-- R3: Cipher will not take him back. His SIGNAL LOG sits in the cable vault's locker (found on the way down, or fetched
-- after he asks) - before Cipher's cleaners burn it; brought to him, he talks. The log back to him -> his INTEL: where the WEATHER UNIT keeps ZAPDOS (the mast on the
-- mesa: LQ02), who signs out the mast key (lq02k's TEO), and a NUGGET "from the last of my pay".
return {
  kind = "quest",
  id = "sq36",
  title = "Sable's Bargain",
  type = "side",
  chapter = "I6",
  offer = { flag = "i6.cut" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r3", x = 262, z = 11090, label = "sq36.where" },
  giver = "sable",
  flags = { "asked", "log", "done" },
  speakers = { sable = { name = "sable_name", npc = "i6_sable_road" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "plus:road_r3", x = 262, z = 11090 } },
    { id = "log", text = "step_log", flag = "log", where = { room = "plus:i6_vault", x = -110, z = 60 } },
    { id = "back", text = "step_back", flag = "done", where = { room = "plus:road_r3", x = 262, z = 11090 } },
  },
  scripts = {
    talk_sable = function(p)
      p.speaker("sable")
      if p.flag("done") then p.say("sable_after"); return end
      if p.flag("log") then
        p.say("sable_intel")
        p.giveItem(110, 1) -- NUGGET (the disc's row)
        p.say("sable_intel2")
        p.setFlag("done"); p.setQuest("done")
        return
      end
      if not p.flag("asked") then
        p.say("sable_ask")
        if not p.yesno("sable_will") then p.say("sable_later"); return end
        p.setFlag("asked"); p.setQuest("active")
        p.say("sable_go")
        return
      end
      p.say("sable_wait")
    end,
    -- the vault's locker (the room's trigger)
    locker = function(p)
      p.speaker(nil)
      if p.flag("log") then p.say("locker_empty"); return end
      -- (found before SABLE asked - on the way down from the roof: the log is his bargaining chip either way)
      if not p.flag("asked") then p.setFlag("asked"); p.setQuest("active") end
      p.setFlag("log"); p.say("got_log")
    end,
  },
}
