-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ TOUCH TEXT round 1 (user 2026-12-22: "some text pops up automatically when i walk into an object make this
-- better please"). -- touchtext1
--
-- As in the real game: looking at a thing (a sign, a valve, a locked door, a quest item, a heal kit) opens its text ONLY on A
-- while Wes faces it; walking into it says nothing. Only true events may fire on contact: an arrival / story scene, a
-- leader stopping Wes for a battle, a trap, a door / warp, a forced cutscene - and those once per approach (no repeat when
-- Wes slides along the box's edge).
--
-- What it does (no data file is edited; every + trigger, current and future, goes through M.mode):
--   * PlusField's trigger loop asks M.gate(pf, t, f, now) before a walk-in starts a script (one tagged line there):
--       mode "a"    -> never on contact; A runs it (plus/ux/ObjectPrompts.pressTrigger, through the hint registry);
--       mode "walk" -> contact, with a re-arm margin: a trigger that fired stays "inside" until Wes is M.REARM u clear of
--                      its box (sliding along an edge no longer re-opens the text);
--   * ObjectHints.forTrigger is wrapped once: an A-only trigger that the registry called an area (a locked-door line, a
--     quest pickup by name, a rest spot...) becomes an object with a hint, so it gets the "!" / green A / icon and A reach;
--     an arrival the registry mistook for an object by its name (e17.control's "seen" line...) goes back to an area;
--   * walking into water no longer asks SURF (hm/HmSurf.bump and road/RoadSea's sea bump share HmSurf.BUMP_S): A facing
--     the water asks, as in the other games (HmObstacles.facing / RoadSea's A hook - unchanged);
--   * the STRENGTH boulder's first-time toast is off (the boulder's own icon and the "!" bubble say it).
-- Authors: a trigger may say `walkIn = true` (a contact event) or `walkIn = false` (A only); nothing else is needed.

local OH = require("src.colosseum.plus.ux.ObjectHints")

local M = {}
M.ON = true
M.REARM = 10            -- u clear of a box before a contact trigger can fire again
M.DOOR_FAR = 150        -- a locked-door line's "?" shows only this near (u), never a town full of them
M.stats = { gated = 0, held = 0, fired = 0, wraps = 0 }

-- ---- the tables (keyed "script|id": unique over every room and overlay) ---------------------------------------------
-- Area triggers that are really a LOOK at a thing -> A only, with this icon (far = a near-only icon: doors, gates)
local DOOR = { icon = "clue", far = 150 }
local function A(icon, far) return { icon = icon, far = far } end
M.A_ONLY = {
  -- locked / shut doors, gates, hatches, barriers: "It's locked." is a look, not an event
  ["e13.hatch_shut|e13_hatch_at"] = DOOR, ["e14.door_shut|e14_gate_shut"] = DOOR, ["e14.door_shut|e14_m_shut"] = DOOR,
  ["e14.door_shut|e14_p_shut"] = DOOR, ["e17.stair|e17_stair"] = DOOR, ["e7.cleft|e7_cleft_at"] = DOOR,
  ["e8.fissure_wait|e8_fissure_wait"] = DOOR, ["e8.dome_shut|e8_dome_shut"] = DOOR, ["e9.gate|e9_gate_look"] = DOOR,
  ["i8.bulkhead|i8_bulkhead_shut"] = DOOR, ["lq12k.stair|lq12_stair_at"] = DOOR, ["i6.lift_door|i6_lift_dead"] = DOOR,
  ["e8.switch_shut|e8_switch_shut"] = DOOR, ["lq04.span_shut|lq04_span_shut"] = DOOR, ["lq09.stair_shut|lq09_stair_shut"] = DOOR,
  ["lq09.lock_shut|lq09_lock"] = DOOR, ["lq09.gate_shut|lq09_gate"] = DOOR, ["lq10.gate_shut|lq10_gate_at"] = DOOR,
  ["lq10.barrier_shut|lq10_barrier_at"] = DOOR, ["lq11.barrier_shut|lq11_barrier_at"] = DOOR,
  ["lq14.lander_door|lq14_spine_gate_at"] = DOOR, ["lq14k.rocket|lq14_gantry_shut"] = A("clue"), ["lq15.roots|lq15_roots_at"] = DOOR,
  ["e4.trail_closed|e4_trail_closed"] = DOOR, ["i1.gate_closed|i1_trail_line"] = DOOR, ["i6.gate_closed|i6_service_line"] = DOOR,
  ["lq14k.gate_closed|lq14k_service_line"] = DOOR, ["i7.gate_closed|i7_platform_line"] = DOOR,
  ["e2.locked|e2_c1_locked"] = DOOR, ["e2.locked|e2_c2_locked"] = DOOR, ["e2.locked|e2_c3_line"] = DOOR, ["e2.locked|e2_c4_line"] = DOOR,
  ["e2.locked|e2_c5_locked"] = DOOR, ["e2.locked|e2_c6_line"] = DOOR, ["e2.locked|e2_c7_line"] = DOOR, ["e2.locked|e2_c8_locked"] = DOOR,
  ["e17.gate_closed|e17_gate_closed"] = DOOR, ["lq09k.shut|lq09_trail_at"] = DOOR, ["e12.trail_closed|e12_trail_shut"] = DOOR,
  ["i2.gate_closed|i2_gate_closed"] = DOOR, ["i3.gate_closed|i3_gate_closed"] = DOOR, ["i4.gate_closed|i4_gate_closed"] = DOOR,
  ["lq02.trail_gate|lq02_trail_mouth"] = DOOR, ["lq03.trail_gate|lq03_spur_mouth"] = DOOR, ["lq01k.gate_line|lq01_gate_line"] = DOOR,
  ["lq12k.cage|lq12_cage_at"] = DOOR, ["desert.vault_seal|vault_seal"] = DOOR, ["ice.vault_seal|vault_seal"] = DOOR,
  ["e9.grove_door|e9_grove"] = DOOR, ["e3.vault_door|e3_vault_door"] = DOOR, ["e3.dig_door|e3_dig_door"] = DOOR,
  -- things looked at / worked
  ["e9.dark|e9_dark"] = A("clue"), ["e9.heart_groudon|e9_h_groudon"] = A("clue"), ["e9.heart_registeel|e9_h_registeel"] = A("clue"),
  ["e9.heart_deoxys|e9_h_deoxys"] = A("clue"), ["lq14.cabin|lq14_cabin_radio"] = A("gear"), ["lq14.buggy|lq14_buggy_at"] = A("clue"),
  ["test_ledger.annex_shelf|shelf"] = A("clue"), ["sq24.spring|sq24_spring"] = A("hand"), ["dh1.tube_down|tube"] = A("hand"),
  ["dh1.tube_up|tube"] = A("hand"), ["choir.rest|choir_rest"] = A("heal"), ["e6.rest|e6_cave_rest"] = A("heal"),
  ["cinder.viewpoint|viewpoint"] = A("clue"), ["e17.takeover3|e17_switch_at"] = A("gear"), ["e17.takeover2|e17_desk_at"] = A("gear"),
  ["e17.takeover|e17_console_at"] = A("gear"), ["lq14k.takeover|lq14_console_at"] = A("gear"), ["e17.vault_take|e17_vault_take"] = A("item"),
  ["e3.pen_mon|e3_pen"] = A("clue"), ["e9.prism|e9_prism"] = A("light"), ["i2.psyduck|i2_psyduck"] = A("hand"),
  ["sq16.free|sq16_free"] = A("hand"), ["sq40.ride|sq40_ride"] = A("hand"), ["lq14.descend|lq14_lander_board"] = A("hand"),
  ["lq14.leap_n|lq14_leap_s"] = A("hand"), ["lq14.leap_s|lq14_leap_n"] = A("hand"), ["lq14.go_home|lq14_return_at"] = A("hand"),
  -- quest things picked up by walking over them: A, as every other find
  ["sq08.p1|sq08_p1"] = A("item"), ["sq08.p2|sq08_p2"] = A("item"), ["sq08.p3|sq08_p3"] = A("item"),
  ["sq19.s1|sq19_s1"] = A("item"), ["sq19.s2|sq19_s2"] = A("item"), ["sq19.s3|sq19_s3"] = A("item"),
  ["sq26.moss1|sq26_m1"] = A("item"), ["sq26.moss2|sq26_m2"] = A("item"), ["sq26.moss3|sq26_m3"] = A("item"),
  ["sq29.bloom1|sq29_b1"] = A("item"), ["sq29.bloom2|sq29_b2"] = A("item"), ["sq29.bloom3|sq29_b3"] = A("item"), ["sq29.bloom4|sq29_b4"] = A("item"),
  ["sq30.p1|sq30_p1"] = A("item"), ["sq30.p2|sq30_p2"] = A("item"), ["sq30.p3|sq30_p3"] = A("item"),
  ["sq05.post1|sq05_post1_t"] = A("clue"), ["sq05.post2|sq05_post2_t"] = A("clue"), ["sq05.post3|sq05_post3_t"] = A("clue"),
  ["sq01.deck|sq01_deck"] = A("item"), ["sq34.c1|sq34_rack1"] = A("item"), ["sq34.c2|sq34_rack2"] = A("item"), ["sq34.c3|sq34_rack3"] = A("item"),
  ["sq37.f1|sq37_bin"] = A("item"), ["sq37.f2|sq37_bench"] = A("item"), ["sq37.f3|sq37_box"] = A("item"),
  ["sq41.l1|sq41_l1"] = A("item"), ["sq41.l2|sq41_l2"] = A("item"), ["sq41.l3|sq41_l3"] = A("item"),
  ["sq40.part1|sq40_pin"] = A("item"), ["sq40.part3|sq40_lamp"] = A("item"),
  ["sq39.p1|sq39_p1"] = A("item"), ["sq39.p2|sq39_p2"] = A("item"), ["sq39.p3|sq39_p3"] = A("item"),
  ["hm_surf.whistle|whistle"] = A("item"), ["hm_defog.flock|flock"] = A("clue"), ["sq47.floats|sq47_floats"] = A("item"),
  ["lq01.plant|plant"] = A("clue"),
}

-- Triggers that stay CONTACT events. true = always; { while = { { "ns.flag", want }, ... } } = only while every flag
-- reads `want` (a leader's stop line once beaten, a reveal once seen: then A only - on the person / the thing);
-- area = true: an arrival the registry mistook for an object by its name (no icon, no A).
M.WALK = {
  -- arrivals / first looks named like objects
  ["e17.control|e17_control_in"] = { area = true }, ["e17.intake|e17_intake_in"] = { area = true },
  ["e17.pumps|e17_pumps_in"] = { area = true }, ["e17.tanks|e17_tanks_in"] = { area = true },
  ["i2.oldpump|i2_oldpump_in"] = { area = true }, ["i7.box|i7_box_in"] = { area = true }, ["i8.vault|i8_vault_in"] = { area = true },
  ["lq14k.control|lq14_control_in"] = { area = true }, ["lq14k.fuel|lq14_fuel_in"] = { area = true },
  ["test_ledger.annex_hint|arrive_hint"] = { area = true }, ["lq09.well_top|lq09_crownstep"] = { area = true },
  ["lq04.sluiced|lq04_sluiced"] = { area = true },
  -- an islet's arrival line: the first landing only (it said it again at every step back onto the islet)
  ["lq06.gannet|lq06_gannet"] = { ["while"] = { { "lq06.gannet", false } } }, ["lq06.skerry|lq06_skerry"] = { ["while"] = { { "lq06.skerry", false } } },
  -- walk-on mechanics / story beats on a thing (the scene plays on contact once)
  ["lboard.circle|lboard_circle"] = true,
  ["e1.radio|e1_radio"] = { area = true }, ["p2.relay|p2_relay_t"] = true, ["tw.hoard|tw_hoard"] = true, ["e9.stone|e9_stone"] = true,
  ["e10.ridge_look|e10_ridge_edge"] = { ["while"] = { { "e10.seen_view", false } } },
  ["e13.tank|e13_tank_at"] = { ["while"] = { { "e13.done", false } } },
  ["e14.cage|e14_cage_at"] = { ["while"] = { { "e14.done", false } } },
  -- a leader stops Wes (a battle): contact until beaten, then the leftover line is A on the person
  ["e8.talk_solenne|e8_solenne_stop"] = { ["while"] = { { "e8.beat_solenne", false } } },
  ["i6.talk_sable|i6_sable_stop"] = { ["while"] = { { "i6.beat_sable", false } } },
  ["i7.talk_vesk|i7_vesk_stop"] = { ["while"] = { { "i7.beat_vesk", false } } },
  ["i8.talk_vesk|i8_vesk_stop"] = { ["while"] = { { "i8.beat_vesk", false } } },
  ["lq13.talk_vesk|lq13_vesk_stop"] = { ["while"] = { { "lq13.beat_vesk", false } } },
  ["lq15.talk_fenn|lq15_fenn_stop"] = { ["while"] = { { "lq15.beat_fenn", false } } },
  ["lq03.talk_kilner|kilner_stop"] = { ["while"] = { { "lq03.doors_open", true }, { "lq03.beat_kilner", false } } },
  -- a key door opens on contact once the key is held (the locked line itself is A only: M.A_ONLY)
  ["e3.vault_door|e3_vault_door"] = { ["while"] = { { "e3.key", true }, { "e3.vault_open", false } } },
  ["e3.dig_door|e3_dig_door"] = { ["while"] = { { "e3.jory_free", true }, { "e3.dig_open", false } } },
}

-- future content with no entry: an area whose script name says "locked / closed / shut" is a look at a door (A only)
M.DOOR_WORDS = { "locked", "closed", "_shut$", "^shut$", "gate_line" }
M.AREA_WALK_WORDS = { "no_leave" } -- (the hall's "stay in tonight" stop is an event)

function M.key(t) return tostring(t and t.script) .. "|" .. tostring(t and t.id) end
local function lastWord(t) return ((tostring(t.script):match("([^%.]+)$")) or ""):lower() end

local function holds(list, flag)
  for _, w in ipairs(list or {}) do
    local v = flag and flag(w[1]) and true or false
    if v ~= (w[2] and true or false) then return false end
  end
  return true
end

-- the registry's own reading of a trigger (before our wrap): an object hint or nil
M.origForTrigger = M.origForTrigger or OH.forTrigger
local function regHint(t, rec, c) local ok, h = pcall(M.origForTrigger, t, rec, c); return ok and h or nil end

-- -> "a" | "walk", plus the A-only hint for an area trigger (or false: "make it an area")
-- flag = function("ns.name") -> bool (the + store); nil = static (a `while` entry counts as contact)
function M.mode(t, rec, c, flag)
  if type(t) ~= "table" or type(t.script) ~= "string" then return "walk" end
  if t.walkIn == true then return "walk" end
  if t.walkIn == false then return "a" end
  local k = M.key(t)
  local w = M.WALK[k]
  if w ~= nil then
    if type(w) == "table" and w["while"] then
      if flag == nil or holds(w["while"], flag) then return "walk" end
      return "a"
    end
    return "walk"
  end
  if M.A_ONLY[k] then return "a" end
  if regHint(t, rec, c) then return "a" end
  local name = lastWord(t)
  for _, p in ipairs(M.AREA_WALK_WORDS) do if name:find(p) then return "walk" end end
  for _, p in ipairs(M.DOOR_WORDS) do if name:find(p) then return "a" end end
  return "walk"
end

-- the hint the registry should give (wrap of ObjectHints.forTrigger)
function M.hint(t, rec, c)
  local h = regHint(t, rec, c)
  if type(t) ~= "table" or type(t.script) ~= "string" then return h end
  local k = M.key(t)
  local w = M.WALK[k]
  if type(w) == "table" and w.area then return nil end
  if h then return h end
  if t.walkIn == true then return nil end
  local a = M.A_ONLY[k]
  if not a and t.walkIn ~= false then
    if w ~= nil then return nil end
    local name = lastWord(t)
    for _, p in ipairs(M.AREA_WALK_WORDS) do if name:find(p) then return nil end end
    local door = false
    for _, p in ipairs(M.DOOR_WORDS) do if name:find(p) then door = true end end
    if not door then return nil end
    a = DOOR
  end
  a = a or { icon = "clue" }
  local o = OH.override(a.icon) or { icon = "clue" }
  o.y = OH.TRIGGER_Y
  o.far = a.far
  o.touch = true
  return o
end

-- ---- the walk-in gate (PlusField's trigger loop) --------------------------------------------------------------------
-- now = Wes inside the box this frame (and its `when` holds) -> what the loop should treat as "inside"
function M.gate(pf, t, f, now)
  if not M.ON then return now end
  local inside = pf.inside and pf.inside[t.id]
  local p = f and f.player
  if not now then
    -- the re-arm margin: a box Wes was inside counts until he is M.REARM u clear of it
    if inside and p and type(t.x) == "number" and type(t.z) == "number"
      and math.abs(p.x - t.x) <= (t.w or 8) + M.REARM and math.abs(p.z - t.z) <= (t.d or 8) + M.REARM then
      M.stats.held = M.stats.held + 1
      return true
    end
    return false
  end
  if inside then return true end
  local c = pf.s and pf.s.watcher and pf.s.watcher.content
  local rec = f and f.rec and f.rec.plusRoom
  local store = pf.s and pf.s.store
  local m = M.mode(t, rec, c, store and function(k) return store:flag(k) end or nil)
  if m == "a" then
    M.stats.gated = M.stats.gated + 1
    M.lastGated = M.key(t)
    return false
  end
  M.stats.fired = M.stats.fired + 1
  M.lastFired = M.key(t)
  return true
end

-- ---- install (once; from PlusField.update) ----------------------------------------------------------------------------
function M.install()
  if M._installed then return true end
  M._installed = true
  if OH.forTrigger ~= M.hint then
    M.origForTrigger = OH.forTrigger
    OH.forTrigger = function(t, rec, c) if not M.ON then return M.origForTrigger(t, rec, c) end; return M.hint(t, rec, c) end
    M.stats.wraps = M.stats.wraps + 1
  end
  -- walking into water asks nothing (A facing it does): HmSurf.bump and RoadSea's sea bump both wait HmSurf.BUMP_S
  local okS, HS = pcall(require, "src.colosseum.plus.hm.HmSurf")
  if okS and type(HS) == "table" then M.bumpWas = M.bumpWas or HS.BUMP_S; HS.BUMP_S = math.huge end
  -- the STRENGTH first-time toast: the boulder's icon and the "!" bubble say it
  local okB, S34 = pcall(require, "src.colosseum.plus.hm.Strength34")
  if okB and type(S34) == "table" then M.hintWas = M.hintWas or S34.HINT_S; S34.HINT_S = math.huge end
  -- a LOCKED + door ("The PHENAC PUMP HALL is locked."): said on A facing the door, not on walking into it
  local okP, PF = pcall(require, "src.colosseum.plus.PlusField")
  if okP and type(PF) == "table" and PF.lockedLines and PF.pressA and not M._doorWrapped then
    M._doorWrapped = true
    local oL = PF.lockedLines
    M.origLocked = oL
    PF.lockedLines = function(self, d, f, ...)
      if M.ON and not M.byA then M.stats.doorQuiet = (M.stats.doorQuiet or 0) + 1; return nil end
      return oL(self, d, f, ...)
    end
    local oA = PF.pressA
    PF.pressA = function(self, ...)
      if oA(self, ...) then return true end
      local okD, took = pcall(M.pressDoor, self)
      return okD and took or false
    end
  end
  -- ... and its "?" / "!" / green A (ObjectPrompts' collect and A target, wrapped once)
  local okO, OP = pcall(require, "src.colosseum.plus.ux.ObjectPrompts")
  if okO and type(OP) == "table" and OP.collect and OP.aTarget and not M._opWrapped then
    M._opWrapped = true
    local oC, oT = OP.collect, OP.aTarget
    OP.collect = function(session, f, ...)
      local list = oC(session, f, ...)
      if M.ON and type(list) == "table" then pcall(M.doorEntries, session, f, list) end
      return list
    end
    OP.aTarget = function(session, f, entries, ...)
      local tg = oT(session, f, entries, ...)
      if tg or not M.ON then return tg end
      local okF, d = pcall(M.facingDoor, session.field, f)
      if okF and d then return { kind = "door", ref = d } end
      return nil
    end
  end
  pcall(function() require("src.core.Logger").info("colosseum+ touchtext1: walk-in text gate on (A-only looks, re-arm %d u, SURF bump off, locked doors on A)", M.REARM) end)
  return true
end

-- ---- locked + doors on A ------------------------------------------------------------------------------------------------
M.DOOR_REACH = 18   -- u beyond the door's circle (the building's wall keeps Wes a few units off its doorway)
M.FACE_DEG = 55
local function lockedOf(pf, d, f)
  if d.when == nil or pf:cond(d.when, f) then return nil end
  local o = M.origLocked or pf.lockedLines
  local ok, pages = pcall(o, pf, d, f)
  return ok and pages or nil
end
-- the locked door Wes faces within reach -> door def | nil
function M.facingDoor(pf, f)
  local p = f and f.player
  local set = p and pf:roomSet(f)
  if not set then return nil end
  local best, bd
  for _, d in ipairs(set.doors or {}) do
    if d.when ~= nil and type(d.x) == "number" and type(d.z) == "number" and math.abs((p.y or 0) - (d.y or p.y or 0)) < (d.h or 20) + 10 then
      local dx, dz = d.x - p.x, d.z - p.z
      local dist = math.sqrt(dx * dx + dz * dz) - (d.r or 6)
      if dist <= M.DOOR_REACH then
        local diff = math.abs((math.deg(math.atan2(dx, dz)) - (p.facing or 0) + 540) % 360 - 180)
        if (dist < 1 or diff <= M.FACE_DEG) and (not bd or dist < bd) and lockedOf(pf, d, f) then best, bd = d, dist end
      end
    end
  end
  return best
end
function M.pressDoor(pf)
  local f = pf:field()
  if not (f and f.player and pf:idle(f)) then return false end
  local d = M.facingDoor(pf, f)
  if not d then return false end
  local pages = lockedOf(pf, d, f)
  if not pages then return false end
  local h = pf.hostApiCache or pf:hostApi()
  pf.hostApiCache = h
  pf.lockedShown = (pf.lockedShown or 0) + 1
  M.stats.doorA = (M.stats.doorA or 0) + 1
  h.text(pages, function() end)
  return true
end
-- ObjectPrompts entries for the room's locked + doors (a near-only "?", the "!" and the green A)
function M.doorEntries(session, f, list)
  local pf = session.field
  local set = pf and f and f.player and pf:roomSet(f)
  for _, d in ipairs(set and set.doors or {}) do
    if d.when ~= nil and type(d.x) == "number" and type(d.z) == "number" and lockedOf(pf, d, f) then
      local r = (d.r or 6)
      list[#list + 1] = { src = "door", ref = d, hint = { icon = "clue", y = 30, far = M.DOOR_FAR, touch = true }, cell = "clue",
        x = d.x, z = d.z, y = (d.y or f.player.y or 0) + 30, box = { d.x - r, d.z - r, d.x + r, d.z + r }, live = true, far = M.DOOR_FAR }
    end
  end
end

function M.tick(pf, f) if not M._installed then M.install() end end

function M.describe()
  return ("touchtext1: gated %d held %d fired %d wraps %d doorQuiet %d doorA %d"):format(M.stats.gated, M.stats.held, M.stats.fired, M.stats.wraps,
    M.stats.doorQuiet or 0, M.stats.doorA or 0)
end

return M
