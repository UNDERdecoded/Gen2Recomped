-- COLOSSEUM+ UMBRAL round 1: chapter E17 "The Umbral Works" - its MAIN quest (COLOSSEUM_PLUS.md 3.5 E17, 21).
-- The Cipher remnant (the Collector's people) has reopened the sealed sub-levels under the Cipher Lab's mesa as THE
-- UMBRAL WORKS: chemists distil DARKNESS CONCENTRATE from the old Shadow machines' residue, store it in glass TANKS and
-- pump it through TUBES into captive POKeMON in PODS - Shadow POKeMON made faster than the old way, for the Collector.
-- Wes TAKES THE SYSTEM OVER section by section: light breaks what darkness built, so the Works can only be taken with
-- LIGHT and RADIANT POKeMON (section 7; LIGHT r1's read functions through plus/umbral/LightSeam).
-- Gate (21.2): the credits + E2 done (READ as + flags; E2 is not built yet - its flag `e2.done`) and, at the giver, one
-- RADIANT and two more LIGHT POKeMON in the party or the PC. Giver: TAMSIN ROE (new), a junior distiller who walked out,
-- at the Works' disguised PUMP HOUSE on the mesa (overlays/D1_out_e17.lua). Feeds E13: the Works ship to the Collector.
-- Round 1 builds floor B1 (plus:e17_intake, e17_tanks, e17_pumps): the UMBRAL SEAL (a LIGHT POKeMON), the VALVE
-- ROUTING (the concentrate into the settling tank), the RADIANT PURGE (the burst tank), ADMIN HARROW, and the B1
-- TAKEOVER (the pumps reversed: the section's tanks and tubes turn to light, the captives go free). B2 / B3 come later.
-- UMBRAL round 2 builds floor B2 (plus:e17_ward, e17_galleries, e17_control): TAMSIN's code lifts the B1 stair's
-- shutter; P4 THE LIGHT JUNCTIONS (a LIGHT POKeMON lights the ward lamp; mirrors carry the beam to the three lines'
-- junction lenses - WEST, MIDDLE, EAST - the bypass surges); P5 THE DARK MAZE (only a Light LEAD lights the fog; dead
-- ends fold Wes back to the mouth); the IRIDESCENT ASSAY VAULT (optional); WARDEN OSSIAN (the one guarded rest point,
-- a 3.7 re-issue holder); ADMIN LISETTE (a double, six Shadows) -> the UMBRAL LENS (key item, + row 0x7E64 through
-- LegendKeys' key-item pattern: owned = e17.key); THE B2 TAKEOVER (the lens + a LIGHT POKeMON at the control desk).
-- UMBRAL round 3 builds floor B3 (plus:e17_core, e17_chamber) and the end: the UMBRAL LENS reads the B3 stair's darkness
-- seal (a LIGHT POKeMON's glow through it); THE CONTAINMENT CORE - the pressure vents, CORE TECHS VALE / CORVIN, the side
-- lenses' shutters and P6 THE FINAL OVERRIDE (the ritual rule as a lock: a RADIANT at the crown + two LIGHT at the side
-- lenses together, LightSeam.override -> LightRules.ritualOk / radiantsNeeded); DIRECTOR MORIKO THANE (a double with a
-- phase rule - plus/umbral/UmbralPhase - and a second phase: his reserve straight after, no heal between); THE FINAL
-- TAKEOVER at the MASTER SWITCH (every floor gold, the last captives free); THANE escapes down the shipping chute with the
-- SHIPPING LEDGER (the lead into E13); the surface scene with TAMSIN; the chapter DONE + rewards. Side: SQ61-SQ63.
local OFFER = { all = { { credits = true }, { flag = "e2.done" } } }
-- the tank farm's network (21.4 P2): sink(v1, v2, v3) - v1 the PUMP valve (0 WEST / 1 EAST), v2 the WEST valve
-- (0 TRENCH 1 / 1 HOLDING TANK + the crossover to the SETTLING TANK), v3 the EAST valve (0 TRENCH 2 / 1 CROSSOVER)
local function sinkOf(v1, v2, v3)
  if v1 == 0 then return v2 == 0 and "t1" or "t3" end -- the holding tank is full: its overflow runs into TRENCH 3
  if v3 == 0 then return "t2" end
  return v2 == 0 and "t1" or "settle"
end
local START = { v1 = 0, v2 = 1, v3 = 0 } -- the holding tank takes the feed and spills into TRENCH 3 (the far one)
local NAMES = { { "west", "east" }, { "trench1", "tank" }, { "trench2", "cross" } }
-- one wheel: its position now, turn it (YES) or leave it; the concentrate's new way, and the pressure lock once it
-- reaches the SETTLING TANK. Valves never soft-lock: every wheel stands on the south catwalk, before the trenches, and
-- turns either way any time until the routing holds.
local function valve(p, k)
  p.speaker(nil)
  if p.var("v1") == nil then p.setVar("v1", START.v1); p.setVar("v2", START.v2); p.setVar("v3", START.v3) end
  if p.flag("routed") then p.say("valve_locked"); return end
  local key = "v" .. k
  local pos = p.var(key) or START[key]
  p.say("valve_look_" .. k)
  p.say("valve_pos_" .. k .. "_" .. NAMES[k][pos + 1])
  if not p.yesno("valve_ask") then return end
  pos = 1 - pos
  p.setVar(key, pos)
  local sink = sinkOf(p.var("v1"), p.var("v2"), p.var("v3"))
  p.setVar("sink", sink)
  p.say("valve_turned_" .. k .. "_" .. NAMES[k][pos + 1])
  p.wait(0.8)
  p.say("sink_" .. sink)
  if sink == "settle" then
    p.setFlag("routed")
    p.wait(0.6)
    p.say("routed_lock")
  end
end
-- umbral3: a side lens's SHUTTER wheel in the containment core (P6): open / shut any time until the override holds
local function shutter(p, side)
  p.speaker(nil)
  local key = "lens" .. side
  if p.flag("override") then p.say("lens_wheel_locked"); return end
  local pos = p.var(key) or 0
  p.say(side == "W" and "lens_wheel_look_w" or "lens_wheel_look_e")
  p.say(pos == 1 and "lens_wheel_open" or "lens_wheel_shut")
  if not p.yesno("lens_wheel_ask") then return end
  pos = 1 - pos
  p.setVar(key, pos)
  p.say(pos == 1 and "lens_wheel_opened" or "lens_wheel_closed")
end
return {
  kind = "quest",
  id = "e17",
  title = "The Umbral Works",
  type = "main",
  chapter = "E17",
  offer = OFFER,
  offerHint = "offer_hint",
  doneHint = "done_hint",
  where = { room = "D1_out", x = 150, z = 230, label = "e17.where" },
  giver = "tamsin",
  flags = { "asked", "gate_told", "seal", "routed", "purged", "beat_harrow", "takeover1", "eevee", "b1_report", "b2", "done",
    "seen_intake", "seen_tanks", "seen_pumps", "seen_cloud", "stair_told",
    -- umbral2: floor B2
    "lamp", "lamp_told", "juncA", "juncB", "juncC", "seen_ward", "seen_galleries", "seen_control", "vault", "vault_item",
    "beat_ossian", "beat_lisette", "key", "takeover2", "b2_report", "b3", "b3_told", "deadend_told", "reset_told", "never_set",
    -- umbral3: floor B3 and the end
    "seen_core", "override", "override_told", "seen_chamber", "thane_met", "thane_p1", "thane_won", "takeover3", "thane_gone",
    "ledger", "ended" },
  -- umbral2: THE UMBRAL LENS (key item; plus/legends/LegendKeys' pattern - row 0x7E64 (COLOSSEUM_PLUS.md 21.8), owned =
  -- the flag e17.key, shown in KEY ITEMS while the bag is open, never in the slot's bag data)
  legendKey = { item = "umbral_lens", row = 0x7E64, quest = "e17", keep = {} },
  speakers = {
    tamsin = { name = "tamsin_name", npc = "e17_tamsin" },
    tamsin_b1 = { name = "tamsin_name", npc = "e17_tamsin_b1" },
    harrow = { name = "harrow_name", npc = "e17_harrow" },
    rui = { name = "rui_name" },
    lisette = { name = "lisette_name", npc = "e17_lisette" },
    tamsin_b2 = { name = "tamsin_name", npc = "e17_tamsin_b2" },
    thane = { name = "thane_name", npc = "e17_thane" },
  },
  steps = {
    { id = "meet", text = "step_meet", flag = "asked", where = { room = "D1_out", x = 150, z = 230 } },
    { id = "seal", text = "step_seal", flag = "seal", where = { room = "plus:e17_intake", x = 0, z = -206 } },
    { id = "route", text = "step_route", flag = "routed", where = { room = "plus:e17_tanks", x = 0, z = 150 } },
    { id = "purge", text = "step_purge", flag = "purged", where = { room = "plus:e17_pumps", x = -132, z = 40 } },
    { id = "harrow", text = "step_harrow", flag = "beat_harrow", where = { room = "plus:e17_pumps", x = 100, z = -196 } },
    { id = "takeover", text = "step_takeover", flag = "takeover1", where = { room = "plus:e17_pumps", x = 130, z = -206 } },
    { id = "report", text = "step_report", flag = "b1_report", where = { room = "plus:e17_pumps", x = 40, z = -150 } },
    { id = "b2", text = "step_b2", flag = "b2", where = { room = "plus:e17_pumps", x = -126, z = -256 } },
    -- umbral2: floor B2
    { id = "junctions", text = "step_junctions", flag = "juncC", where = { room = "plus:e17_ward", x = 40, z = 150 } },
    { id = "galleries", text = "step_galleries", flag = "seen_control", where = { room = "plus:e17_galleries", x = 120, z = -262 } },
    { id = "lisette", text = "step_lisette", flag = "beat_lisette", where = { room = "plus:e17_control", x = 0, z = -176 } },
    { id = "takeover2", text = "step_takeover2", flag = "takeover2", where = { room = "plus:e17_control", x = 0, z = -204 } },
    { id = "b2_report", text = "step_b2_report", flag = "b2_report", where = { room = "plus:e17_control", x = -60, z = -120 } },
    { id = "b3", text = "step_b3", flag = "b3", where = { room = "plus:e17_control", x = 126, z = -206 } },
    -- umbral3: floor B3 and the end
    { id = "core", text = "step_core", flag = "seen_core", where = { room = "plus:e17_core", x = 0, z = 176 } },
    { id = "override", text = "step_override", flag = "override", where = { room = "plus:e17_core", x = 0, z = -198 } },
    { id = "thane", text = "step_thane", flag = "thane_won", where = { room = "plus:e17_chamber", x = 0, z = -150 } },
    { id = "takeover3", text = "step_takeover3", flag = "takeover3", where = { room = "plus:e17_chamber", x = 0, z = -184 } },
    { id = "ledger", text = "step_ledger", flag = "done", where = { room = "D1_out", x = 150, z = 230 } },
  },
  scripts = {
    -- TAMSIN at the pump house: the story, the Light gate, the ask
    talk_tamsin = function(p)
      p.speaker("tamsin")
      if p.flag("b2_report") then p.say("tamsin_after_b2"); return end -- umbral3
      if p.flag("b1_report") then p.say("tamsin_after_b1"); return end
      if p.flag("asked") then p.say("tamsin_wait"); return end
      if not p.flag("gate_told") then p.say("tamsin_intro"); p.setFlag("gate_told") else p.say("tamsin_again") end
      local own = p.lightOwned()
      if not p.lightGate() then
        p.say("tamsin_gate", { radiant = own.radiant, light = own.light })
        return
      end
      p.say("tamsin_ask", { radiant = own.radiant, light = own.light })
      p.setFlag("asked"); p.setQuest("active")
      p.say("tamsin_door")
    end,
    -- the pump house door before TAMSIN has asked
    gate_closed = function(p) if not p.flag("asked") then p.speaker(nil); p.say("gate_locked") end end,
    -- first steps into the rooms
    intake = function(p)
      if p.flag("seen_intake") then return end
      p.setFlag("seen_intake"); p.speaker(nil); p.say("intake_first")
      p.speaker("rui"); p.say("rui_intake")
    end,
    tanks = function(p)
      if p.var("v1") == nil then p.setVar("v1", START.v1); p.setVar("v2", START.v2); p.setVar("v3", START.v3); p.setVar("sink", sinkOf(START.v1, START.v2, START.v3)) end
      if p.flag("seen_tanks") then return end
      p.setFlag("seen_tanks"); p.speaker(nil); p.say("tanks_first")
    end,
    pumps = function(p)
      if p.flag("seen_pumps") then return end
      p.setFlag("seen_pumps"); p.speaker(nil); p.say("pumps_first")
      p.speaker("rui"); p.say("rui_pumps")
    end,
    cloud = function(p)
      if p.flag("purged") then return end
      p.speaker(nil); p.say("cloud_line")
      if not p.flag("seen_cloud") then p.setFlag("seen_cloud"); p.speaker("rui"); p.say("rui_cloud") end
    end,
    -- the intake's FIRST-AID KIT: the last free rest until the guarded point on B2 (21.5: no heals inside after B1)
    first_aid = function(p)
      p.speaker(nil)
      p.say("aid_look")
      if p.yesno("aid_ask") then p.heal(); p.say("aid_rested") end
    end,
    -- P1 THE UMBRAL SEAL: a LIGHT (or RADIANT) POKeMON steps forward and its glow burns the film away
    seal = function(p)
      p.speaker(nil)
      if p.flag("seal") then p.say("seal_open_look"); return end
      p.say("seal_look")
      local L = p.light()
      if L.light < 1 then p.say("seal_no_light"); p.speaker("rui"); p.say("rui_seal_hint"); return end
      if not p.yesno("seal_ask", { mon = L.stepName }) then return end
      p.say("seal_glow", { mon = L.stepName })
      p.setFlag("seal")
      p.wait(1.2)
      p.say("seal_done")
    end,
    seal_plaque = function(p) p.speaker(nil); p.say(p.flag("seal") and "seal_plaque_after" or "seal_plaque") end,
    -- P2 THE VALVE ROUTING (the tank farm's south catwalk): three wheels, one network, one right answer
    valve1 = function(p) valve(p, 1) end,
    valve2 = function(p) valve(p, 2) end,
    valve3 = function(p) valve(p, 3) end,
    board = function(p) p.speaker(nil); p.say("board") end,
    -- P3 THE RADIANT PURGE (the pump hall's burst tank): a RADIANT POKeMON floods the tank with light; the darkness clears
    purge = function(p)
      p.speaker(nil)
      if p.flag("purged") then p.say("purge_after"); return end
      p.say("purge_look")
      local L = p.light()
      if L.radiant < 1 then
        p.say(L.light >= 1 and "purge_light_only" or "purge_no_light")
        p.speaker("rui"); p.say("rui_purge_hint")
        return
      end
      if not p.yesno("purge_ask", { mon = L.radiantName }) then return end
      p.say("purge_glow", { mon = L.radiantName })
      p.setFlag("purged")
      p.wait(1.6)
      p.say("purge_done")
      p.speaker("rui"); p.say("rui_purged")
    end,
    -- ADMIN HARROW at the reversal console
    talk_harrow = function(p)
      p.speaker("harrow")
      if p.flag("beat_harrow") then return end
      p.say("harrow_intro")
      local r = p.trainer("harrow")
      if r ~= "won" then return end
      p.setFlag("beat_harrow")
      p.speaker("harrow"); p.say("harrow_beaten")
      p.speaker(nil); p.say("harrow_gone")
    end,
    -- THE B1 TAKEOVER: the reversal console (the pumps run backwards and the lines carry light)
    takeover = function(p)
      p.speaker(nil)
      if p.flag("takeover1") then p.say("console_after"); return end
      p.say("console_look")
      if not p.flag("beat_harrow") then p.say("console_guarded"); return end
      local L = p.light()
      if L.light < 1 then p.say("console_need_light"); return end
      if not p.yesno("console_ask", { mon = L.stepName }) then return end
      p.say("console_glow", { mon = L.stepName })
      p.setFlag("takeover1")
      p.wait(2.0)
      p.say("console_done")
      p.speaker("rui"); p.say("rui_takeover")
      -- the captives: the pods open; the EEVEE that was in the middle pod will not leave Wes's side
      if not p.flag("eevee") then
        p.speaker(nil)
        p.say("pods_open")
        local got = p.givePokemon(133, 40) -- EEVEE (the disc's species row)
        if got then p.setFlag("eevee"); p.say(got == "pc" and "eevee_pc" or "eevee_joined") else p.say("eevee_full") end
      end
    end,
    -- TAMSIN comes down once B1 is taken
    talk_tamsin_b1 = function(p)
      p.speaker("tamsin_b1")
      if p.flag("b1_report") then p.say("tamsin_b1_wait"); return end
      p.say("tamsin_b1_thanks")
      p.giveItem(19, 2) -- FULL RESTORE x2 (the disc's row)
      p.setFlag("b1_report")
      p.say("tamsin_b1_next")
    end,
    -- the stair down to B2: its shutter is locked from the control room below until TAMSIN has its code (b1_report);
    -- then it rolls up and the stair is a door (rooms/e17_pumps.lua `to_ward`)
    stair = function(p)
      p.speaker(nil)
      if not p.flag("takeover1") then p.say("stair_shut"); return end
      if not p.flag("b1_report") then
        p.say("stair_locked")
        if not p.flag("stair_told") then p.setFlag("stair_told"); p.speaker("rui"); p.say("rui_stair") end
        return
      end
      if not p.flag("b2") then p.say("stair_open"); p.setFlag("b2") end
    end,
    -- ===== floor B2 (UMBRAL round 2) =====
    ward = function(p)
      if not p.flag("b2") then p.setFlag("b2") end
      if p.flag("seen_ward") then return end
      p.setFlag("seen_ward"); p.speaker(nil); p.say("ward_first")
      p.speaker("rui"); p.say("rui_ward")
    end,
    -- P4: the ward LAMP - a LIGHT POKeMON's glow powers the beam (the GymMech14 beam's `power`)
    lamp = function(p)
      p.speaker(nil)
      if p.flag("lamp") then p.say("lamp_lit_look"); return end
      p.say("lamp_look")
      local L = p.light()
      if L.light < 1 then p.say("lamp_no_light"); p.speaker("rui"); p.say("rui_lamp_hint"); return end
      if not p.yesno("lamp_ask", { mon = L.stepName }) then return end
      p.say("lamp_glow", { mon = L.stepName })
      p.setFlag("lamp")
      p.wait(1.0)
      p.say("lamp_done")
      if not p.flag("lamp_told") then p.setFlag("lamp_told"); p.speaker("rui"); p.say("rui_lamp") end
    end,
    -- P4: the RESET LEVER (every mirror back; the latched junctions stay cut)
    ward_reset = function(p)
      p.speaker(nil)
      p.say("reset_look")
      if not p.yesno("reset_ask") then return end
      local n = p.umbralMirrors()
      p.say(n > 0 and "reset_done" or "reset_none")
    end,
    -- P5: the settling galleries' mouth - what the lead's light does in the fog
    galleries = function(p)
      if p.flag("takeover2") then return end
      local L = p.light()
      p.speaker(nil)
      if not p.flag("seen_galleries") then p.setFlag("seen_galleries"); p.say("galleries_first") end
      local t = L.leadTier or 0
      if t >= 3 then p.say("fog_irid", { mon = L.leadName or "" })
      elseif t >= 2 then p.say("fog_radiant", { mon = L.leadName or "" })
      elseif t >= 1 then p.say("fog_light", { mon = L.leadName or "" })
      else p.say("fog_dark"); p.speaker("rui"); p.say("rui_fog_hint") end
    end,
    -- P5: a dead end's darkness wall folds Wes back to the mouth (re-entry reset)
    deadend = function(p)
      p.speaker(nil)
      p.say("deadend")
      p.fade("out", 0.4)
      p.umbralPlace(0, 196, 180) -- the gallery mouth (entry 1); in place, not a same-room warp (played: that hung the runner)
      p.fade("in", 0.4)
      if not p.flag("deadend_told") then p.setFlag("deadend_told"); p.speaker("rui"); p.say("rui_deadend") end
    end,
    -- the ASSAY VAULT (optional): a wall of darkness only an IRIDESCENT lead parts
    vault = function(p)
      p.speaker(nil)
      if p.flag("vault") then return end
      local L = p.light()
      local t = L.leadTier or 0
      p.say("vault_look")
      if t < 3 then p.say(t >= 2 and "vault_radiant" or (t >= 1 and "vault_light" or "vault_dark")); return end
      if not p.yesno("vault_ask", { mon = L.leadName or "" }) then return end
      p.say("vault_glow", { mon = L.leadName or "" })
      p.setFlag("vault")
      p.wait(1.4)
      p.say("vault_open")
    end,
    vault_take = function(p)
      p.speaker(nil)
      if p.flag("vault_item") then p.say("vault_empty"); return end
      p.say("vault_case")
      -- umbral3: the prize confirmed against LIGHT's data and the item plan - SACRED ASH already lies in I8's Canyon Slot Cave
      -- (18.3) and LIGHT's data names no vault prize, so the first purified batch is the two GBA event-only berries, never
      -- placed anywhere else in Orre: a LANSAT BERRY and a STARF BERRY (the disc's rows 173 / 174)
      p.giveItem(173, 1)
      p.giveItem(174, 1)
      p.setFlag("vault_item")
      p.say("vault_after")
    end,
    control = function(p)
      if p.flag("seen_control") then return end
      p.setFlag("seen_control"); p.speaker(nil); p.say("control_first")
      p.speaker("rui"); p.say("rui_control")
    end,
    -- the staff cot: THE ONE GUARDED REST POINT (after the warden)
    cot = function(p)
      p.speaker(nil)
      if not p.flag("beat_ossian") then p.say("cot_guarded"); return end
      p.say("cot_look")
      if p.yesno("cot_ask") then p.heal(); p.say("cot_rested") end
    end,
    -- ADMIN LISETTE at the control desk
    talk_lisette = function(p)
      p.speaker("lisette")
      if p.flag("beat_lisette") then return end
      p.say("lisette_intro")
      local r = p.trainer("lisette")
      if r ~= "won" then return end
      p.setFlag("beat_lisette")
      p.speaker("lisette"); p.say("lisette_beaten")
      p.speaker(nil); p.say("lens_drop")
      p.setFlag("key")
      p.say("lens_got")
      p.speaker(nil); p.say("lisette_gone")
    end,
    -- THE B2 TAKEOVER: the UMBRAL LENS in the desk's socket + a LIGHT POKeMON's glow down every line
    takeover2 = function(p)
      p.speaker(nil)
      if p.flag("takeover2") then p.say("desk_after"); return end
      p.say("desk_look")
      if not p.flag("beat_lisette") then p.say("desk_guarded"); return end
      if not p.flag("key") then p.say("desk_no_lens"); return end
      local L = p.light()
      if L.light < 1 then p.say("desk_need_light"); return end
      if not p.yesno("desk_ask", { mon = L.stepName }) then return end
      p.say("desk_glow", { mon = L.stepName })
      p.setFlag("takeover2")
      p.wait(2.2)
      p.say("desk_done")
      p.speaker("rui"); p.say("rui_takeover2")
    end,
    talk_tamsin_b2 = function(p)
      p.speaker("tamsin_b2")
      if p.flag("b2_report") then p.say("tamsin_b2_wait"); return end
      p.say("tamsin_b2_thanks")
      p.giveItem(310, 1) -- TM22 SOLARBEAM (the disc's row: TM01 = 289)
      p.setFlag("b2_report")
      p.say("tamsin_b2_next")
    end,
    -- the B3 stair: its shutter is sealed with darkness from below; the UMBRAL LENS shows the seal's weak point and a
    -- LIGHT POKeMON's glow through it burns the seal (umbral3; round 2 left it shut)
    b3 = function(p)
      p.speaker(nil)
      if p.flag("b3") then return end -- (played: a line here stopped Wes on his way to the stair door - the spot is on the walk)
      p.say("b3_shut")
      if not (p.flag("takeover2") and p.flag("key")) then
        if not p.flag("b3_told") then p.setFlag("b3_told"); p.speaker("rui"); p.say("rui_b3") end
        return
      end
      if not p.yesno("b3_lens_ask") then return end
      p.say("b3_lens_read")
      local L = p.light()
      if L.light < 1 then p.say("b3_need_light"); p.speaker("rui"); p.say("rui_b3_light"); return end
      p.say("b3_glow", { mon = L.stepName })
      p.setFlag("b3")
      p.wait(1.2)
      p.say("b3_opened")
      p.speaker("rui"); p.say("rui_b3_open")
    end,
    -- ===== floor B3 (UMBRAL round 3) =====
    core = function(p)
      if p.flag("seen_core") then return end
      p.setFlag("seen_core"); p.speaker(nil); p.say("core_first")
      p.speaker("rui"); p.say("rui_core")
    end,
    -- the side lenses' shutters (a wheel each; open both for the override; they lock once it holds)
    lens_w = function(p) shutter(p, "W") end,
    lens_e = function(p) shutter(p, "E") end,
    -- P6 THE FINAL OVERRIDE at the master tank's crown lens: the ritual rule as a lock (LightSeam.override)
    override = function(p)
      p.speaker(nil)
      if p.flag("override") then p.say("crown_after"); return end
      p.say("crown_look")
      if (p.var("lensW") or 0) ~= 1 or (p.var("lensE") or 0) ~= 1 then
        p.say("crown_shutters")
        if not p.flag("override_told") then p.setFlag("override_told"); p.speaker("rui"); p.say("rui_crown_hint") end
        return
      end
      local O = p.lightOverride()
      if not O.ok then
        p.say("crown_short", { radiant = O.radiant, light = O.light })
        p.say(O.why == "radiant" and "crown_need_radiant" or "crown_need_light")
        p.speaker("rui"); p.say("rui_crown_short")
        return
      end
      if not p.yesno("crown_ask", { crown = O.crownName, a = O.side1Name, b = O.side2Name }) then return end
      p.say("crown_glow", { crown = O.crownName, a = O.side1Name, b = O.side2Name })
      p.setFlag("override")
      p.wait(2.0)
      p.say("crown_done")
      p.speaker("rui"); p.say("rui_override")
    end,
    chamber = function(p)
      if p.flag("seen_chamber") then return end
      p.setFlag("seen_chamber"); p.speaker(nil); p.say("chamber_first")
      p.speaker("rui"); p.say("rui_chamber")
    end,
    -- DIRECTOR THANE: phase 1 (a double; his phase rule opens the vents once two of his are down), then THE SECOND PHASE -
    -- the TEAM SWAP: his reserve straight after, no heal and no menu between. A loss starts both phases again.
    talk_thane = function(p)
      p.speaker("thane")
      if p.flag("thane_won") then p.say("thane_wait"); return end
      p.say(p.flag("thane_met") and "thane_again" or "thane_intro")
      p.setFlag("thane_met")
      p.setFlag("thane_p1", false) -- (played: a whiteout in his second phase ends this script - both phases start again)
      local r = p.trainer("thane")
      if r ~= "won" then p.setFlag("thane_p1", false); return end
      p.setFlag("thane_p1")
      p.speaker("thane"); p.say("thane_phase2")
      p.speaker(nil); p.say("racks_open")
      local r2 = p.trainer("thane2")
      if r2 ~= "won" then p.setFlag("thane_p1", false); return end
      p.setFlag("thane_won")
      p.speaker("thane"); p.say("thane_beaten")
    end,
    -- THE FINAL TAKEOVER at the MASTER SWITCH: the override + a LIGHT POKeMON's glow down the master line - every floor of the
    -- Works turns gold; then THANE escapes down the shipping chute with the LEDGER; the surface; the chapter's end
    takeover3 = function(p)
      p.speaker(nil)
      if p.flag("takeover3") then p.say("switch_after"); return end
      p.say("switch_look")
      if not p.flag("thane_won") then p.say("switch_guarded"); return end
      local L = p.light()
      if L.light < 1 then p.say("switch_need_light"); p.speaker("rui"); p.say("rui_switch_hint"); return end
      if not p.yesno("switch_ask", { mon = L.stepName }) then return end
      p.say("switch_glow", { mon = L.stepName })
      p.setFlag("takeover3")
      p.wait(2.6)
      p.say("switch_done")
      p.speaker("rui"); p.say("rui_takeover3")
      -- THANE takes the SHIPPING LEDGER down the chute (the lead into E13)
      p.speaker("thane"); p.say("thane_escape")
      p.walk("e17_thane", 136, -110)
      p.speaker(nil); p.say("thane_chute")
      p.setFlag("thane_gone")
      p.setFlag("ledger")
      p.wait(0.6)
      p.speaker("rui"); p.say("rui_ledger")
      p.speaker(nil); p.say("captives_free")
      -- the surface: the Works breathe light; TAMSIN at the pump house
      p.fade("out", 0.8)
      p.warp("D1_out", 1)
      p.umbralPlace(150, 240, 180)
      p.fade("in", 0.8)
      p.speaker(nil); p.say("surface_gold")
      p.speaker("tamsin"); p.say("tamsin_end")
      p.giveItem(68, 3) -- RARE CANDY x3 (the disc's row)
      p.giveItem(71, 1) -- PP MAX (the disc's row)
      p.setFlag("ended")
      p.setFlag("done"); p.setQuest("done")
      p.say("tamsin_end_after")
      p.speaker(nil); p.say("e13_lead")
    end,
  },
}
