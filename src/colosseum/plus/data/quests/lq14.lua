-- COLOSSEUM+ DEOXYS round 1: LQ14 "The Fallen Star" (DEOXYS; COLOSSEUM_PLUS.md 8, 22 - REDESIGNED per the user 2026-12-18:
-- "Deoxys should have a moon map where he is encountered with a trip there by rocket at a space station taken over by the
-- enemies and then you take it back and take a rocket trip to space with a tough dungeon, and a moon lab you find on a lunar
-- surface with multiple rooms going deeper under the lunar surface where you finally get to the boss and he has the shadow
-- deoxys"). The station takeover is the KEY QUEST (quests/lq14k.lua -> the LAUNCH KEY, row 0x7E3E); this quest is the
-- legendary's own: THE LAUNCH (the SKYLARK II from the STARFALL RANGE's pad: countdown, the cabin, liftoff seen from the
-- yard, the ascent, orbit, docking - plus/space/SpaceLook's sky, windows and rocket) -> THE HALO PLATFORM, a derelict
-- orbital waystation MARRICK's crew holds (the DOCKING RING: the airlock, a HULL BREACH - O2 drains until a STEEL-type
-- POKeMON pulls a plate over it; the DRIFT BAY: ZERO-G - push off and float straight until a crate stops you, the bay's air
-- thin until an ELECTRIC-type POKeMON restarts its air plant) -> DEOXYS round 2: THE SPINE (spin sections, two breaches -
-- ICE / STEEL, the reactor purged by RADIANT light) -> the LANDER BAY (ADJUTANT CORVEN) -> the DESCENT -> MARE ORRIS (the
-- moon: craters, regolith, Earth in the black sky, long shadows, low gravity, the rille leap, O2 caches) -> the SELENE
-- DEEP LAB (the dome; B1 survey labs; B2 the core shaft's catwalks, the RADIANT purge, the RITUAL LOCK; B3 MARRICK's
-- chamber) -> MARRICK with SHADOW DEOXYS (its FORM PHASES - plus/space/DeoxysPhase; its SEALED heart, roster sh39) ->
-- home (the climb out, re-entry, the capsule, ODA). CUTSCENES (plus/space/SpaceScene) at the spine, the reactor, the
-- lander bay, the landing + first view of Earth, the dome, the shaft, the ritual, MARRICK's reveal / defeat / escape and
-- the return. LightDepths (LIGHT r4) watches for DEOXYS purified / unsealed in the party and sets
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
    "beat_isolde", "drift_done", "air_told", "spine", "done",
    -- deoxys2: the spine, the lander bay, the moon, the Selene Deep Lab, MARRICK, the return
    "welds", "seen_spine", "reactor", "rui_reactor", "ice", "plate2", "seen_lander", "beat_corven", "landed", "earth_seen", "leap_told",
    "seen_buggy", "dome", "seen_lab0", "seen_lab1", "seal1", "rui_seal1", "rested_b1", "seen_records", "seen_lab2", "purge2", "rui_purge2",
    "ritual", "rui_ritual", "seen_lab3", "marrick_met", "marrick_p1", "deoxys_ko", "beat_marrick", "marrick_won", "snagged", "marrick_gone", "heart_seen",
    "home", "seen_halo" },
  speakers = {
    oda = { name = "oda_name" },
    oda_yard = { name = "oda_name2", npc = "lq14_oda_yard" },
    rui = { name = "rui_name" },
    corven = { name = "corven_name", npc = "lq14_corven" },
    marrick = { name = "marrick_name", npc = "lq14_marrick" },
  },
  steps = {
    { id = "board", text = "step_board", flag = "launched", where = { room = "plus:lq14_yard", x = 58, z = -134 } },
    { id = "dock", text = "step_dock", flag = "airlock", where = { room = "plus:lq14_dock", x = 0, z = 140 } },
    { id = "breach", text = "step_breach", flag = "breach", where = { room = "plus:lq14_dock", x = 0, z = -20 } },
    { id = "drift", text = "step_drift", flag = "drift_done", where = { room = "plus:lq14_drift", x = 84, z = -220 } },
    { id = "spine", text = "step_spine", flag = "welds", where = { room = "plus:lq14_drift", x = 84, z = -236 } },
    -- deoxys2
    { id = "reactor", text = "step_reactor", flag = "reactor", where = { room = "plus:lq14_spine", x = -50, z = 14 } },
    { id = "breaches", text = "step_breaches", flag = "plate2", where = { room = "plus:lq14_spine", x = 124, z = -200 } },
    { id = "corven", text = "step_corven", flag = "beat_corven", where = { room = "plus:lq14_lander", x = -46, z = -72 } },
    { id = "land", text = "step_land", flag = "landed", where = { room = "plus:lq14_lander", x = 0, z = -96 } },
    { id = "dome", text = "step_dome", flag = "dome", where = { room = "plus:lq14_moon", x = 40, z = -240 } },
    { id = "seal1", text = "step_seal1", flag = "seal1", where = { room = "plus:lq14_lab1", x = 130, z = -86 } },
    { id = "purge2", text = "step_purge2", flag = "purge2", where = { room = "plus:lq14_lab2", x = 0, z = -104 } },
    { id = "ritual", text = "step_ritual", flag = "ritual", where = { room = "plus:lq14_lab2", x = 0, z = -218 } },
    { id = "marrick", text = "step_marrick", flag = "marrick_won", where = { room = "plus:lq14_lab3", x = 0, z = -150 } },
    { id = "home", text = "step_home", flag = "home", where = { room = "plus:lq14_moon", x = -18, z = 212 } },
  },
  typePuzzles = {
    { id = "breach", wired = true, obstacle = "lq14_breach_plate", type = "STEEL", room = "plus:lq14_dock", at = "the hull breach in the docking ring",
      what = "a STEEL-type POKeMON pulls a hull plate over the breach: the air holds and the ring can be crossed",
      alt = "no STEEL type: the ORRE RANGERS' loan POKeMON rides along in the SKYLARK's kit (the kit's no-soft-lock rule)" },
    { id = "airplant", wired = true, obstacle = "lq14_airplant", type = "ELECTRIC", room = "plus:lq14_drift", at = "the drift bay's dead AIR PLANT",
      what = "an ELECTRIC-type POKeMON restarts the air plant: the bay's O2 stops draining (optional - the bay can be crossed on one breath)",
      alt = "optional; the loan POKeMON as well" },
    -- deoxys2: the spine's two breaches
    { id = "ice", wired = true, obstacle = "lq14_ice_plug", type = "ICE", room = "plus:lq14_spine", at = "the spine's first torn deck",
      what = "an ICE-type POKeMON freezes a plug of ice over the torn deck: the air holds and the corridor can be crossed",
      alt = "no ICE type: the ORRE RANGERS' loan POKeMON (the kit's no-soft-lock rule)" },
    { id = "plate2", wired = true, obstacle = "lq14_plate2", type = "STEEL", room = "plus:lq14_spine", at = "the spine's second torn deck",
      what = "a STEEL-type POKeMON drags a hull plate over it", alt = "the loan POKeMON as well" },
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
      p.camera({ yaw = 0, pitch = 11, dist = 62 }) -- the cabin: low, the window in view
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
      if p.shot then p.wait(0.1); p._sceneShots = true; p.sceneBars(true); p.shot({ on = "rocket", pan = { x = 100, y = 240, z = -174 }, frame = "wide", from = 0, elev = 4, dist = 430, secs = 7.2, wait = false }) else p.camera({ yaw = 0, pitch = 9, dist = 330 }) end -- scenes1: the liftoff framed on the ROCKET and tilting up with it (not an orbit round the hidden Wes); cameraReset below ends it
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
      p.camera({ yaw = 0, pitch = 11, dist = 62 })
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
      p.cameraReset()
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
      p.setFlag("seen_dock")
      -- deoxys2 (cutscene): docked - the ring round the hub, the breach's stars, the title
      p.lock()
      p.sceneBars(true)
      p.sceneCam({ eye = { 0, 40, 200 }, at = { 0, 26, 110 } })
      p.sceneCam({ eye = { 90, 90, 90 }, at = { 0, 16, -40 }, secs = 3.0 })
      p.wait(3.0)
      p.sceneTitle("title_halo", 3.2)
      p.speaker(nil); p.say("dock_first")
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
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
    -- deoxys2: THE DRIFT BAY's north hatch - welded shut by the crew; ISOLDE's cutting torch lies by it
    spine = function(p)
      p.speaker(nil)
      if p.flag("welds") then return end
      p.say("spine_shut")
      if not p.flag("spine") then p.setFlag("spine"); p.speaker("rui"); p.say("rui_spine") end
      p.speaker(nil)
      p.say("torch_found")
      if not p.yesno("torch_ask") then return end
      p.lock()
      p.sound(0x44)
      p.say("welds_cutting")
      p.wait(1.0)
      p.setFlag("welds")
      p.say("welds_cut")
      p.unlock()
    end,
    -- ================= THE SPINE =================
    spine_in = function(p)
      if p.flag("seen_spine") then return end
      p.setFlag("seen_spine")
      p.lock()
      p.sceneBars(true)
      -- the scene: up the corridor to the turning ring, then the reactor's violet glow beyond
      p.sceneCam({ eye = { 0, 34, 214 }, at = { 0, 26, 150 } })
      p.wait(0.4)
      p.sceneCam({ eye = { 0, 52, 176 }, at = { 0, 24, 100 }, secs = 2.6 })
      p.wait(2.6)
      p.sceneTitle("title_spine", 3.4)
      p.speaker(nil); p.say("spine_first")
      p.sceneCam({ eye = { 40, 90, 120 }, at = { -50, 30, -40 }, secs = 2.4 })
      p.wait(2.4)
      p.speaker("rui"); p.say("rui_spin")
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
    end,
    -- the REACTOR in the crew's darkness: only RADIANT light purges it (the lander bay's power)
    reactor = function(p)
      p.speaker(nil)
      if p.flag("reactor") then return end
      p.say("reactor_look")
      local L = p.light()
      if L.radiant < 1 then
        p.say(L.light >= 1 and "reactor_light_only" or "reactor_no_light")
        if not p.flag("rui_reactor") then p.setFlag("rui_reactor"); p.speaker("rui"); p.say("rui_reactor") end
        return
      end
      if not p.yesno("reactor_ask", { mon = L.radiantName }) then return end
      p.lock()
      p.sceneBars(true)
      p.sceneCam({ eye = { 10, 40, 60 }, at = { -50, 34, -40 }, secs = 1.2 })
      p.say("reactor_glow", { mon = L.radiantName })
      p.setFlag("reactor")
      p.sound(0x3CA)
      p.sceneShake(1.2, 1.6)
      p.wait(1.8)
      p.say("reactor_done")
      p.sceneCam({ eye = { 124, 50, -250 }, at = { 124, 20, -330 }, secs = 2.0 })
      p.wait(2.0)
      p.say("reactor_door")
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
    end,
    lander_door = function(p) if not p.flag("reactor") then p.speaker(nil); p.say("lander_dead") end end,
    -- ================= THE LANDER BAY =================
    lander_in = function(p)
      if p.flag("seen_lander") then return end
      p.setFlag("seen_lander")
      p.lock()
      p.sceneBars(true)
      p.sceneCam({ eye = { 0, 40, 170 }, at = { 0, 30, 60 } })
      p.sceneCam({ eye = { 120, 70, 0 }, at = { 0, 40, -150 }, secs = 3.0 })
      p.wait(3.0)
      p.sceneTitle("title_lander", 3.2)
      p.speaker(nil); p.say("lander_first")
      p.sceneCam({ eye = { -10, 30, -10 }, at = { -46, 22, -72 }, secs = 1.6 })
      p.wait(1.4)
      p.alert("lq14_corven")
      p.wait(0.8)
      p.speaker("corven"); p.say("corven_spot")
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
    end,
    -- ADJUTANT CORVEN: MARRICK's second in command (a double)
    talk_corven = function(p)
      p.speaker("corven")
      if p.flag("beat_corven") then p.say("corven_after"); return end
      p.say("corven_intro")
      local r = p.trainer("corven")
      if r ~= "won" then return end
      p.setFlag("beat_corven")
      p.speaker("corven"); p.say("corven_beaten")
      p.speaker("rui"); p.say("rui_lander")
    end,
    -- THE DESCENT: the survey lander's cabin (the window: the moon grows, then the surface), the landing seen from the
    -- regolith, then Wes's first steps - and EARTH over the rim
    descend = function(p)
      p.speaker(nil)
      if p.flag("landed") then
        p.say("lander_again")
        if not p.yesno("lander_down_ask") then return end
        p.fade("out", 0.5); p.warp("plus:lq14_moon", 1); p.fade("in", 0.5)
        return
      end
      p.say("lander_look")
      if not p.yesno("lander_ask") then return end
      p.lock()
      p.fade("out", 0.5)
      p.setVar("stage", 4)
      p.warp("plus:lq14_cockpit", 4)
      p.camera({ yaw = 0, pitch = 11, dist = 62 })
      p.fade("in", 0.5)
      p.lock()
      p.speaker("rui"); p.say("rui_descent")
      p.speaker(nil)
      p.setVar("shake", 0.8)
      for k = 1, 20 do p.setVar("stage", 4 + k / 20); p.wait(0.22) end
      p.setVar("shake", 2.2)
      p.say("touchdown_line")
      p.setVar("shake", 0)
      p.fade("out", 0.5)
      p.cameraReset()
      -- the landing, seen from the regolith (Wes is in the lander: hidden)
      p.setVar("hide", 1)
      p.warp("plus:lq14_moon", 1)
      p.lock()
      p.sceneBars(true)
      -- (the camera's target rides the lander down: the same eased curve as SpaceLook.flyY, 360 -> 0 over 7 s)
      p.sceneCam({ eye = { -150, 40, 380 }, at = { 20, 380, 200 } })
      p.setVar("landing", 1)
      p.fade("in", 0.5)
      p.sceneCam({ eye = { -130, 26, 360 }, at = { 20, 22, 200 }, secs = 7.0 })
      p.wait(7.4)
      p.setVar("landing", 0)
      p.setFlag("landed")
      p.wait(0.6)
      p.setVar("hide", 0)
      -- first steps, then the camera tips up past the rim to EARTH
      p.sceneCam({ eye = { -40, 28, 290 }, at = { -40, 16, 230 }, secs = 1.2 })
      p.wait(1.4)
      p.speaker(nil); p.say("moon_first")
      p.sceneCam({ eye = { -30, 30, 300 }, at = { -107, 158, 44 }, secs = 3.2 })
      p.wait(3.2)
      p.setFlag("earth_seen")
      p.sceneTitle("title_moon", 3.6)
      p.speaker("rui"); p.say("rui_earth_moon")
      p.speaker(nil); p.say("moon_air")
      p.sceneEnd(1.0); p.wait(1.0)
      p.sceneBars(false)
      p.unlock()
    end,
    -- ================= MARE ORRIS =================
    moon_in = function(p) end,
    -- THE RILLE: the one way across is a low-gravity leap
    leap_n = function(p) p.speaker(nil); if not p.flag("leap_told") then p.setFlag("leap_told"); p.say("rille_look") end; if p.yesno("leap_ask") then p.lock(); p.moonLeap(-96, -86, 2.6, 30); p.unlock() end end,
    leap_s = function(p) p.speaker(nil); if p.yesno("leap_back_ask") then p.lock(); p.moonLeap(-96, -32, 2.6, 30); p.unlock() end end,
    buggy = function(p)
      p.speaker(nil); p.say("buggy_look")
      if not p.flag("seen_buggy") then p.setFlag("seen_buggy"); p.speaker("rui"); p.say("rui_buggy") end
    end,
    -- the dome found in the far rim's lee (the scene: from the plateau up to the dome)
    dome_first = function(p)
      if p.flag("dome") then return end
      p.setFlag("dome")
      p.lock()
      p.sceneBars(true)
      p.sceneCam({ eye = { 70, 40, -170 }, at = { 40, 30, -250 } })
      p.sceneCam({ eye = { 110, 70, -200 }, at = { 40, 34, -345 }, secs = 3.0 })
      p.wait(3.0)
      p.sceneTitle("title_lab", 3.4)
      p.speaker(nil); p.say("dome_line")
      p.speaker("rui"); p.say("rui_dome")
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
    end,
    -- ================= THE SELENE DEEP LAB =================
    lab0_in = function(p)
      if p.flag("seen_lab0") then return end
      p.setFlag("seen_lab0"); p.speaker(nil); p.say("lab0_first")
    end,
    lab1_in = function(p)
      if p.flag("seen_lab1") then return end
      p.setFlag("seen_lab1"); p.speaker(nil); p.say("lab1_first")
      p.speaker("rui"); p.say("rui_lab1")
    end,
    medbay = function(p)
      p.speaker(nil); p.say("medbay_look")
      if p.yesno("medbay_ask") then p.heal(); p.setFlag("rested_b1"); p.say("medbay_rested") end
    end,
    records = function(p)
      p.speaker(nil); p.say("records")
      if not p.flag("seen_records") then p.setFlag("seen_records"); p.speaker("rui"); p.say("rui_records") end
    end,
    -- the B1 film (a LIGHT POKeMON burns it, as P1 at the range)
    seal1 = function(p)
      p.speaker(nil)
      if p.flag("seal1") then return end
      p.say("seal1_look")
      local L = p.light()
      if L.light < 1 then
        p.say("seal1_no_light")
        if not p.flag("rui_seal1") then p.setFlag("rui_seal1"); p.speaker("rui"); p.say("rui_seal1") end
        return
      end
      if not p.yesno("seal1_ask", { mon = L.stepName }) then return end
      p.say("seal1_glow", { mon = L.stepName })
      p.setFlag("seal1")
      p.sound(0x3CA)
      p.wait(1.2)
      p.say("seal1_done")
    end,
    -- B2: the shaft (the scene: looking down it)
    lab2_in = function(p)
      if p.flag("seen_lab2") then return end
      p.setFlag("seen_lab2")
      p.lock()
      p.sceneBars(true)
      p.sceneCam({ eye = { 0, 40, 170 }, at = { 0, 20, 60 } })
      p.sceneCam({ eye = { 30, 170, 100 }, at = { 0, -160, -40 }, secs = 3.2 })
      p.wait(3.2)
      p.sceneTitle("title_shaft", 3.2)
      p.speaker(nil); p.say("lab2_first")
      p.sceneCam({ eye = { 0, 60, 60 }, at = { 0, 30, -232 }, secs = 2.2 })
      p.wait(2.2)
      p.speaker("rui"); p.say("rui_lab2")
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
    end,
    purge2 = function(p)
      p.speaker(nil)
      if p.flag("purge2") then return end
      p.say("purge2_look")
      local L = p.light()
      if L.radiant < 1 then
        p.say(L.light >= 1 and "purge2_light_only" or "purge2_no_light")
        if not p.flag("rui_purge2") then p.setFlag("rui_purge2"); p.speaker("rui"); p.say("rui_purge2") end
        return
      end
      if not p.yesno("purge2_ask", { mon = L.radiantName }) then return end
      p.say("purge2_glow", { mon = L.radiantName })
      p.setFlag("purge2")
      p.sound(0x3CA)
      p.wait(1.6)
      p.say("purge2_done")
    end,
    -- THE RITUAL LOCK: two Light POKeMON together, one of them RADIANT (the dark-lab rule)
    ritual = function(p)
      p.speaker(nil)
      if p.flag("ritual") then return end
      p.say("ritual_look")
      local L = p.light()
      if L.radiant < 1 or L.light < 2 then
        p.say("ritual_short", { n = L.light, r = L.radiant })
        if not p.flag("rui_ritual") then p.setFlag("rui_ritual"); p.speaker("rui"); p.say("rui_ritual") end
        return
      end
      local partner = L.lightName or L.stepName
      if not p.yesno("ritual_ask", { mon = L.radiantName, mon2 = partner }) then return end
      p.lock()
      p.sceneBars(true)
      p.sceneCam({ eye = { 30, 40, -170 }, at = { 0, 30, -236 }, secs = 1.2 })
      p.say("ritual_glow", { mon = L.radiantName, mon2 = partner })
      p.setFlag("ritual")
      p.sound(0x3CA)
      p.sceneShake(1.0, 1.4)
      p.wait(2.0)
      p.say("ritual_done")
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
    end,
    -- ================= MARRICK'S CHAMBER =================
    lab3_in = function(p)
      if p.flag("seen_lab3") then return end
      p.setFlag("seen_lab3"); p.speaker(nil); p.say("lab3_first")
    end,
    -- MARRICK: the reveal (the cradle, SHADOW DEOXYS), his team, then DEOXYS itself with its FORM PHASES
    -- (plus/space/DeoxysPhase); a whiteout ends the script - both phases again; a knocked-out DEOXYS falls back into the
    -- cradle (a legend is never lost: phase 2 can be fought again)
    talk_marrick = function(p)
      if p.flag("marrick_won") then return end -- (the trainer system sets beat_marrick itself after phase 1)
      p.lock()
      if not p.flag("marrick_met") then
        p.setFlag("marrick_met")
        p.sceneBars(true)
        p.sceneCam({ eye = { 70, 40, -60 }, at = { 0, 24, -150 } })
        p.wait(0.2)
        p.alert("lq14_marrick")
        p.speaker("marrick"); p.say("marrick_reveal")
        p.sceneCam({ eye = { 40, 46, -140 }, at = { 0, 30, -215 }, secs = 2.6 })
        p.wait(2.6)
        p.speaker(nil); p.say("cradle_reveal")
        p.sceneShake(0.8, 1.0)
        p.speaker("rui"); p.say("rui_deoxys")
        p.sceneCam({ eye = { 10, 26, -112 }, at = { 0, 22, -150 }, secs = 1.6 })
        p.wait(1.6)
        p.speaker("marrick"); p.say("marrick_intro")
        p.sceneEnd(0.6); p.wait(0.6)
        p.sceneBars(false)
      else
        p.speaker("marrick"); p.say(p.flag("deoxys_ko") and "marrick_again_ko" or "marrick_again")
      end
      p.unlock()
      if not p.flag("marrick_p1") then
        local r = p.trainer("marrick")
        if r ~= "won" then return end
        p.setFlag("marrick_p1")
        p.speaker("marrick"); p.say("marrick_phase2")
        p.speaker(nil); p.say("cradle_opens")
      end
      local r2 = p.trainer("marrick2")
      if r2 ~= "won" then p.setFlag("marrick_p1", false); return end
      if not p.flag("shadow.snag_sh39") then
        -- knocked out, not snagged: the cradle catches it again (phase 2 waits, MARRICK keeps the chamber)
        p.setFlag("deoxys_ko")
        p.speaker(nil); p.say("deoxys_caught")
        p.speaker("marrick"); p.say("marrick_ko")
        return
      end
      p.setFlag("snagged")
      p.setFlag("marrick_won")
      -- the defeat and the escape
      p.lock()
      p.sceneBars(true)
      p.sceneCam({ eye = { 50, 30, -100 }, at = { 0, 22, -150 }, secs = 1.0 })
      p.speaker("marrick"); p.say("marrick_beaten")
      p.speaker(nil); p.say("chamber_gold")
      p.sound(0x3CA)
      p.speaker("marrick"); p.say("marrick_escape")
      p.sceneCam({ eye = { 70, 50, 60 }, at = { 0, 20, 120 }, secs = 2.4 })
      p.walk("lq14_marrick", 60, 60)
      p.walk("lq14_marrick", 0, 196)
      p.setFlag("marrick_gone")
      p.speaker("rui"); p.say("rui_marrick_gone")
      p.sceneEnd(0.8); p.wait(0.8)
      p.sceneBars(false)
      p.unlock()
      p.speaker(nil); p.say("heart_sealed")
    end,
    cradle = function(p)
      p.speaker(nil); p.say("cradle_empty")
      if not p.flag("heart_seen") then p.setFlag("heart_seen"); p.speaker("rui"); p.say("rui_heart") end
    end,
    -- ================= HOME =================
    -- at the lander's ladder once MARRICK is beaten: the climb out, the HALO, the SKYLARK's re-entry, the capsule under
    -- its parachute on the range, ODA - the rewards, LQ14 done
    go_home = function(p)
      p.speaker(nil)
      if p.flag("home") then return end
      p.say("home_look")
      if not p.yesno("home_ask") then return end
      p.lock()
      p.sceneBars(true)
      p.setVar("hide", 1)
      p.sceneCam({ eye = { -120, 30, 300 }, at = { 20, 40, 200 }, secs = 0.8 })
      p.wait(0.8)
      p.setVar("ascent", 1)
      p.sceneCam({ eye = { -110, 30, 300 }, at = { 20, 240, 200 }, secs = 5.5 })
      p.wait(5.6)
      p.fade("out", 0.6)
      p.setVar("ascent", 0)
      p.sceneEnd(0.01)
      p.sceneBars(false)
      p.setVar("hide", 0)
      -- the cabin: the moon falls away; the HALO; the SKYLARK's re-entry (the window's stages backwards, glowing)
      p.setVar("stage", 4.6)
      p.warp("plus:lq14_cockpit", 4)
      p.camera({ yaw = 0, pitch = 11, dist = 62 })
      p.fade("in", 0.6)
      p.lock()
      for k = 1, 12 do p.setVar("stage", 4.6 - k * 0.13); p.wait(0.2) end
      p.speaker("rui"); p.say("rui_home")
      p.speaker("oda"); p.say("oda_reentry")
      p.speaker(nil)
      p.setVar("shake", 2.4)
      for k = 1, 20 do p.setVar("stage", 2 - k / 20 * 2); p.wait(0.2) end
      p.say("reentry_line")
      p.setVar("shake", 0)
      p.fade("out", 0.6)
      p.cameraReset()
      -- the capsule under its parachute over the range
      p.setVar("hide", 1)
      p.warp("plus:lq14_yard", 3)
      p.lock()
      p.sceneBars(true)
      -- (the camera's target rides the capsule down: SpaceLook.flyY's eased curve, 700 -> 0 over 9 s)
      p.sceneCam({ eye = { 130, 40, 170 }, at = { -10, 740, -60 } })
      p.setVar("splash", 1)
      p.fade("in", 0.6)
      p.sceneCam({ eye = { 120, 30, 160 }, at = { -10, 30, -60 }, secs = 9.0 })
      p.wait(9.3)
      p.setVar("splash", 0)
      p.umbralPlace(18, -50, 270)
      p.setVar("hide", 0)
      p.setFlag("home")
      p.sceneCam({ eye = { 30, 34, 40 }, at = { 30, 16, -60 }, secs = 1.4 })
      p.wait(1.4)
      p.speaker("oda_yard"); p.say("oda_welcome")
      p.speaker("rui"); p.say("rui_welcome")
      p.speaker("oda_yard"); p.say("oda_rewards")
      p.giveItem(109, 3) -- STAR PIECE x3 (the disc's row)
      p.giveItem(94, 1)  -- MOON STONE (the disc's row)
      p.giveItem(68, 2)  -- RARE CANDY x2 (the disc's row)
      p.setVar("moonrock", 1)
      p.speaker(nil); p.say("moonrock_got")
      p.setFlag("done"); p.setQuest("done")
      p.speaker("oda_yard"); p.say("oda_end")
      p.sceneEnd(1.0); p.wait(1.0)
      p.sceneBars(false)
      p.unlock()
      p.speaker(nil); p.say("e9_lead")
    end,
    talk_oda_yard = function(p) p.speaker("oda_yard"); p.say("oda_after") end,
  },
}
