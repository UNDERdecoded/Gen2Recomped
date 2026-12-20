-- COLOSSEUM+ GROUDON round 1 (the LIGHT agent line): LQ04 "The Dry Season" - GROUDON's legendary quest, chapter E4
-- (COLOSSEUM_PLUS.md 3.5 E4, 8 LQ04, 22). User request (2026-12-18): "Groudon should be deep in a lava cavern ... with
-- captivity by the enemy, a difficult lab takeover, unique difficult puzzles and landscapes".
-- Dr. KESSIT (the remnant engineer of E4; the Cipher remnant, the Collector's people) has bolted a shaft into the throat of
-- CINDERSTEP's volcano. Far below, in a MAGMA LAB built into a deep lava cavern, his containment rig drains a sleeping
-- GROUDON's heat into Shadow conversion: the wells of Orre drop as the land's heat is pulled down. Wes goes DOWN through
-- the cavern's zones and TAKES THE LAB OVER - the takeover needs LIGHT / RADIANT POKeMON (LightRules' tiers, read only).
-- Gate: the key quest lq04k "The Furnace Key" (the credits + E2 done -> GEOLOGIST HALE -> the FURNACE KEY, LegendKeys row
-- 0x7E34). Round 1 builds the descent and the lab's first room:
--   * THE CINDER RIFT (plus:lq04_rift): the cage lift, the switchback down past the magma falls, SLAG HAND OREN (+ Shadow
--     RHYDON), the CRUST RIVER - plates of cooling crust that harden and melt in turn (PUZZLE 1: timing; a melting plate
--     drops Wes back to the rock, never a soft-lock);
--   * THE SLUICE GALLERY (plus:lq04_sluices): one magma flow, three channels, three sluice gates - send the flow AHEAD of
--     you, then PAST you (PUZZLE 2: exactly one channel is ever hot, so every island keeps a cool side); SLUICE HAND MERA;
--   * THE OBSIDIAN HALL (plus:lq04_glass): the HEAT METER (PUZZLE 3) - it fills on hot ground and drains in the cold seeps;
--     the last stretch is longer than a plain lead can stand: a LIGHT lead (x0.6), RADIANT (x0.45), a WATER type (x0.55) or
--     both (x0.4) carries Wes through; LIEUTENANT VARGA (+ Shadow MAGCARGO, sh26; was SLUGMA - the disc's own Shadow, roster r1);
--   * THE MAGMA LAB - HEAT INTAKE (plus:lq04_lab): HEAT TECH SOLL, the PRESSURE VALVES (PUZZLE 4: vent the fullest line
--     first; a vent spills into the next line - a blowback resets them; all three vented sink the moat's magma into a walkable
--     crust), the HEAT RELAY (the TAKEOVER's first step: a LIGHT POKeMON turns the drain's violet pipes gold), LIEUTENANT
--     BRISK (+ Shadow TORKOAL, sh25), the inner BULKHEAD - barred from KESSIT's side (round 2 continues there).
-- Round 2 (designed, COLOSSEUM_PLUS.md 22.8): the containment hall (GROUDON in the magma under the rig), the collapsing
-- bridge chase, the converter core (RADIANT), the third lieutenant, KESSIT (Shadow GROUDON Lv 65, Drought, phases), the
-- final takeover, the sealed heart (R6: 3 RADIANT) and light.sealed_groudon for E9.
-- CUTSCENES (user 2026-12-18: in-engine scenes at the beats that deserve them, in the style of the game's field scenes):
-- the scene lock holds input, A advances the lines, the camera eases between framings round Wes (p.camera: the field
-- camera's yaw / pitch (deg) / distance - it only orbits Wes, so it never enters the rock) and comes back to the room's
-- own framing at the end; each scene runs once (its flag), so none can be replayed into a soft-lock.
local function ease(p, a, b, secs, on)
  if p.var("scene") ~= 1 then p.setVar("scene", 1); p.wait(0.05) end
  if p.easeShot and p.easeShot(a, b, secs, on) then return end -- scenes1: a SUBJECT shot (plus/scene/SceneCam: `on` = what the line is about, false = back to the field camera), no orbit round Wes
  local steps = math.max(8, math.floor(secs * 24))
  for i = 1, steps do
    local t = i / steps
    t = t * t * (3 - 2 * t)
    p.camera({ yaw = a.yaw + (b.yaw - a.yaw) * t, pitch = a.pitch + (b.pitch - a.pitch) * t, dist = a.dist + (b.dist - a.dist) * t })
    p.wait(secs / steps)
  end
end
local CAM = { yaw = 0, pitch = 42, dist = 240 } -- (about the rooms' own framing: look.cam 0.74-0.8 rad, 240 u)
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function shake(p, amt, secs) p.setVar("shake", amt); p.wait(secs or 0.6); p.setVar("shake", 0) end
-- a sluice gate's wheel: var 0 = OPEN (the magma turns into that channel), 1 = SHUT (it runs on down the head channel)
local function gate(p, n)
  p.speaker(nil)
  local key = "g" .. n
  local v = p.var(key) or 0
  p.say("gate_look_" .. n)
  p.say(v == 0 and "gate_is_open" or "gate_is_shut")
  if not p.yesno("gate_ask") then return end
  v = 1 - v
  p.setVar(key, v)
  p.say(v == 1 and "gate_turned_shut" or "gate_turned_open")
  p.wait(0.6)
  local flow = p.lavaFlow and p.lavaFlow() or nil
  if flow == "n" then p.say("flow_n") elseif flow == "m" then p.say("flow_m") elseif flow == "s" then p.say("flow_s") else p.say("flow_drain") end
  p.say("flow_cool")
end
-- a heat-drain valve (A / B / C): the readings, then open it -> ok / blowback / done
local VALVE_SPOT = { A = { -110, -6 }, B = { -50, -6 }, C = { 10, -6 } }
local function valve(p, line)
  p.speaker(nil)
  if p.flag("vented") then p.say("vented_look"); return end
  local a, b, c, open = p.lavaGauges()
  if open and open[line] then p.say("valve_open_now", { line = line }); p.say("valve_look", { line = line, a = a, b = b, c = c }); return end
  p.say("valve_look", { line = line, a = a, b = b, c = c })
  if not p.yesno("valve_ask", { line = line }) then return end
  local res, a2, b2, c2 = p.lavaValve(line)
  if res == "blowback" then
    p.lock()
    local n = p.lavaBurn(0.08)
    local sp = VALVE_SPOT[line]
    p.lavaPlace(sp[1], sp[2] + 34, 180)
    p.say("valve_blowback", { n = n })
    p.speaker("rui")
    p.say("rui_blowback")
    p.speaker(nil)
    p.setVar("blowbacks", (p.var("blowbacks") or 0) + 1)
    p.unlock()
    return
  end
  if res == "done" then
    p.setFlag("vented")
    p.say("vented")
    return
  end
  p.say("valve_ok", { line = line, a = a2, b = b2, c = c2 })
end
return {
  kind = "quest",
  id = "lq04",
  title = "The Dry Season",
  type = "main",
  chapter = "E4",
  legend = "LQ04",
  offer = { flag = "lq04k.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "plus:cinder_core", x = -24, z = -242, label = "lq04.where" },
  -- the area KEY (plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys): the shaft hatch opens only with the FURNACE KEY from
  -- lq04k. `keep` = the migration rule (a save already below keeps access).
  legendKey = {
    item = "furnace_key", row = 0x7E34, quest = "lq04k",
    keep = { "lq04.asked", "lq04.crossed", "lq04.sluiced", "lq04.done" },
    locks = { { room = "plus:cinder_core", door = "lq04_hatch" } },
  },
  flags = { "asked", "crossed", "sluiced", "seen_gallery", "seen_glass", "glass", "seen_lab", "vented", "relay", "bulkhead_seen",
    "first_aid", "done", "snagged", "unsealed", "shake",
    -- groudon2
    "seen_rig", "seen_span", "span_crossed", "seen_core", "core_done", "beat_ashe", "beat_kessit", "kessit_gone", "groudon_ko",
    "resnag_done", "gone", "takeover", "hale_left" },
  speakers = { rui = { name = "rui_name" }, kessit = { name = "kessit_name", npc = "lq04_kessit" }, hale = { name = "hale_name", npc = "lq04_hale2" } },
  steps = {
    { id = "arrive", text = "step_arrive", flag = "asked", where = { room = "plus:cinder_core", x = -24, z = -242 } },
    { id = "crust", text = "step_crust", flag = "crossed", where = { room = "plus:lq04_rift", x = 0, z = 120 } },
    { id = "sluice", text = "step_sluice", flag = "sluiced", where = { room = "plus:lq04_sluices", x = 0, z = -60 } },
    { id = "glass", text = "step_glass", flag = "glass", where = { room = "plus:lq04_glass", x = 0, z = 0 } },
    { id = "varga", text = "step_varga", flag = "beat_varga", where = { room = "plus:lq04_glass", x = 40, z = -60 } },
    { id = "vent", text = "step_vent", flag = "vented", where = { room = "plus:lq04_lab", x = -50, z = -6 } },
    { id = "brisk", text = "step_brisk", flag = "beat_brisk", where = { room = "plus:lq04_lab", x = -20, z = -172 } },
    { id = "relay", text = "step_relay", flag = "relay", where = { room = "plus:lq04_lab", x = 110, z = -170 } },
    { id = "bulkhead", text = "step_bulkhead", flag = "bulkhead_seen", where = { room = "plus:lq04_lab", x = 0, z = -236 } },
    -- groudon2 (COLOSSEUM_PLUS.md 26.5)
    { id = "rig", text = "step_rig", flag = "seen_rig", where = { room = "plus:lq04_rig", x = 0, z = 190 } },
    { id = "span", text = "step_span", flag = "span_crossed", where = { room = "plus:lq04_span", x = 0, z = -246 } },
    { id = "ashe", text = "step_ashe", flag = "beat_ashe", where = { room = "plus:lq04_core", x = 40, z = 110 } },
    { id = "core", text = "step_core", flag = "core_done", where = { room = "plus:lq04_core", x = 0, z = 70 } },
    { id = "kessit", text = "step_kessit", flag = "beat_kessit", where = { room = "plus:lq04_rig", x = 0, z = -210 } },
    { id = "takeover", text = "step_takeover", flag = "takeover", where = { room = "plus:lq04_rig", x = -60, z = -250 } },
    { id = "hale", text = "step_hale", flag = "done", where = { room = "plus:lq04_rig", x = 40, z = -214 } },
  },
  scripts = {
    -- THE CINDER RIFT
    -- SCENE 1 - THE DESCENT / THE FIRST LAVA VISTA: the cage lift lands; the camera rises off the ledge and pulls far back
    -- over the falls and the crust river, holds while the cavern is told, and comes down again to Wes
    arrive = function(p)
      if p.flag("asked") then return end
      p.lock()
      p.setFlag("asked")
      p.setQuest("active")
      sound(p, 0x44)
      shake(p, 1.2, 0.5)
      ease(p, CAM, { yaw = 0, pitch = 30, dist = 300 }, 1.2, { "player", "lift_tower" })
      ease(p, { yaw = 0, pitch = 30, dist = 300 }, { yaw = 0, pitch = 38, dist = 520 }, 2.6, { "tier_spire_w", "bank_spire_e", "far_vent" })
      p.speaker(nil)
      p.say("arrive_first")
      ease(p, { yaw = 0, pitch = 38, dist = 520 }, { yaw = 18, pitch = 26, dist = 380 }, 2.0, { "player", "rui" })
      p.speaker("rui")
      p.say("rui_arrive")
      p.speaker(nil)
      ease(p, { yaw = 18, pitch = 26, dist = 380 }, CAM, 1.6, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
    end,
    first_aid = function(p)
      p.speaker(nil)
      if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end
    end,
    crossed = function(p)
      if p.flag("crossed") then return end
      p.setFlag("crossed")
      p.speaker(nil)
      p.say("crossed")
    end,
    -- THE SLUICE GALLERY
    gallery = function(p)
      if p.flag("seen_gallery") then return end
      p.setFlag("seen_gallery")
      p.speaker(nil)
      p.say("gallery_first")
      p.speaker("rui")
      p.say("rui_sluice")
    end,
    gate1 = function(p) return gate(p, 1) end,
    gate2 = function(p) return gate(p, 2) end,
    gate3 = function(p) return gate(p, 3) end,
    sluiced = function(p)
      if p.flag("sluiced") then return end
      p.setFlag("sluiced")
      p.speaker(nil)
      p.say("sluiced")
    end,
    -- THE OBSIDIAN HALL
    glass_in = function(p)
      if p.flag("seen_glass") then return end
      p.setFlag("seen_glass")
      p.speaker(nil)
      p.say("glass_first")
      local ld = p.lavaLead and p.lavaLead() or { mult = 1, name = "POKeMON" }
      p.speaker("rui")
      if (ld.mult or 1) < 1 then p.say("glass_lead", { mon = ld.name }) else p.say("glass_plain") end
      p.speaker(nil)
    end,
    glass_out = function(p)
      if p.flag("glass") then return end
      p.setFlag("glass")
      p.speaker(nil)
      p.say("glass_done")
    end,
    -- THE MAGMA LAB
    -- SCENE 2 - THE MAGMA LAB: the camera climbs north over the intake to the violet conduits, the moat and the bulkhead
    lab = function(p)
      if p.flag("seen_lab") then return end
      p.setFlag("seen_lab")
      p.lock()
      ease(p, CAM, { yaw = 0, pitch = 24, dist = 460 }, 2.8, { "bulkheads:1", "n_machine", "n_gen" })
      p.speaker(nil)
      p.say("lab_first")
      sound(p, 0x41)
      ease(p, { yaw = 0, pitch = 24, dist = 460 }, { yaw = 14, pitch = 34, dist = 300 }, 1.6, "relay_cage")
      p.speaker("rui")
      p.say("rui_lab")
      p.speaker(nil)
      ease(p, { yaw = 14, pitch = 34, dist = 300 }, CAM, 1.4, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
    end,
    valve_a = function(p) return valve(p, "A") end,
    valve_b = function(p) return valve(p, "B") end,
    valve_c = function(p) return valve(p, "C") end,
    -- the HEAT RELAY: the takeover's first step - a LIGHT POKeMON (tier >= 1, standing)
    relay = function(p)
      p.speaker(nil)
      if p.flag("relay") then p.say("relay_lit"); return end
      p.say("relay_look")
      local tier, name = p.lavaLight()
      if (tier or 0) < 1 then p.say("relay_cold"); return end
      if not p.yesno("relay_ask", { mon = name }) then return end
      -- SCENE 3 - THE TAKEOVER (its first step): the camera pulls back over the deck as the light runs into the coil and
      -- the violet breaks to gold along every conduit (LavaLook eases them), the deck shudders
      p.lock()
      ease(p, CAM, { yaw = -10, pitch = 30, dist = 300 }, 1.0, "relay_cage")
      p.setFlag("relay")
      sound(p, 0x3CA)
      shake(p, 1.6, 0.8)
      ease(p, { yaw = -10, pitch = 30, dist = 300 }, { yaw = -24, pitch = 36, dist = 460 }, 2.4, { "relay_cage", "n_machine", "n_gen", "bulkheads:1" })
      p.say("relay_done", { mon = name })
      ease(p, { yaw = -24, pitch = 36, dist = 460 }, CAM, 1.4, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
    end,
    bulkhead = function(p)
      p.speaker(nil)
      p.say("bulkhead_look")
      if not (p.flag("vented") and p.flag("relay") and p.flag("beat_brisk")) then p.say("bulkhead_wait"); return end
      -- SCENE 4 - THE ROUND'S END BEAT: the wheel gives a hand's width, the bulkhead booms, something enormous breathes
      p.lock()
      ease(p, CAM, { yaw = 0, pitch = 16, dist = 200 }, 1.2, "bulkheads:1")
      sound(p, 0x44)
      shake(p, 2.4, 1.0)
      p.say("bulkhead_jammed")
      ease(p, { yaw = 0, pitch = 16, dist = 200 }, CAM, 1.2, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
      p.setFlag("bulkhead_seen")
      p.say("bulkhead_rolls") -- groudon2: the wheel gives - the door rolls aside (lava.bulkheads `open`)
    end,
    -- ================= groudon2: THE CONTAINMENT HALL, THE SPAN, THE CONVERTER CORE, KESSIT =================
    -- SCENE 5 - THE CAPTIVE REVEAL: the camera climbs off the gallery over the pool to GROUDON sunk in the magma under the rig's
    -- crown; KESSIT on the north deck; back to Wes
    rig = function(p)
      if p.flag("seen_rig") then return end
      p.setFlag("seen_rig")
      p.lock()
      ease(p, CAM, { yaw = 0, pitch = 22, dist = 420 }, 2.6, { "groudon", "lq04_kessit" })
      p.speaker(nil)
      p.say("rig_first")
      sound(p, 0x44)
      shake(p, 0.9, 0.7)
      ease(p, { yaw = 0, pitch = 22, dist = 420 }, { yaw = -8, pitch = 30, dist = 340 }, 1.6, "groudon")
      p.say("rig_groudon")
      p.speaker("kessit")
      p.say("kessit_reveal")
      p.speaker("rui")
      p.say("rui_rig")
      p.speaker(nil)
      ease(p, { yaw = -8, pitch = 30, dist = 340 }, CAM, 1.6, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
    end,
    rig_notice = function(p) p.speaker(nil); p.say("rig_notice") end,
    span_shut = function(p) p.speaker(nil); p.say("span_gone") end,
    -- SCENE 6 - THE SPAN: the camera looks out over the catwalk; the crew cuts its hangers - RUN
    span = function(p)
      if p.flag("seen_span") then return end
      p.lock()
      ease(p, CAM, { yaw = 0, pitch = 30, dist = 420 }, 2.2, { "n_post_w", "n_post_e", "s_lantern" })
      p.speaker(nil)
      p.say("span_first")
      sound(p, 0x44)
      shake(p, 2.0, 0.9)
      p.say("span_cut")
      p.speaker("rui")
      p.say("rui_span")
      p.speaker(nil)
      ease(p, { yaw = 0, pitch = 30, dist = 420 }, CAM, 1.0, false)
      p.camera()
      p.setVar("scene", 0)
      p.setFlag("seen_span")
      p.unlock()
    end,
    -- SCENE 7 - THE CONVERTER CORE: the camera rises up the violet coil
    core_in = function(p)
      if p.flag("seen_core") then return end
      p.setFlag("seen_core")
      p.lock()
      ease(p, CAM, { yaw = 0, pitch = 58, dist = 380 }, 2.4, "coils:1")
      p.speaker(nil)
      p.say("core_first")
      ease(p, { yaw = 0, pitch = 58, dist = 380 }, CAM, 1.4, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
    end,
    -- THE TAKEOVER, step 2: a RADIANT POKeMON standing burns the Shadow coil out (LightRules.tier >= 2, read only)
    core_console = function(p)
      p.speaker(nil)
      if p.flag("core_done") then p.say("core_burnt"); return end
      p.say("core_look")
      if not p.flag("beat_ashe") then p.say("core_guarded"); return end
      local tier, name = p.lavaLight()
      if (tier or 0) < 2 then p.say(((tier or 0) >= 1) and "core_light_only" or "core_cold"); return end
      if not p.yesno("core_ask", { mon = name }) then return end
      -- SCENE 8 - THE TAKEOVER (step 2): the coil's bands break from violet to gold, bottom to top; the shaft shakes
      p.lock()
      ease(p, CAM, { yaw = 0, pitch = 20, dist = 260 }, 1.0, "coils:1")
      p.say("core_burn", { mon = name })
      p.setFlag("core_done")
      sound(p, 0x3CA)
      shake(p, 2.2, 1.0)
      ease(p, { yaw = 0, pitch = 20, dist = 260 }, { yaw = 14, pitch = 34, dist = 420 }, 2.4, { "coils:1", "console_post" })
      p.say("core_done")
      ease(p, { yaw = 14, pitch = 34, dist = 420 }, CAM, 1.4, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
    end,
    -- KESSIT on the north deck: his line, the battle (Shadow GROUDON, the rig's vent at half), the outcome, THE ESCAPE
    talk_kessit = function(p)
      p.speaker("kessit")
      if p.flag("beat_kessit") then p.say("kessit_after"); return end
      if not p.flag("core_done") then p.say("kessit_wait"); return end
      p.lock()
      ease(p, CAM, { yaw = 0, pitch = 18, dist = 190 }, 1.2, "lq04_kessit")
      p.say("kessit_intro")
      ease(p, { yaw = 0, pitch = 18, dist = 190 }, CAM, 0.8, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
      local r = p.trainer(p.flag("shadow.snag_sh27") and "kessit2" or "kessit")
      if p.flag("shadow.snag_sh27") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_kessit")
      p.speaker("kessit")
      if p.flag("shadow.snag_sh27") then p.setFlag("snagged"); p.say("kessit_snagged")
      else p.setFlag("groudon_ko"); p.say("kessit_ko") end
      -- SCENE 9 - THE ESCAPE: KESSIT backs to the cage lift and rides it up into the dark
      p.lock()
      ease(p, CAM, { yaw = 18, pitch = 26, dist = 300 }, 1.0, { "lq04_kessit", "lift_tower" })
      p.say("kessit_escape")
      p.walk("lq04_kessit", 80, -284)
      sound(p, 0x44)
      shake(p, 1.0, 0.6)
      p.setFlag("kessit_gone")
      p.speaker(nil)
      p.say("kessit_gone")
      p.speaker("rui")
      p.say("rui_kessit")
      p.speaker(nil)
      ease(p, { yaw = 18, pitch = 26, dist = 300 }, CAM, 1.2, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
    end,
    -- THE CROWN (the pool's north edge): a knocked-out GROUDON clamped back (3.7: once more, the rig's guard system), or
    -- THE SEALED HEART (7.7 / R6): 3 RADIANT POKeMON standing open it - LightRules.radiantsNeeded; light.sealed_groudon
    crown = function(p)
      p.speaker(nil)
      if p.flag("groudon_ko") and not p.flag("resnag_done") then
        p.say("crown_reclamped")
        if not p.yesno("crown_fight") then return end
        local r = p.trainer("rigguard")
        if r ~= "won" then return end
        p.setFlag("resnag_done")
        if p.flag("shadow.snag_sh27") then p.setFlag("snagged"); p.say("crown_snagged")
        else p.setFlag("gone"); p.say("crown_lost") end
        return
      end
      if not p.flag("snagged") then p.say(p.flag("beat_kessit") and "crown_empty" or "crown_look"); return end
      local st = p.lavaHeart()
      if st.state == "unsealed" or p.flag("unsealed") then p.say("heart_open"); return end
      if st.state == "away" then p.say("heart_away"); return end
      p.say("heart_look", { need = st.need, have = st.have })
      if st.have < st.need then p.say("heart_short", { n = st.need - st.have }); return end
      if not p.yesno("heart_ask") then return end
      -- SCENE 10 - THE SEALED HEART: the three RADIANT POKeMON's light meets over the crown; the seal breaks
      p.lock()
      ease(p, CAM, { yaw = 0, pitch = 24, dist = 260 }, 1.2, { "groudon", "lq04_crown" })
      p.say("heart_ritual")
      local ok = p.lavaUnseal()
      sound(p, 0x3CA)
      shake(p, 1.2, 0.8)
      if ok then p.setFlag("unsealed"); p.say("heart_unsealed") else p.say("heart_short", { n = 1 }) end
      ease(p, { yaw = 0, pitch = 24, dist = 260 }, CAM, 1.2, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
    end,
    -- THE FULL TAKEOVER (step 3): the rig console; a LIGHT POKeMON standing turns the whole drain - every conduit gold, the
    -- pumps run backward, the heat goes home to the land
    console = function(p)
      p.speaker(nil)
      if p.flag("takeover") then p.say("console_done"); return end
      p.say("console_look")
      if not p.flag("beat_kessit") then p.say("console_locked"); return end
      local tier, name = p.lavaLight()
      if (tier or 0) < 1 then p.say("relay_cold"); return end
      if not p.yesno("console_ask", { mon = name }) then return end
      -- SCENE 11 - THE FULL TAKEOVER: the camera pulls up over the pool as every conduit runs gold and the pumps reverse
      p.lock()
      ease(p, CAM, { yaw = 0, pitch = 26, dist = 300 }, 1.0, "rig_term")
      p.setFlag("takeover")
      sound(p, 0x3CA)
      shake(p, 2.0, 1.0)
      ease(p, { yaw = 0, pitch = 26, dist = 300 }, { yaw = -12, pitch = 34, dist = 480 }, 2.8, { "rigs:1", "pumps:1", "pumps:2", "pumps:3" })
      p.say("takeover_done", { mon = name })
      p.speaker("rui")
      p.say("rui_takeover")
      p.speaker(nil)
      ease(p, { yaw = -12, pitch = 34, dist = 480 }, CAM, 1.4, false)
      p.camera()
      p.setVar("scene", 0)
      p.unlock()
    end,
    -- THE E4 END BEAT: HALE comes down the cage lift - the wells; rewards; LQ04 DONE
    talk_hale = function(p)
      p.speaker("hale")
      if p.flag("done") then p.say("hale_after"); return end
      p.say("hale_end")
      p.giveItem(110, 2)  -- NUGGET x2
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.say("hale_reward")
      if not p.flag("snagged") then p.say("hale_no_groudon") end
      p.setFlag("done")
      p.setQuest("done")
      p.speaker(nil)
      p.say("lq04_done")
    end,
  },
}
