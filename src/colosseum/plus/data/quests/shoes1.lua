-- HEART OF ORRE: the RUNNING SHOES (plus/shoes/RunShoes). Not a tracked quest: it carries the two ways Wes gets them -
-- TESS at the Outskirt Stand after the first battle there, or a pair left in his pack on a save already past it.
return {
  kind = "quest",
  id = "shoes1",
  title = "Running Shoes",
  type = "side",
  placeholder = true,
  flags = { "got" },
  speakers = { tess = { name = "tess_name", npc = "p2_tess" } },
  scripts = {
    give = function(p, at)
      if p.flag("got") then return end
      p.lock()
      p.speaker("tess")
      p.say("tess_call")
      at = at or {}
      if at.turn then for i = 1, 14 do at.turn(i / 14); p.wait(1 / 60) end end
      if at.cam and p.proCam then p.proCam(at.cam) end
      for _, w in ipairs(at.way or {}) do p.walk("p2_tess", w[1], w[2]) end
      p.face("p2_tess", "player")
      p.say("tess_give")
      if at.got then at.got() else p.setFlag("got") end -- (p.setFlag places the room's people anew: TESS would jump to her desk)
      p.speaker(nil); p.say("got_shoes"); p.say("how_to")
      p.speaker("tess"); p.say("tess_end")
      if at.cam and p.proCamEnd then p.proCamEnd(0.8) end
      p.unlock()
      if at.goBack then at.goBack() end
    end,
    -- TESS walks back to her desk while Wes is free again
    go_back = function(p, at)
      for _, w in ipairs(at.back) do p.walk("p2_tess", w[1], w[2]) end
      if at.hf then p.face("p2_tess", at.hf) end
    end,
    give_late = function(p)
      if p.flag("got") then return end
      p.speaker(nil)
      p.say("late_find")
      p.setFlag("got")
      p.say("got_shoes"); p.say("how_to")
    end,
  },
}
