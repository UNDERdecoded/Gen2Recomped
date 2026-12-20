-- COLOSSEUM+ KYOGRE round 3: the TIDE SHRINE's people and pieces (ns "mere_shrine"; plus:mere_shrine). KEEPER ODALIA (the
-- founders' story; once LQ05 is done, the hint that opens "The Drowned Choir": the singing behind the north falls), NOVICE
-- PIM (the archive), the TIDE GLASS (the mere's tide now - the same clock as the TIDE BELL's), the OFFERING BASIN (a rest).
return {
  kind = "quest",
  id = "mere_shrine",
  title = "The Tide Shrine",
  placeholder = true,
  flags = { "met_odalia", "heard_falls" },
  speakers = { odalia = { name = "odalia_name", npc = "shrine_odalia" }, pim = { name = "pim_name", npc = "shrine_pim" } },
  scripts = {
    talk_odalia = function(p)
      p.speaker("odalia")
      if not p.flag("met_odalia") then p.say("odalia_intro"); p.setFlag("met_odalia") end
      if p.flag("lq05.done") then
        if not p.flag("heard_falls") then p.say("odalia_falls"); p.setFlag("heard_falls") else p.say("odalia_falls_again") end
      elseif p.flag("lq05k.rung") then p.say("odalia_bell_rung")
      else p.say("odalia_bell") end
    end,
    talk_pim = function(p)
      p.speaker("pim")
      p.say(p.flag("lq05.done") and "pim_after" or "pim_before")
    end,
    tide_glass = function(p)
      p.speaker(nil)
      local ph = p.oceanTide and p.oceanTide() or "low"
      p.say("glass_look")
      p.say("glass_" .. tostring(ph))
    end,
    basin = function(p)
      p.speaker(nil)
      if p.yesno("basin_ask") then p.heal(); p.say("basin_done") end
    end,
  },
}
