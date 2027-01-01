-- COLOSSEUM+ KYOGRE round 1: LQ05 "The Tide Cave" - KYOGRE's legendary quest, chapter E5 (COLOSSEUM_PLUS.md 3.5 E5, 8 LQ05,
-- LQ05 as built). User request (2026-12-18): "kyogre deep in the ocean with similar captivity by the enemy a difficult lab
-- takeover unique difficult puzzles and landscapes ... a 3d representation of [a crater city] accessible through using dive
-- in the ocean and up coming through a special area inside a cave that is underwater".
-- CAPTAIN ONDRA's remnant divers (the Cipher remnant, the Collector's people) have sunk a PRESSURE DOME on the floor of the
-- deep under the Saltwind Sea. Inside, a sleeping KYOGRE lies in a PRESSURE CAGE that squeezes its heart into Shadow
-- conversion: the Saltwind tides have gone still. Wes goes DOWN from the Gull Trench's drop-off, finds the crater city of
-- HOLLOWMERE whose wardens keep the sea's song, and (round 2) TAKES THE DOME OVER - with LIGHT / RADIANT POKeMON.
-- Round 1 builds the descent and the way to the city (the journal's first chapter of the quest):
--   * THE KELP STEPS (plus:lq05_shelf): the JET MANIFOLD and THE KELP CHUTE (PUZZLE 1: route the divers' jet with two
--     wheels - four outlets, one carries Wes down the chute, one back up; the start setting sweeps him back);
--     DIVER NERISE (+ Shadow RELICANTH, sh91);
--   * THE BLACKWATER TRENCH (plus:lq05_trench): the PRESSURE-DARK (the lead's light / a WATER type), THE BLACKWATER FLATS
--     (PUZZLE 2: undertows everywhere but one lane; SONAR BUOYS light it); DIVER CORVO (+ Shadow SHARPEDO, sh28); the
--     BLACKWATER throat (a WATER type or a LIGHT POKeMON holds it back); the dome's PRESSURE HATCH, sealed (round 2);
--   * THE MERE TUNNEL (plus:lq05_grotto): THE SIPHON (PUZZLE 3: the tunnel breathes - hold in an air pocket through the
--     pull, swim on in the slack); THE MERE POOL's light shaft -> HOLLOWMERE (plus:hollowmere).
-- Round 2 (designed, COLOSSEUM_PLUS.md LQ05 as built): the key quest's TIDE BELL, the dome (4 rooms: the airlock, the
-- ballast hall - flooding / draining compartments, the pump spine, the cage hall), the takeover (LIGHT + RADIANT), ONDRA
-- with Shadow KYOGRE (Drizzle, phases: the dome floods), the sealed heart (R6: 3 RADIANT), light.sealed_kyogre.
local function lead(p)
  local ld = p.oceanLead and p.oceanLead() or { tier = 0, water = false, name = "POKeMON" }
  return ld
end
-- CUTSCENES (user 2026-12-18: in-engine scenes at the beats that deserve them): the camera eases between framings round
-- Wes (the field camera's yaw / pitch / distance; p.camera), the scene lock holds input, A advances the lines; each scene
-- runs once (its flag) and ends with the camera back on the field's own framing.
local function ease(p, a, b, secs, steps, on)
  if p.easeShot and p.easeShot(a, b, secs, on) then return end -- scenes1: a SUBJECT shot (plus/scene/SceneCam), no orbit round Wes
  -- kyogre2: the scene var (+ lq05.scene = 1): the room's own framing steps aside so the orbit holds (OceanField)
  if p.var("scene") ~= 1 then p.setVar("scene", 1); p.wait(0.05) end
  steps = steps or math.max(6, math.floor(secs * 20))
  for i = 1, steps do
    local t = i / steps
    t = t * t * (3 - 2 * t)
    p.camera({ yaw = a.yaw + (b.yaw - a.yaw) * t, pitch = a.pitch + (b.pitch - a.pitch) * t, dist = a.dist + (b.dist - a.dist) * t })
    p.wait(secs / steps)
  end
end
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
-- kyogre2 (user 2026-12-19: scenes must not orbit Wes; every shot LOOKS AT its subject): a scene shot - the scene camera's
-- eye moved to `eye`, looking at `at`, over `secs` (plus/space/SpaceScene p.sceneCam; the eyes are picked in the open air)
local function cam(p, eye, at, secs) p.sceneCam({ eye = eye, at = at, secs = secs or 0 }); p.wait((secs or 0) + 0.05) end
local function sceneIn(p) p.lock(); p.sceneBars(true) end
local function sceneOut(p) p.sceneEnd(0.8); p.wait(0.9); p.sceneBars(false); p.unlock() end
local function wheel(p, which)
  p.speaker(nil)
  local now = p.oceanWheel and p.oceanWheel(which) or 0
  p.say("wheel_look_" .. which, { pos = now == 1 and "OPEN" or "SHUT" })
  if not p.yesno("wheel_ask") then return end
  local out = p.oceanValve and p.oceanValve(which) or nil
  p.wait(0.4)
  p.say("wheel_turned")
  p.say("jet_" .. tostring(out or "none"))
  p.setVar("turns", (p.var("turns") or 0) + 1)
end
local function ping(p, line)
  p.speaker(nil)
  p.say("buoy_look")
  if not p.yesno("buoy_ask") then return end
  p.oceanPing(line)
  p.wait(0.8)
  p.say("buoy_pinged")
  if not p.flag("pinged") then p.setFlag("pinged"); p.speaker("rui"); p.say("rui_ping"); p.speaker(nil) end
end
-- kyogre2: a ballast pump station between tanks x and y: the dry tank crosses (the gauges, the lifts' power follow)
local function pump(p, x, y)
  p.speaker(nil)
  p.say("pump_look", { a = x:upper(), b = y:upper(), dry = tostring(p.oceanDry and p.oceanDry() or "a"):upper() })
  if not p.yesno("pump_ask") then return end
  local d2, moved = p.oceanBallast(x, y)
  p.wait(0.6)
  if moved then p.say("pump_moved", { dry = tostring(d2):upper() }) else p.say("pump_nothing") end
end
-- kyogre2: a PRESSURE LENS (the takeover): a LIGHT lead re-tunes it (LightRules' tiers, read only)
local function lens(p, flag, radiant)
  p.speaker(nil)
  if p.flag(flag) then p.say("lens_done"); return end
  p.say("lens_look")
  local tier, name = p.oceanLight()
  if (tier or 0) < (radiant and 2 or 1) then p.say("lens_cold"); return end
  if not p.yesno("lens_ask", { mon = name }) then return end
  sound(p, 0x3CA)
  p.setFlag(flag)
  p.say("lens_tuned", { mon = name })
end
return {
  kind = "quest",
  id = "lq05",
  title = "The Tide Cave",
  type = "main",
  chapter = "E5",
  legend = "LQ05",
  offer = { any = { { all = { { credits = true }, { flag = "e5.done" } } }, { flag = "lq05.seen_shelf" } } }, -- kyogre6: E5 SALTWIND leads in (e5.done); a save already down the deep keeps it
  -- kyogre2: the TIDE KEY (the key quest lq05k gives it back) opens the dome's pressure hatch
  legendKey = {
    item = "tide_key", row = 0x7E35, quest = "lq05k",
    keep = { "lq05.seen_dome", "lq05.done" },
    locks = { { room = "plus:lq05_trench", door = "to_dome" } },
  },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:sea_s1_deep", x = -2300, z = 3700, label = "lq05.where" },
  flags = { "seen_shelf", "chute", "flats", "pinged", "seen_trench", "hatch_seen", "seen_tunnel", "siphon", "pool", "mere", "done", "snagged", "unsealed",
    "seen_dome", "airlock", "seen_ballast", "tank_a", "tank_b", "tank_c", "seen_spine", "lens1", "lens2", "lens3", "takeover", "seen_cage",
    "beat_ondra", "kyogre_ko", "resnag_done", "gone", "ondra_gone", "shake" },
  speakers = { rui = { name = "rui_name" }, ondra = { name = "ondra_name", npc = "lq05_ondra" } },
  steps = {
    { id = "drop", text = "step_drop", flag = "seen_shelf", where = { room = "plus:sea_s1_deep", x = -2300, z = 3700 } },
    { id = "chute", text = "step_chute", flag = "chute", where = { room = "plus:lq05_shelf", x = 66, z = -150 } },
    { id = "nerise", text = "step_nerise", flag = "beat_nerise", where = { room = "plus:lq05_shelf", x = 120, z = 120 } },
    { id = "flats", text = "step_flats", flag = "flats", where = { room = "plus:lq05_trench", x = -92, z = -184 } },
    { id = "corvo", text = "step_corvo", flag = "beat_corvo", where = { room = "plus:lq05_trench", x = 24, z = 150 } },
    { id = "tunnel", text = "step_tunnel", flag = "seen_tunnel", where = { room = "plus:lq05_trench", x = -190, z = 230 } },
    { id = "siphon", text = "step_siphon", flag = "siphon", where = { room = "plus:lq05_grotto", x = 60, z = 150 } },
    { id = "mere", text = "step_mere", flag = "mere", where = { room = "plus:lq05_grotto", x = -142, z = -226 } },
    { id = "hatch", text = "step_hatch", flag = "hatch_seen", where = { room = "plus:lq05_trench", x = 172, z = 280 } },
    { id = "dome", text = "step_dome", flag = "seen_dome", where = { room = "plus:lq05_trench", x = 172, z = 300 } },
    { id = "airlock", text = "step_airlock", flag = "airlock", where = { room = "plus:lq05_airlock", x = 0, z = 128 } },
    { id = "ballast", text = "step_ballast", flag = "seen_spine", where = { room = "plus:lq05_ballast", x = 90, z = 200 } },
    { id = "lenses", text = "step_lenses", flag = "lens2", where = { room = "plus:lq05_spine", x = 0, z = -232 } },
    { id = "takeover", text = "step_takeover", flag = "takeover", where = { room = "plus:lq05_cage", x = 0, z = 30 } },
    { id = "ondra", text = "step_ondra", flag = "beat_ondra", where = { room = "plus:lq05_cage", x = 0, z = -210 } },
    { id = "done", text = "step_done", flag = "done", where = { room = "plus:lq05_cage", x = 0, z = 150 } },
  },
  scripts = {
    -- THE KELP STEPS
    arrive_shelf = function(p)
      if p.flag("seen_shelf") then return end
      p.lock()
      -- SCENE: the first dive - low along the shelf, the kelp steps falling away toward the deep, then out over them
      local A, B = { yaw = 0, pitch = 14, dist = 70 }, { yaw = 0, pitch = 48, dist = 300 }
      p.camera(A); p.wait(0.6)
      ease(p, A, { yaw = 0, pitch = 30, dist = 200 }, 2.4, nil, { "t_kelp1", "t_kelp2", "man_pump" })
      p.speaker(nil)
      p.say("arrive_shelf")
      ease(p, { yaw = 0, pitch = 30, dist = 200 }, B, 2.0, nil, "man_pump")
      p.speaker("rui")
      p.say("rui_shelf")
      p.speaker(nil)
      ease(p, B, { yaw = 0, pitch = 40, dist = 160 }, 1.0, nil, false)
      p.cameraReset(); p.setVar("scene", 0)
      p.setFlag("seen_shelf")
      if p.quest() ~= "active" then p.setQuest("active") end
      p.unlock()
    end,
    -- the divers' air station (the Kelp Steps' shelf) / the wardens' cache (the Mere Pool): a full rest, so a fainted DIVE
    -- user never strands Wes in the deep (surfacing needs DIVE standing)
    first_aid = function(p)
      p.speaker(nil)
      if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end
    end,
    wheel_a = function(p) wheel(p, "a") end,
    wheel_b = function(p) wheel(p, "b") end,
    down_grove = function(p)
      if p.flag("chute") then return end
      p.setFlag("chute")
      p.speaker(nil)
      p.say("down_grove")
    end,
    -- THE BLACKWATER TRENCH
    arrive_trench = function(p)
      if p.flag("seen_trench") then return end
      p.lock()
      -- SCENE: the light gives out - the camera sinks behind Wes as the dark closes round the lead's glow
      local A = { yaw = 0, pitch = 55, dist = 260 }
      p.camera(A); p.wait(0.5)
      ease(p, A, { yaw = 20, pitch = 24, dist = 110 }, 2.6, nil, "player")
      p.speaker(nil)
      p.say("arrive_trench")
      local ld = lead(p)
      if (ld.tier or 0) >= 1 then p.say("dark_lead_light", { mon = ld.name })
      elseif ld.water then p.say("dark_lead_water", { mon = ld.name })
      else p.say("dark_lead_none", { mon = ld.name }) end
      p.speaker("rui")
      p.say("rui_trench")
      p.speaker(nil)
      ease(p, { yaw = 20, pitch = 24, dist = 110 }, { yaw = 0, pitch = 40, dist = 160 }, 1.0, nil, false)
      p.cameraReset(); p.setVar("scene", 0)
      p.setFlag("seen_trench")
      p.unlock()
    end,
    ping_a = function(p) ping(p, "a") end,
    ping_b = function(p) ping(p, "b") end,
    crossed_flats = function(p)
      if p.flag("flats") then return end
      p.setFlag("flats")
      p.speaker(nil)
      p.say("crossed_flats")
    end,
    hatch = function(p)
      if p.flag("hatch_seen") then p.speaker(nil); p.say(p.flag("lq05k.key") and "hatch_open" or "hatch_sealed"); return end
      p.lock()
      -- SCENE: the dome glimpsed - the camera comes down over the hatch's port, the red lights ringing far below
      local A = { yaw = 0, pitch = 40, dist = 160 }
      p.camera(A)
      ease(p, A, { yaw = 0, pitch = 48, dist = 170 }, 2.2, nil, { "lq05_hatch_look", { x = 150, y = 6, z = 286 }, { x = 194, y = 6, z = 286 } }) -- scenes2: the hatch's terminal between its two red lamps, lit by the scene light (was a top-down on bare floor, near-black)
      sound(p, 0x47)
      p.speaker(nil)
      p.say("hatch_sealed")
      p.setFlag("hatch_seen")
      ease(p, { yaw = -25, pitch = 72, dist = 70 }, { yaw = 0, pitch = 30, dist = 120 }, 1.6, nil, { "player", "rui" }) -- scenes2: Rui's line on Wes and Rui, lit (the field camera's dark had only Wes's small light; p.cameraReset below ends the scene)
      p.speaker("rui")
      p.say("rui_hatch")
      p.speaker(nil)
      p.cameraReset(); p.setVar("scene", 0)
      p.unlock()
    end,
    -- THE MERE TUNNEL
    arrive_tunnel = function(p)
      if p.flag("seen_tunnel") then return end
      p.setFlag("seen_tunnel")
      p.speaker(nil)
      p.say("arrive_tunnel")
    end,
    siphon_done = function(p)
      if p.flag("siphon") then return end
      p.setFlag("siphon")
      p.speaker(nil)
      p.say("siphon_done")
    end,
    pool_seen = function(p)
      if p.flag("pool") then return end
      p.setFlag("pool")
      p.speaker(nil)
      p.say("pool_seen")
    end,
    -- HOLLOWMERE (first time on its quay)
    arrive_mere = function(p)
      if p.flag("mere") then return end
      -- SCENE: HOLLOWMERE REVEALED (shots, not an orbit): the dark water Wes came up in -> the whole crater from high over
      -- the mere (the ring, the terraced town, the island) -> the west terraces -> the TIDE SHRINE on its island
      sceneIn(p)
      sound(p, 0x3CA)
      cam(p, { 0, 34, 340 }, { 0, 4, 230 }, 0)
      p.wait(0.8)
      cam(p, { 0, 300, 440 }, { 0, 30, -160 }, 4.0)
      p.speaker(nil)
      p.say("arrive_mere")
      cam(p, { -250, 170, 140 }, { -120, 30, -200 }, 3.2)
      cam(p, { 90, 70, 10 }, { 0, 34, -112 }, 3.0)
      p.speaker("rui")
      p.say("rui_mere")
      p.speaker(nil)
      sceneOut(p)
      p.setFlag("mere")
    end,
    -- ======================= KYOGRE round 2: THE PRESSURE DOME =======================
    arrive_dome = function(p)
      if p.flag("seen_dome") then return end
      -- SCENE: THE DOME - the outer lock from above the hatch's ladder, then across the arms to the pump core
      sound(p, 0x47)
      -- kyogre3: SceneCam shots on subjects (round 2's eye at the hatch's ladder was cramped against the lock's wall)
      if p.scenePlay then
        p.scenePlay("seen_dome", {
          { on = { "lq05_lock_console", "player" }, frame = "two", from = 0, say = "arrive_dome" },
          { on = "a_core", frame = "medium", from = 0, elev = 38, secs = 0, hold = 3.0 }, -- smallbugs: a cut (the flight there went through the dome's roof)
          { on = "player", frame = "two", with = "rui", secs = 0, who = "rui", say = "rui_dome" },
        })
        return
      end
      sceneIn(p)
      cam(p, { 0, 70, 236 }, { 0, 10, 150 }, 0)
      p.wait(0.6)
      cam(p, { 6, 84, 178 }, { -84, 8, 100 }, 3.0)
      p.speaker(nil); p.say("arrive_dome")
      p.speaker("rui"); p.say("rui_dome"); p.speaker(nil)
      sceneOut(p)
      p.setFlag("seen_dome")
    end,
    -- THE AIRLOCK: cycle it (the arms open; the way back is never shut)
    cycle_lock = function(p)
      p.speaker(nil)
      if p.flag("airlock") then p.say("lock_done"); return end
      p.say("lock_look")
      if not p.yesno("lock_ask") then return end
      p.lock()
      sound(p, 0x47)
      p.setVar("shake", 0.6); p.wait(1.2); p.setVar("shake", 0)
      p.say("lock_drain")
      p.setFlag("airlock")
      p.unlock()
    end,
    -- THE BALLAST HALL
    arrive_ballast = function(p)
      if p.flag("seen_ballast") then return end
      p.setFlag("seen_ballast")
      -- the tanks as the crew left them: A dry, B and C flooded (lift 1 dead, the hatch sealed)
      if not p.var("dry") then p.setVar("dry", "a"); p.setFlag("tank_a", false); p.setFlag("tank_b"); p.setFlag("tank_c") end
      p.speaker(nil); p.say("arrive_ballast")
    end,
    pump_ab = function(p) pump(p, "a", "b") end,
    pump_bc = function(p) pump(p, "b", "c") end,
    pump_ca = function(p) pump(p, "c", "a") end,
    lens1 = function(p) lens(p, "lens1", false) end,
    -- THE PUMP SPINE
    arrive_spine = function(p)
      if p.flag("seen_spine") then return end
      p.setFlag("seen_spine")
      p.speaker(nil); p.say("arrive_spine")
      local ld = lead(p)
      if (ld.tier or 0) < 1 and not ld.water then p.say("spine_dark") end
    end,
    sping1 = function(p) ping(p, "s1") end,
    sping2 = function(p) ping(p, "s2") end,
    sping3 = function(p) ping(p, "s3") end,
    lens2 = function(p) lens(p, "lens2", false) end,
    -- THE CAGE HALL: SCENE - THE CAPTIVE REVEALED (KYOGRE in the pressure cage), ONDRA's first words
    arrive_cage = function(p)
      if p.flag("seen_cage") then return end
      -- SCENE: THE CAPTIVE REVEALED - KYOGRE in the pressure cage, then CAPTAIN ONDRA on the gallery above it
      sceneIn(p)
      cam(p, { 0, 110, 200 }, { 0, 24, -60 }, 0) -- cpcanim5 (was 0, 10, -46)
      p.wait(0.4)
      cam(p, { 104, 84, 128 }, { -6, 32, -64 }, 3.0) -- cpcanim5: the whole of KYOGRE in its cage (70, 60, 50 stood against its flank)
      sound(p, 0x47)
      p.speaker(nil); p.say("arrive_cage")
      cam(p, { 30, 70, -100 }, { 0, 34, -210 }, 2.2)
      p.speaker("ondra"); p.say("ondra_first")
      cam(p, { 0, 60, 290 }, { 0, 30, 220 }, 1.2)
      p.speaker("rui"); p.say("rui_cage"); p.speaker(nil)
      sceneOut(p)
      p.setFlag("seen_cage")
    end,
    -- THE CROWN (the third lens): RADIANT only - SCENE: THE TAKEOVER (every line in the dome turns gold, the squeeze stops)
    lens3 = function(p)
      p.speaker(nil)
      if p.flag("lens3") then p.say("lens_done"); return end
      p.say("crown_lens_look")
      if not (p.flag("lens1") and p.flag("lens2")) then p.say("crown_lens_first"); return end
      local tier, name = p.oceanLight()
      if (tier or 0) < 2 then p.say(((tier or 0) >= 1) and "crown_lens_light_only" or "lens_cold"); return end
      if not p.yesno("crown_lens_ask", { mon = name }) then return end
      -- SCENE: THE TAKEOVER - the crown over the cage burns gold, then the whole dome's lines from high over the ring
      sceneIn(p)
      -- kyogre3: the burn framed on the crown (the lens's trigger, lit by the glow) - round 2's eye under the crown was dark
      if p.shot then p.shot({ on = { x = 0, y = 90, z = -46 }, frame = "wide", from = 90, elev = 20, secs = 0.8 }) else cam(p, { 40, 40, 40 }, { 0, 100, -46 }, 0.8) end
      p.say("crown_lens_burn", { mon = name })
      sound(p, 0x3CA)
      p.sceneShake(2.0, 1.0); p.wait(1.0)
      p.setFlag("lens3"); p.setFlag("takeover")
      if p.shot then p.shot({ on = { x = 0, y = 60, z = -46 }, frame = "wide", from = 340, secs = 2.8 }) else cam(p, { -140, 200, 110 }, { 0, 30, -40 }, 2.8) end -- kyogre3: on the crown (the old eye stood outside the hall: black)
      p.say("takeover_done")
      if p.shot then p.shot({ on = "lq05_ondra", frame = "medium", from = 10, secs = 1.4 }) else cam(p, { 30, 70, -100 }, { 0, 34, -210 }, 1.4) end
      p.speaker("ondra"); p.say("ondra_takeover")
      p.speaker("rui"); p.say("rui_takeover"); p.speaker(nil)
      sceneOut(p)
    end,
    -- CAPTAIN ONDRA: her line, the battle (Shadow KYOGRE; the dome floods at half), the outcome, THE ESCAPE
    talk_ondra = function(p)
      p.speaker("ondra")
      if p.flag("beat_ondra") then p.say("ondra_after"); return end
      if not p.flag("takeover") then p.say("ondra_wait"); return end
      sceneIn(p)
      cam(p, { 0, 50, -140 }, { 0, 34, -210 }, 1.2)
      p.say("ondra_intro")
      sceneOut(p)
      local r = p.trainer(p.flag("shadow.snag_sh29") and "ondra2" or "ondra")
      if p.flag("shadow.snag_sh29") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_ondra")
      p.speaker("ondra")
      if p.flag("shadow.snag_sh29") then p.setFlag("snagged"); p.say("ondra_snagged")
      else p.setFlag("kyogre_ko"); p.say("ondra_ko") end
      -- SCENE: THE ESCAPE - ONDRA backs to the dome's emergency lift and rides it up into the dark water
      sceneIn(p)
      cam(p, { 40, 70, -120 }, { 30, 30, -210 }, 1.0)
      p.say("ondra_escape")
      p.sceneCam({ on = { "lq05_ondra", { x = 120, y = 12, z = -236 } }, frame = "two", from = 30, secs = 1.0 }); p.wait(1.05) -- scenes2: ONDRA and the lift she runs for (the old target was the dome wall 30 u up)
      p.walk("lq05_ondra", 120, -236)
      sound(p, 0x47)
      p.sceneShake(1.0, 0.6); p.wait(0.6)
      p.setFlag("ondra_gone")
      p.speaker(nil); p.say("ondra_gone_line")
      cam(p, { 0, 70, -80 }, { 0, 20, -160 }, 1.0)
      p.speaker("rui"); p.say("rui_ondra"); p.speaker(nil)
      sceneOut(p)
    end,
    -- THE CROWN after ONDRA: a knocked-out KYOGRE clamped back (3.7: once more), or THE SEALED HEART (7.7 / R6: 3 RADIANT)
    crown = function(p)
      p.speaker(nil)
      if p.flag("kyogre_ko") and not p.flag("resnag_done") then
        p.say("crown_reclamped")
        if not p.yesno("crown_fight") then return end
        local r = p.trainer("cageguard")
        if r ~= "won" then return end
        p.setFlag("resnag_done")
        if p.flag("shadow.snag_sh29") then p.setFlag("snagged"); p.say("crown_snagged")
        else p.setFlag("gone"); p.say("crown_lost") end
        return
      end
      if not p.flag("snagged") then p.say("crown_empty"); return end
      local st = p.oceanHeart()
      if st.state == "unsealed" or p.flag("unsealed") then p.say("heart_open"); return end
      if st.state == "away" then p.say("heart_away"); return end
      p.say("heart_look", { need = st.need, have = st.have })
      if st.have < st.need then p.say("heart_short", { n = st.need - st.have }); return end
      if not p.yesno("heart_ask") then return end
      -- SCENE: THE SEALED HEART - three RADIANT lights meet over the cage; the seal breaks
      sceneIn(p)
      cam(p, { 50, 50, 40 }, { 0, 14, -46 }, 1.2)
      p.say("heart_ritual")
      local ok = p.oceanUnseal()
      sound(p, 0x3CA)
      p.sceneShake(1.2, 0.8); p.wait(0.8)
      if ok then p.setFlag("unsealed"); p.say("heart_unsealed") else p.say("heart_short", { n = 1 }) end
      sceneOut(p)
    end,
    -- THE END BEAT (the chapter's ending): the tides move again; ISOLA's word by the dome's radio; rewards; LQ05 DONE
    end_beat = function(p)
      if p.flag("done") or not p.flag("beat_ondra") then return end
      -- SCENE: THE TIDES MOVE - KYOGRE's cage open and still under the gold lines, the camera rising over the whole dome
      sceneIn(p)
      cam(p, { 60, 50, 60 }, { 0, 10, -46 }, 0)
      cam(p, { 0, 360, 260 }, { 0, 0, -40 }, 3.2)
      sound(p, 0x3CA)
      p.speaker(nil); p.say("tides_move")
      p.speaker("rui"); p.say("rui_end"); p.speaker(nil)
      sceneOut(p)
      p.giveItem(110, 2)  -- NUGGET x2
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(106, 3)  -- PEARL x3 (the wardens' thanks)
      p.say("end_reward")
      if not p.flag("snagged") then p.say("end_no_kyogre") end
      p.setFlag("done")
      p.setQuest("done")
      p.say("lq05_done")
    end,
  },
}
