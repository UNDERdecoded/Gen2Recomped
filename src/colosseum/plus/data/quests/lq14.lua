-- COLOSSEUM+ DEOXYS round 1: LQ14 "The Fallen Star" (DEOXYS; COLOSSEUM_PLUS.md 8, 22 - REDESIGNED per the user 2026-12-18:
-- "Deoxys should have a moon map where he is encountered with a trip there by rocket at a space station taken over by the
-- enemies and then you take it back and take a rocket trip to space with a tough dungeon, and a moon lab you find on a lunar
-- surface with multiple rooms going deeper under the lunar surface where you finally get to the boss and he has the shadow
-- deoxys"). The station takeover is the KEY QUEST (quests/lq14k.lua -> the LAUNCH KEY, row 0x7E3E); this quest is the
-- legendary's own: THE LAUNCH (the SKYLARK II from the STARFALL RANGE's pad: countdown, the cabin, liftoff seen from the
-- yard, the ascent, orbit, docking - plus/space/SpaceLook's sky, windows and rocket) -> THE HALO PLATFORM, a derelict
-- orbital waystation MARRICK's crew holds (the DOCKING RING: the airlock, a HULL BREACH - O2 drains until a STEEL-type
-- POKeMON pulls a plate over it; the DRIFT BAY: ZERO-G - push off and float straight until a crate stops you, the bay's air
-- thin until an ELECTRIC-type POKeMON restarts its air plant) -> [round 2: the platform's spine and lander bay, the lander
-- to the MOON: the lunar surface MARE ORRIS (craters, regolith, Earth in the black sky, long shadows) -> the SELENE DEEP LAB
-- found on the surface, three levels down under the regolith -> MARRICK with SHADOW DEOXYS (form changes as phases; its
-- SEALED heart, roster sh39) -> home]. LightDepths (LIGHT r4) watches for DEOXYS purified / unsealed in the party and sets
-- light.sealed_deoxys - nothing here sets it by hand.
local GATE = { all = { { credits = true }, { any = { { flag = "lq13.snagged" }, { flag = "lq13.done" } } } } }
return {
  kind = "quest",
  id = "lq14",
  title = "The Fallen Star",
  type = "main",
  chapter = "LQ14",
  offer = GATE,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:lq14_yard", x = 60, z = -140, label = "lq14.where" },
  giver = "oda",
  -- the legendary area (the launch) is LOCKED behind the LAUNCH KEY from the key quest (legends/LegendKeys): the gantry's
  -- boarding trigger; `keep` = saves already past it (migration)
  legendKey = { item = "launch_key", row = 0x7E3E, quest = "lq14k", keep = { "lq14.launched", "lq14.done" },
    locks = { { room = "plus:lq14_yard", trigger = "lq14_gantry" } } },
  flags = { "boarded", "launched", "docked", "airlock", "breach", "airplant", "seen_dock", "seen_drift", "drift_told", "beat_pike",
    "beat_isolde", "drift_done", "air_told", "spine", "done" },
  speakers = {
    oda = { name = "oda_name" },
    rui = { name = "rui_name" },
  },
  steps = {
    { id = "board", text = "step_board", flag = "launched", where = { room = "plus:lq14_yard", x = 58, z = -134 } },
    { id = "dock", text = "step_dock", flag = "airlock", where = { room = "plus:lq14_dock", x = 0, z = 140 } },
    { id = "breach", text = "step_breach", flag = "breach", where = { room = "plus:lq14_dock", x = 0, z = -20 } },
    { id = "drift", text = "step_drift", flag = "drift_done", where = { room = "plus:lq14_drift", x = 84, z = -220 } },
    { id = "spine", text = "step_spine", flag = "spine", where = { room = "plus:lq14_drift", x = 84, z = -236 } },
  },
  typePuzzles = {
    { id = "breach", wired = true, obstacle = "lq14_breach_plate", type = "STEEL", room = "plus:lq14_dock", at = "the hull breach in the docking ring",
      what = "a STEEL-type POKeMON pulls a hull plate over the breach: the air holds and the ring can be crossed",
      alt = "no STEEL type: the ORRE RANGERS' loan POKeMON rides along in the SKYLARK's kit (the kit's no-soft-lock rule)" },
    { id = "airplant", wired = true, obstacle = "lq14_airplant", type = "ELECTRIC", room = "plus:lq14_drift", at = "the drift bay's dead AIR PLANT",
      what = "an ELECTRIC-type POKeMON restarts the air plant: the bay's O2 stops draining (optional - the bay can be crossed on one breath)",
      alt = "optional; the loan POKeMON as well" },
  },
  scripts = {
    -- the gantry's lift (the boarding trigger; locked behind the LAUNCH KEY): the whole flight is one script
    board = function(p)
      p.speaker(nil)
      if p.flag("launched") then p.say("pad_empty"); return end
      p.say("board_look")
      if not p.yesno("board_ask") then return end
      p.lock()
      p.setFlag("boarded")
      p.fade("out", 0.5)
      p.warp("plus:lq14_cockpit", 1)
      p.fade("in", 0.5)
      p.lock()
      p.speaker("oda"); p.say("oda_radio_check")
      p.speaker("rui"); p.say("rui_strap")
      -- the countdown (the HUD reads lq14.count; the cabin shakes harder toward zero)
      p.speaker(nil)
      for n = 10, 0, -1 do
        p.setVar("count", n)
        p.setVar("shake", n <= 3 and (4 - n) * 0.6 or 0)
        if n == 6 then p.sound(0x47) end
        p.wait(0.9)
      end
      p.setVar("shake", 3)
      p.say("liftoff_line")
      p.fade("out", 0.4)
      p.setVar("count", -1); p.setVar("shake", 0)
      -- the liftoff, seen from the yard (Wes is in the cabin: hidden)
      p.setVar("hide", 1)
      p.warp("plus:lq14_yard", 3)
      p.camera({ yaw = 0, pitch = 9, dist = 330 })
      p.fade("in", 0.4)
      p.setVar("liftoff", 1)
      p.wait(7.5)
      p.fade("out", 0.6)
      p.setFlag("launched")
      p.setVar("liftoff", 0); p.setVar("hide", 0)
      p.cameraReset()
      -- the ascent and orbit in the cabin (the window's stage: 1 ascent -> 2 orbit -> 3 docking)
      p.setVar("stage", 1)
      p.warp("plus:lq14_cockpit", 2)
      p.fade("in", 0.6)
      p.lock()
      p.setVar("shake", 1.6)
      for k = 1, 20 do p.setVar("stage", 1 + k / 20); p.wait(0.2) end
      p.setVar("shake", 0)
      p.speaker("oda"); p.say("oda_orbit")
      p.speaker("rui"); p.say("rui_earth")
      p.speaker(nil); p.say("halo_seen")
      for k = 1, 20 do p.setVar("stage", 2 + k / 20); p.wait(0.2) end
      p.say("docking_line")
      p.fade("out", 0.6)
      p.setFlag("docked")
      p.warp("plus:lq14_dock", 1)
      p.fade("in", 0.6)
      p.unlock()
      p.speaker("rui"); p.say("rui_dock")
    end,
    -- the cabin after the flight (docked): the radio
    cabin = function(p) p.speaker(nil); p.say(p.flag("docked") and "cabin_docked" or "cabin_look") end,
    -- THE DOCKING RING
    dock = function(p)
      if p.flag("seen_dock") then return end
      p.setFlag("seen_dock"); p.speaker(nil); p.say("dock_first")
    end,
    airlock = function(p)
      p.speaker(nil)
      if p.flag("airlock") then p.say("airlock_open"); return end
      p.say("airlock_look")
      if not p.yesno("airlock_ask") then return end
      p.sound(0x44)
      p.say("airlock_cycle")
      p.wait(1.0)
      p.setFlag("airlock")
      p.say("airlock_done")
      if not p.flag("air_told") then p.setFlag("air_told"); p.speaker("rui"); p.say("rui_air") end
    end,
    breach_look = function(p) p.speaker(nil); p.say(p.flag("breach") and "breach_sealed" or "breach_warn") end,
    -- THE DRIFT BAY
    drift = function(p)
      if p.flag("seen_drift") then return end
      p.setFlag("seen_drift"); p.speaker(nil); p.say("drift_first")
      p.speaker("rui"); p.say("rui_drift")
    end,
    drift_board = function(p) p.speaker(nil); p.say("drift_board") end,
    drift_out = function(p)
      if p.flag("drift_done") then return end
      p.setFlag("drift_done"); p.speaker(nil); p.say("drift_crossed")
    end,
    -- the bay's north hatch: the platform's spine (round 2)
    spine = function(p)
      p.speaker(nil)
      p.say("spine_shut")
      if not p.flag("spine") then p.setFlag("spine"); p.speaker("rui"); p.say("rui_spine") end
    end,
  },
}
