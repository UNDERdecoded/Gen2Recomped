-- COLOSSEUM+ CPLUS-CREDITS-1 (cpcred1): the second key item of THE AERIE WRECK - the PSI TRACE (+ row 0x7E7E; MEWTWO's recorded
-- mind-print from the wreck's core). Not a tracked quest: it only carries the key (plus/legends/LegendKeys sets / reads
-- `cpwreck2.key`; quests/cpwreck.lua's bulkhead script gives it once LQ17 is done). E14's pre-credits gate (quests/e14.lua).
return {
  kind = "quest",
  id = "cpwreck2",
  title = "The Psi Trace",
  placeholder = true,
  flags = { "key" },
  legendKey = { item = "psi_trace", row = 0x7E7E, quest = "cpwreck2", keep = { "e14.asked", "lq18.done" } },
  -- cpwreck2: the REACTOR CORE's recorder (rooms/aerie_core.lua) gives it - a quest may only set its own flags, so the
  -- hand-over lives here (cpcred1's bulkhead script set `cpwreck2.key` from quest cpwreck and failed in game); quest cpwreck
  -- closes itself right after through its own walk-in box at the recorder (cpwreck.trace_done)
  scripts = {
    take = function(p)
      p.speaker(nil)
      if p.flag("key") then p.say("cpwreck.recorder_empty"); return end
      if not p.flag("cpwreck.beat_sorrel") then p.say("cpwreck.sorrel_block"); return end
      p.setFlag("key")   -- THE PSI TRACE (E14's pre-credits gate)
      local shots = {
        { on = "cpw_core_rec", frame = "close", push = 0.5, say = "cpwreck.trace_read" },
        { on = "cpw_core_cradle", frame = "high", secs = 1.6, shake = 0.6, say = "cpwreck.got_trace" },
      }
      if p.scenePlay then p.scenePlay(nil, shots, { skip = false })
      else for _, s in ipairs(shots) do p.say(s.say) end end
      if p.sound then pcall(p.sound, 0x3CA) end
    end,
  },
}
