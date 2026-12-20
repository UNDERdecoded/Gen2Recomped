-- COLOSSEUM+ REGISTEEL round 1: the KEY QUEST of LQ12 "The Deep Lab" - "The Winding Key" -> the WINDING KEY (key item,
-- + row 0x7E3C = 0x7E30 + 12, plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys, 28).
-- Opens at LQ12's gate (E7 in the plan: E3 done + STRENGTH + FLASH). E3 is not built yet (POSTGAME r2's chapter): the gate
-- reads the credits + E2 done (disc flag 1144 and + flag e2.done, read only) + 3 badges (STRENGTH's and FLASH's) - E3 can
-- join the gate when it ships. Giver: INSPECTOR ODELL (new; Pyrite's mine inspector) at the OLD SHAFT's headframe by the
-- RUSTGATE mine head (overlays/M2_out_lq12 - the shaft BRASK rode up out of the mine in I3).
-- Steps: ODELL -> the WINDING HOUSE's dead winch (TYPE PUZZLE `generator`: an ELECTRIC-type POKeMON starts it; the ORRE
-- RANGERS' loan when nobody can - no soft-lock) -> WINCHMAN DRAY comes up with the cage (a battle; + Shadow GRAVELER) ->
-- he hands over the WINDING KEY at the cage -> DONE. The cage lift (door lq12_cage) then goes down to the DEEP LAB's
-- upper floor; LQ12 starts there.
-- MIGRATION (LegendKeys): a save already below (any of LQ12's keep flags) has the key without this quest.
local GATE = { all = { { credits = true }, { flag = "e2.done" }, { badges = 3 } } }
local KEPT = { all = { { flag = "lq12.asked", is = false }, { flag = "lq12.done", is = false } } }
return {
  kind = "quest",
  id = "lq12k",
  title = "The Winding Key",
  type = "main",
  chapter = "E7",
  legendKeyOf = "lq12",
  offer = { all = { GATE, KEPT } },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "M2_out", x = 40, z = 276, label = "lq12k.where" },
  giver = "odell",
  flags = { "asked", "powered", "key", "told", "migrated" },
  speakers = { odell = { name = "odell_name", npc = "lq12_odell" }, dray = { name = "dray_name", npc = "lq12_dray" } },
  steps = {
    { id = "ask", text = "step_ask", flag = "asked", where = { room = "M2_out", x = 40, z = 276 } },
    { id = "power", text = "step_power", flag = "powered", where = { room = "M2_out", x = 68, z = 222 } },
    { id = "dray", text = "step_dray", flag = "beat_dray", where = { room = "M2_out", x = 68, z = 246 } },
    { id = "key", text = "step_key", flag = "key", where = { room = "M2_out", x = 62, z = 264 } },
  },
  typePuzzles = {
    { id = "winch", wired = true, obstacle = "lq12_winch", type = "ELECTRIC", room = "M2_out", at = "the old shaft's winding house",
      what = "an ELECTRIC-type POKeMON starts the winding house's dead winch motor", alt = "no ELECTRIC type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
  },
  scripts = {
    talk_odell = function(p)
      p.speaker("odell")
      if not p.flag("asked") then
        p.say("odell_intro")
        p.setFlag("asked")
        p.setQuest("active")
        return
      end
      if p.flag("key") then
        if not p.flag("told") then p.say("odell_key"); p.say("odell_down"); p.setFlag("told") else p.say("odell_wait") end
        return
      end
      if not p.flag("powered") then p.say("odell_power"); return end
      p.say("odell_dray")
    end,
    -- the cage's gate (until the key): shut / locked / the key handed over (a short scene: the camera dips to the cage)
    cage = function(p)
      p.speaker(nil)
      if not p.flag("asked") then p.say("cage_shut"); return end
      if not p.flag("beat_dray") then p.say("cage_locked"); return end
      p.lock()
      p.speaker("dray")
      p.say("dray_key")
      p.setFlag("key")
      p.speaker(nil)
      p.say("got_key")
      p.setQuest("done")
      -- (a short scene: on the cage's gate as the padlock drops, then up the headframe to the sheave as the bell rings below -
      -- p.sceneCam shots, plus/space/SpaceScene: the camera looks at its subject, never orbits Wes)
      if p.sceneBars then p.sceneBars(true) end
      if p.sceneCam then p.sceneCam({ eye = { 30, 30, 290 }, at = { 70, 12, 264 }, secs = 1.2 }) end
      p.wait(1.4)
      if p.sound then pcall(p.sound, 0x44) end
      if p.sceneCam then p.sceneCam({ eye = { 20, 40, 300 }, at = { 88, 54, 264 }, secs = 1.4 }) end
      p.wait(1.4)
      p.say("key_turns")
      if p.sceneEnd then p.sceneEnd(0.8) end
      p.wait(0.8)
      if p.sceneBars then p.sceneBars(false) end
      p.unlock()
    end,
    -- the mine's freight stair (plus:i3_lab) before the key
    stair = function(p) p.speaker(nil); p.say("stair_shut") end,
  },
}
