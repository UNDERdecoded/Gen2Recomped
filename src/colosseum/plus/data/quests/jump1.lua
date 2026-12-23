-- COLOSSEUM+ JUMP round 1 (COLOSSEUM_PLUS.md 46): side quest JUMP1 "Pillar Running" - the TRAIL BOOTS. RIDGE RUNNER KESTA trains
-- on the RUNNER'S PILLARS beside R1 THE LONG ROAD (plus/jump/JumpSites places her, the pillars and her cache): she hands WES her
-- spare TRAIL BOOTS (the flag jump1.boots: WES can JUMP - plus/jump/WesJump; KEY ITEMS row 0x7EC1) and dares him up the
-- pillars to her stash on the LOOKOUT; back down, she teaches the runners' move (TM40 AERIAL ACE). Original lines
-- (text/en/jump1.lua). The quest's journal spot follows KESTA's real place on the road (JumpSites.apply).
return {
  kind = "quest",
  id = "jump1",
  title = "Pillar Running",
  type = "side",
  chapter = "I1",
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:road_r1", x = 120, z = 7660, label = "jump1.where_pillars" },
  giver = "kesta",
  flags = { "boots", "done" },
  speakers = { kesta = { name = "kesta_name", npc = "j1_kesta" } },
  steps = {
    { id = "boots", text = "step_boots", flag = "boots", where = { room = "plus:road_r1", x = 120, z = 7660 } },
    { id = "lookout", text = "step_lookout", flag = "done", where = { room = "plus:road_r1", x = 120, z = 7660 } },
  },
  scripts = {
    talk_kesta = function(p)
      p.speaker("kesta")
      if not p.flag("boots") then
        p.say("kesta_1"); p.say("kesta_2")
        p.setFlag("boots")
        p.setQuest("active")
        p.speaker(nil); p.say("kesta_got")
        p.speaker("kesta"); p.say("kesta_3"); p.say("kesta_4")
        return
      end
      if not p.flag("done") then
        if p.flag("roads2._find_j1_r1_cache") then
          p.say("kesta_done")
          if p.giveItem(328, 1) then p.setFlag("done"); p.setQuest("done") end -- TM40 AERIAL ACE
          p.speaker("kesta"); p.say("kesta_after")
        else p.say("kesta_wait") end
        return
      end
      p.say("kesta_idle")
    end,
  },
}
