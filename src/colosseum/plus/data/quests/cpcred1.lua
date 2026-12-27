-- COLOSSEUM+ CREDITS round 1 (cpcred1; user 2026-12-26: "we should also make it so mew and mewtwo are the first ones you
-- rescue pre credits adjust the story and quest order to ensure they do the quest before the end of the credits").
-- Not a tracked quest (no offer): the scripts of the new story order's one hard gate - REALGAM TOWER waits for MEWTWO.
-- The order (COLOSSEUM_PLUS.md 8, "cpcred1"): Mt. Battle's story (1071) + HM02 + the RIVET BADGE open E13 THE COLLECTOR
-- (Shadow MEW, LQ17) -> E14 THE GLASS LABYRINTH (Shadow MEWTWO, LQ18) -> only then the other legendaries (LQ01-LQ03 need
-- `lq18.done`) and the tower's final battle: with Realgam open (disc flag 1117) and LQ18 not done, RUI turns Wes back at the
-- tower's plaza (overlays/D4_out_cpcred1.lua) - a save already in the tower's rounds (1135..1140 / 2497) or past the
-- credits is never stopped. Original writing. -- cpcred1
local function stopLines(p)
  if p.flag("lq18.done") and not p.flag("i9.done") then return "gate_mine" end -- cpmine4: THE BRIGHTVEIN still open (the Realgam crates)
  if not p.flag("e13.asked") then return "gate_far" end -- the crawler not found yet (HM02 / the RIVET BADGE first)
  if not p.flag("e13.done") then return "gate_mew" end
  return "gate_mewtwo"
end
return {
  kind = "quest",
  id = "cpcred1",
  title = "Before the Tower",
  placeholder = true,
  flags = { "stopped" },
  speakers = { rui = { name = "rui_name" } },
  scripts = {
    -- REALGAM's plaza while MEWTWO is still out there: RUI's call, then back down the Tower Road (R8's tower end)
    realgam_gate = function(p)
      if p.flag("lq18.done") and p.flag("i9.done") then return end -- cpmine4: + i9.done
      if p.lock then p.lock() end
      if p.sound then pcall(p.sound, 0x44) end
      p.speaker("rui")
      p.say(p.flag("stopped") and "gate_again" or "gate_first")
      p.say(stopLines(p))
      p.speaker(nil)
      p.say("gate_turn")
      p.setFlag("stopped")
      if p.unlock then p.unlock() end
      p.warp("plus:road_r8", 2)
    end,
  },
}
