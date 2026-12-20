-- COLOSSEUM+ RAYQUAZA round 1 (the LIGHT agent line): LQ09 "Tethered Sky" - RAYQUAZA's legendary quest, chapter E6
-- (COLOSSEUM_PLUS.md 3.5 E6, 8 LQ09, 9 #16, 31). User (2026-12-18): enemy captivity, a DIFFICULT LAB TAKEOVER that needs
-- LIGHT / RADIANT POKeMON, UNIQUE DIFFICULT PUZZLES and striking places, cutscenes at the key beats.
-- SKELL, chief of the Collector's SKY CREW, read the founders' SKY CHART before Wes did (KYOGRE r3's "The Drowned Choir")
-- and caught RAYQUAZA resting on the HIGHMESA SPIRE's crown: his AIRSHIP's anchor is hooked into the crown, and the crew's
-- SKY RIG - four tether posts and chains - holds the serpent down while its strength runs down the TETHER LINES into the
-- Spire's root, where a relay turns it into the Shadow. The way up is the HIGHMESA TRAIL (key quest lq09k "The Sky Chart",
-- LegendKeys row 0x7E39).
--   * HIGHMESA (plus:lq09_mesa): the plateau over the clouds; the crew's camp; the elders' old wind shrine; CREWMAN DASK
--     (+ Shadow DODRIO); the Spire's foot.
--   * THE ROOT HALL (plus:lq09_root, floor 1): the crew's bunks; two guards; the TETHER RELAY - the TAKEOVER's first step (a
--     LIGHT POKeMON turns the tether lines gold and the SPIRAL GATE opens).
--   * THE UPDRAFT WELL (plus:lq09_well, floor 2): PUZZLE 1 - four VENTS on two DUCTS, four DAMPERS, three WHEELS that turn two
--     dampers each, CHUTES down and the PURGE (plus/spire/SpireRules.WELL; the shortest climb is 12 moves).
--   * THE GALE BRIDGES (plus:lq09_gale, floor 3): PUZZLE 2 - three SPANS in the open sky, each with its own wind on a cycle;
--     the BAFFLES' lee; a LIGHT lead braces (x0.35), a RADIANT one more (x0.15); LIEUTENANT HESTA (+ Shadow CROBAT).
--   * THE VEILED STAIR (plus:lq09_veil, floor 4): PUZZLE 3 - slabs over the drop hidden in a cloud bank: the lead's GLOW shows
--     them (LIGHT 40 u, RADIANT 70 u), the crew's LAMPS for a while; SKY SCOUT LIRA (+ Shadow MASQUERAIN).
--   * THE SKY DOCK (plus:lq09_dock, floor 5): the AIRSHIP moored; FIRST MATE BRANDT (+ Shadow DRAGONAIR); the MOORING DRAIN -
--     the TAKEOVER's second step (a RADIANT POKeMON burns the drain out: the crown's WIND LOCK opens); the captive revealed.
--   * THE CROWN (plus:lq09_crown, floor 6): RAYQUAZA in the SKY RIG (the captive reveal), SKELL (Shadow RAYQUAZA Lv 72 + ALTARIA /
--     SKARMORY / SALAMENCE / FLYGON; PHASES: the rig's gale at half HP, the tethers cranked at a quarter), his escape by the
--     airship, THE FULL TAKEOVER (the anchor's console, a LIGHT POKeMON: every tether gold, the chains fall), ORWIN's end beat
--     (LQ09 DONE), THE SEALED HEART (7.7 / R6: LightRules.radiantsNeeded = 3 RADIANT) -> light.sealed_rayquaza.
-- CUTSCENES: plus/scene/SceneCam (p.scenePlay / p.shot on SUBJECTS - never an orbit round Wes; section 29): lock, bars, A
-- advances, the camera back, unlock; each once per save (its flag) - none can be replayed into a soft-lock.
local function sound(p, id) if p.sound then pcall(p.sound, id) end end
local function shake(p, amt, secs) if p.sceneShake then p.sceneShake(amt, secs or 0.6) end; p.wait(secs or 0.6) end
local function bars(p, on) if p.sceneBars then p.sceneBars(on) end end
local function begin(p) p.lock(); p.setVar("scene", 1); bars(p, true) end
local function done(p)
  if p.sceneEnd then p.sceneEnd(0.8) end
  p.wait(0.85)
  bars(p, false)
  p.setVar("scene", 0)
  p.unlock()
end
-- a WHEEL in the well: turn it (asked, so walking past changes nothing)
local function wheel(p, id)
  p.speaker(nil)
  local d = p.spireDampers()
  p.say("wheel_look_" .. id, { a = d.A and "OPEN" or "SHUT", b = d.B and "OPEN" or "SHUT", c = d.C and "OPEN" or "SHUT", d = d.D and "OPEN" or "SHUT" })
  if not p.yesno("wheel_ask") then return end
  local st, x, y = p.spireWheel(id)
  sound(p, 0x44)
  local d2 = p.spireDampers()
  p.say("wheel_turned", { x = x, y = y, xs = d2[x] and "OPEN" or "SHUT", ys = d2[y] and "OPEN" or "SHUT" })
end
return {
  kind = "quest",
  id = "lq09",
  title = "Tethered Sky",
  type = "main",
  chapter = "E6",
  legend = "LQ09",
  offer = { flag = "lq09k.done" },
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D1_out", x = -184, z = 118, label = "lq09.where" },
  -- the area KEY (plus/legends/LegendKeys; COLOSSEUM_PLUS.md 8 keys): the HIGHMESA TRAIL opens only with the GALE KEY from
  -- lq09k. `keep` = the migration rule (a save already up the trail keeps access).
  legendKey = {
    item = "gale_key", row = 0x7E39, quest = "lq09k",
    keep = { "lq09.asked", "lq09.relay", "lq09.beat_skell", "lq09.done" },
    locks = { { room = "D1_out", door = "lq09_trail" } },
  },
  flags = { "asked", "scene_mesa", "first_aid", "beat_dask", "seen_root", "relay", "seen_well", "well_top", "seen_gale", "gale_crossed", "seen_veil",
    "veil_crossed", "seen_dock", "beat_brandt", "drain", "seen_reveal", "seen_crown", "beat_skell", "skell_gone", "rayquaza_ko",
    "resnag_done", "gone", "snagged", "takeover", "unsealed", "done", "orwin_came" },
  speakers = { rui = { name = "rui_name" }, skell = { name = "skell_name", npc = "lq09_skell" }, brandt = { name = "brandt_name", npc = "lq09_brandt" },
    orwin = { name = "orwin_name", npc = "lq09_orwin2" }, tamrin = { name = "tamrin_name", npc = "lq09_tamrin" } },
  steps = {
    { id = "arrive", text = "step_arrive", flag = "asked", where = { room = "plus:lq09_mesa", x = 0, z = 200 } },
    { id = "spire", text = "step_spire", flag = "seen_root", where = { room = "plus:lq09_mesa", x = 0, z = -250 } },
    { id = "relay", text = "step_relay", flag = "relay", where = { room = "plus:lq09_root", x = 150, z = -40 } },
    { id = "well", text = "step_well", flag = "well_top", where = { room = "plus:lq09_well", x = 0, z = -170 } },
    { id = "gale", text = "step_gale", flag = "gale_crossed", where = { room = "plus:lq09_gale", x = 160, z = -270 } },
    { id = "veil", text = "step_veil", flag = "veil_crossed", where = { room = "plus:lq09_veil", x = 0, z = -200 } },
    { id = "brandt", text = "step_brandt", flag = "beat_brandt", where = { room = "plus:lq09_dock", x = 100, z = -110 } },
    { id = "drain", text = "step_drain", flag = "drain", where = { room = "plus:lq09_dock", x = 150, z = -40 } },
    { id = "skell", text = "step_skell", flag = "beat_skell", where = { room = "plus:lq09_crown", x = 0, z = -160 } },
    { id = "takeover", text = "step_takeover", flag = "takeover", where = { room = "plus:lq09_crown", x = -70, z = -186 } },
    { id = "orwin", text = "step_orwin", flag = "done", where = { room = "plus:lq09_crown", x = 70, z = -172 } },
  },
  scripts = {
    -- ===== HIGHMESA =====
    -- SCENE 1 - ARRIVAL: the plateau over the clouds, the Spire rising north, the airship at its crown; RUI
    mesa_in = function(p)
      if p.flag("asked") then return end
      p.setFlag("asked")
      p.setQuest("active")
      p.scenePlay("lq09.scene_mesa", {
        { on = "player", frame = "high", from = 0, elev = 30, dist = 220, say = "mesa_first" },
        { on = "spire", frame = "wide", from = 0, elev = 6, secs = 2.6, say = "mesa_spire" },
        { on = "airship", frame = "wide", from = 10, elev = 8, secs = 2.0, say = "mesa_airship" },
        { on = { "player", "rui" }, frame = "two", secs = 1.4, say = "rui_mesa", who = "rui" },
      }, { title = "lq09.scene_title" })
    end,
    talk_tamrin = function(p)
      p.speaker("tamrin")
      if p.flag("done") then p.say("tamrin_after"); return end
      p.say("tamrin_talk")
    end,
    camp_crate = function(p)
      p.speaker(nil)
      if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end
    end,
    -- ===== THE ROOT HALL =====
    -- SCENE 2 - THE ROOT: the tether lines running up the core, violet; the relay humming in the east chamber
    root_in = function(p)
      if p.flag("seen_root") then return end
      p.scenePlay("lq09.seen_root", {
        { on = "root_core", frame = "high", from = 0, elev = 34, say = "root_first" },
        { on = "lq09_relay_at", frame = "medium", from = 330, elev = 22, secs = 1.8, say = "root_relay" },
        { on = "lq09_gate", frame = "medium", from = 0, elev = 20, secs = 1.4, say = "root_gate" },
        { on = { "player", "rui" }, frame = "two", secs = 1.2, say = "rui_root", who = "rui" },
      })
    end,
    first_aid = function(p)
      p.speaker(nil)
      if p.yesno("first_aid") then p.heal(); p.say("first_aid_done") end
    end,
    -- THE TETHER RELAY: the TAKEOVER's first step - a LIGHT POKeMON standing (LightRules.tier >= 1)
    relay = function(p)
      p.speaker(nil)
      if p.flag("relay") then p.say("relay_done"); return end
      p.say("relay_look")
      local tier, name = p.spireLight()
      if (tier or 0) < 1 then p.say("relay_cold"); return end
      if not p.yesno("relay_ask", { mon = name }) then return end
      p.setFlag("relay")
      sound(p, 0x3CA)
      -- SCENE 3 - THE TAKEOVER (step 1): the relay takes the Light; the lines run gold up the core; the spiral gate rolls up
      p.scenePlay(nil, {
        { on = "lq09_relay_at", frame = "close", from = 300, elev = 20, say = "relay_glow" },
        { on = "root_core", frame = "high", from = 10, elev = 40, secs = 2.2, shake = 1.2, say = "relay_taken" },
        { on = "lq09_gate", frame = "medium", from = 0, elev = 18, secs = 1.4, say = "gate_opens" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_relay", who = "rui" },
      })
    end,
    gate_shut = function(p) p.speaker(nil); if not p.flag("relay") then p.say("gate_shut") end end,
    -- ===== THE UPDRAFT WELL =====
    well_in = function(p)
      if p.flag("seen_well") then return end
      p.scenePlay("lq09.seen_well", {
        { on = "player", frame = "high", from = 0, elev = 40, dist = 240, say = "well_first" },
        { on = "vents:1", frame = "medium", from = 20, elev = 30, secs = 1.6, say = "well_vents" },
        { on = "lq09_w0", frame = "medium", from = 0, elev = 26, secs = 1.4, say = "well_wheels" },
        { on = "lq09_crownstep", frame = "wide", from = 0, elev = 26, secs = 1.8, say = "well_top_view" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_well", who = "rui" },
      })
    end,
    wheel_w0 = function(p) return wheel(p, "w0") end,
    wheel_w1 = function(p) return wheel(p, "w1") end,
    wheel_w2 = function(p) return wheel(p, "w2") end,
    purge = function(p)
      p.speaker(nil)
      p.say("purge_look")
      if not p.yesno("purge_ask") then return end
      p.spirePurge()
      sound(p, 0x44)
      p.say("purge_done")
    end,
    duct_board = function(p) p.speaker(nil); p.say("duct_board") end,
    well_top = function(p)
      if p.flag("well_top") then return end
      p.setFlag("well_top")
      p.speaker(nil)
      p.say("well_topped")
    end,
    -- ===== THE GALE BRIDGES =====
    gale_in = function(p)
      if p.flag("seen_gale") then return end
      local ld = p.spireLead()
      p.scenePlay("lq09.seen_gale", {
        { on = "player", frame = "high", from = 0, elev = 36, dist = 260, say = "gale_first" },
        { on = "pennants:1", frame = "medium", from = 30, elev = 20, secs = 1.6, say = "gale_pennants" },
        { on = "lq09_baffle1", frame = "medium", from = 330, elev = 26, secs = 1.4, say = "gale_lee" },
        { on = "lq09_hesta", frame = "wide", from = 20, elev = 22, secs = 1.6 },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = (ld.tier or 0) >= 1 and "rui_gale_light" or "rui_gale_plain", who = "rui" },
      })
    end,
    gale_done = function(p)
      if p.flag("gale_crossed") then return end
      p.setFlag("gale_crossed")
      p.speaker(nil)
      p.say("gale_crossed")
    end,
    -- ===== THE VEILED STAIR =====
    veil_in = function(p)
      if p.flag("seen_veil") then return end
      local ld = p.spireLead()
      p.scenePlay("lq09.seen_veil", {
        { on = "player", frame = "high", from = 0, elev = 44, dist = 230, say = "veil_first" },
        { on = "lq09_lamp1", frame = "medium", from = 20, elev = 24, secs = 1.6, say = "veil_lamps" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = (ld.tier or 0) >= 1 and "rui_veil_light" or "rui_veil_plain", who = "rui" },
      })
    end,
    lamp = function(p)
      p.speaker(nil)
      local secs = p.spireLamp()
      sound(p, 0x44)
      p.say("lamp_lit", { n = secs })
    end,
    veil_done = function(p)
      if p.flag("veil_crossed") then return end
      p.setFlag("veil_crossed")
      p.speaker(nil)
      p.say("veil_crossed")
    end,
    -- ===== THE SKY DOCK =====
    -- SCENE 4 - THE DOCK: the airship alongside, the mooring mast, and high above - RAYQUAZA in the chains (the captive)
    dock_in = function(p)
      if p.flag("seen_dock") then return end
      p.scenePlay("lq09.seen_dock", {
        { on = "airship", frame = "wide", from = 330, elev = 10, say = "dock_first" },
        { on = "lq09_mast", frame = "medium", from = 300, elev = 18, secs = 1.6, say = "dock_mast" },
        -- rayquaza2: side-on and back (as the crown reveal, 31.7): the serpent lies along z -827..-259 at y ~400..500 here
        { on = "captives:1", frame = "wide", from = 90, elev = -8, dist = 470, fixed = true, secs = 2.4, shake = 1.0, say = "dock_reveal" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_dock", who = "rui" },
      })
    end,
    talk_brandt = function(p)
      p.speaker("brandt")
      if p.flag("beat_brandt") then p.say("brandt_after"); return end
      p.say("brandt_intro")
      local r = p.trainer("brandt")
      if r ~= "won" then return end
      p.setFlag("beat_brandt")
      p.speaker("brandt")
      p.say("brandt_beaten")
    end,
    -- THE MOORING DRAIN: the TAKEOVER's second step - a RADIANT POKeMON standing (LightRules.tier >= 2)
    drain = function(p)
      p.speaker(nil)
      if p.flag("drain") then p.say("drain_done"); return end
      p.say("drain_look")
      if not p.flag("beat_brandt") then p.say("drain_guarded"); return end
      local tier, name = p.spireLight()
      if (tier or 0) < 2 then p.say(((tier or 0) >= 1) and "drain_light_only" or "drain_cold", { mon = name }); return end
      if not p.yesno("drain_ask", { mon = name }) then return end
      p.setFlag("drain")
      sound(p, 0x3CA)
      -- SCENE 5 - THE TAKEOVER (step 2): the drain burns out gold; the mast's lines go dark; the crown's wind lock gives
      p.scenePlay(nil, {
        { on = "lq09_drain_at", frame = "close", from = 300, elev = 20, say = "drain_burn" },
        { on = "lq09_mast", frame = "medium", from = 320, elev = 30, secs = 1.8, shake = 1.6, say = "drain_out" },
        { on = "lq09_lock", frame = "medium", from = 0, elev = 20, secs = 1.4, say = "lock_opens" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_drain", who = "rui" },
      })
    end,
    lock_shut = function(p) p.speaker(nil); if not p.flag("drain") then p.say("lock_shut") end end,
    -- ===== THE CROWN =====
    -- SCENE 6 - THE CAPTIVE REVEAL: RAYQUAZA in the sky rig, the anchor, SKELL at the console; RUI
    crown_in = function(p)
      if p.flag("seen_crown") then return end
      p.scenePlay("lq09.seen_crown", {
        { on = "player", frame = "high", from = 0, elev = 30, dist = 240, say = "crown_first" },
        -- rayquaza2: the whole serpent in frame. Round 1's "low" shot stood south of the captive's base and the body ran
        -- toward the lens (the model lies along its own z: measured in the app, box z -44.6..26.4 / y -3.8..7.8 at scale 8 ->
        -- world z -427..141, y -5..89 - kit rayquaza2 "Q2 CAPTIVE"), so only its belly showed at the top. Now: side-on from
        -- the WEST (rayquaza3: the airship rides off the east lip and filled the east shot) over the rock, aimed at the body's middle (the flying idle lifts it ~100 u over its box: played frame q1_c01_*), from
        -- above the lip's rock teeth, far enough back for all ~570 u of it
        { on = { x = 0, y = 140, z = -90 }, frame = "wide", from = 270, elev = 22, dist = 560, fixed = true, secs = 2.6, shake = 1.2, say = "crown_rayquaza" },
        { on = "lq09_anchor", frame = "medium", from = 20, elev = 16, secs = 1.6, say = "crown_anchor" },
        { on = "lq09_skell", frame = "medium", from = 340, elev = 14, secs = 1.4, alert = "lq09_skell", say = "skell_reveal", who = "skell" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_crown", who = "rui" },
      })
    end,
    talk_skell = function(p)
      p.speaker("skell")
      if p.flag("beat_skell") then p.say("skell_after"); return end
      p.scenePlay(nil, {
        { on = { "player", "lq09_skell" }, frame = "two", say = "skell_intro", who = "skell" },
      })
      local r = p.trainer(p.flag("shadow.snag_sh33") and "skell2" or "skell")
      if p.flag("shadow.snag_sh33") and not p.flag("snagged") then p.setFlag("snagged") end
      if r ~= "won" then return end
      p.setFlag("beat_skell")
      p.speaker("skell")
      if p.flag("shadow.snag_sh33") then p.setFlag("snagged"); p.say("skell_snagged")
      else p.setFlag("rayquaza_ko"); p.say("skell_ko") end
      -- SCENE 7 - THE ESCAPE: SKELL goes over the lip on the airship's ladder; the airship casts off into the cloud
      p.scenePlay(nil, {
        { on = "lq09_skell", frame = "medium", from = 330, elev = 16, say = "skell_escape", who = "skell" },
      })
      begin(p)
      if p.shot then p.shot({ on = "airship", frame = "wide", from = 300, elev = 10, secs = 1.2, wait = false }) end
      p.walk("lq09_skell", 160, -200)
      p.setFlag("skell_gone")
      sound(p, 0x44)
      shake(p, 0.8, 0.6)
      if p.shot then p.shot({ on = "airship", frame = "wide", from = 330, elev = 8, secs = 2.4, hold = 1.0 }) end
      p.speaker(nil)
      p.say("skell_gone")
      p.speaker("rui")
      p.say("rui_skell")
      p.speaker(nil)
      done(p)
    end,
    -- THE FULL TAKEOVER (step 3): the anchor's console - a LIGHT POKeMON turns every tether gold, the chains fall
    console = function(p)
      p.speaker(nil)
      if p.flag("takeover") then p.say("console_done"); return end
      p.say("console_look")
      if not p.flag("beat_skell") then p.say("console_locked"); return end
      local tier, name = p.spireLight()
      if (tier or 0) < 1 then p.say("relay_cold"); return end
      if not p.yesno("console_ask", { mon = name }) then return end
      p.setFlag("takeover")
      sound(p, 0x3CA)
      -- SCENE 8 - THE FULL TAKEOVER: the console; every tether post gold; the chains let go (the sky clears)
      p.scenePlay(nil, {
        { on = "lq09_console_at", frame = "close", from = 300, elev = 20, say = "console_glow", },
        { on = "posts:1", frame = "medium", from = 20, elev = 26, secs = 1.4 },
        { on = "captives:1", frame = "wide", from = 0, elev = 20, secs = 2.6, shake = 1.8, say = "takeover_done" },
        { on = { "player", "rui" }, frame = "two", secs = 1.0, say = "rui_takeover", who = "rui" },
      })
    end,
    -- THE RIG's foot: a knocked-out RAYQUAZA re-tethered (3.7: the rig's program fields it ONCE more), or THE SEALED HEART
    -- (7.7 / R6: 3 RADIANT standing) -> light.sealed_rayquaza
    rig = function(p)
      p.speaker(nil)
      if p.flag("rayquaza_ko") and not p.flag("resnag_done") then
        p.say("rig_retethered")
        if not p.yesno("rig_fight") then return end
        local r = p.trainer("rigguard")
        if r ~= "won" then return end
        p.setFlag("resnag_done")
        if p.flag("shadow.snag_sh33") then p.setFlag("snagged"); p.say("rig_snagged")
        else p.setFlag("gone"); p.say("rig_lost") end
        return
      end
      if not p.flag("snagged") then p.say(p.flag("beat_skell") and "rig_empty" or "rig_look"); return end
      local h = p.spireHeart()
      if h.state == "unsealed" or p.flag("unsealed") then p.say("heart_open"); return end
      if h.state == "away" then p.say("heart_away"); return end
      if h.multi then p.say("heart_look_multi", { need = h.needR, have = h.haveR })
      else p.say("heart_look", { r = h.haveR, l = h.haveL }) end
      if not h.ok then
        if h.multi then p.say("heart_short_multi", { n = h.needR - h.haveR }) else p.say("heart_short", { r = h.haveR, l = h.haveL }) end
        return
      end
      if not p.yesno("heart_ask") then return end
      local ok = p.spireUnseal()
      sound(p, 0x3CA)
      -- SCENE 9 - THE SEALED HEART: the three RADIANT lights round RAYQUAZA; the seal gives
      p.scenePlay(nil, {
        { on = "lq09_rig_at", frame = "medium", from = 0, elev = 30, say = "heart_ritual" },
        { on = "player", frame = "high", from = 20, elev = 50, dist = 160, secs = 1.6, shake = 1.2, say = ok and "heart_unsealed" or "heart_failed" },
      })
      if ok then p.setFlag("unsealed") end
    end,
    -- THE END BEAT: ORWIN comes up the elders' wind stair - the roost is free; rewards; LQ09 DONE
    talk_orwin = function(p)
      p.speaker("orwin")
      if p.flag("done") then p.say("orwin_after"); return end
      p.say("orwin_end")
      p.giveItem(109, 2)  -- STAR PIECE x2
      p.giveItem(19, 2)   -- FULL RESTORE x2
      p.giveItem(68, 2)   -- RARE CANDY x2
      p.giveItem(201, 1)  -- DRAGON SCALE
      p.say("orwin_reward")
      if not p.flag("snagged") then p.say("orwin_no_rayquaza") end
      p.setFlag("done")
      p.setQuest("done")
      p.speaker(nil)
      p.say("lq09_done")
    end,
    -- the elders' wind stair before the rig is down
    stair_shut = function(p) p.speaker(nil); p.say("stair_shut") end,
  },
}
