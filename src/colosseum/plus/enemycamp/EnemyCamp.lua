-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ENEMY CAMPS round 1 (COLOSSEUM_PLUS.md 47): the RUSTFANG RING's poacher camps on the open roads.
--
-- LOAD (M.apply, PlusContent.load's "-- camp1" line, after DAYNIGHT's): each camp of enemycamp/CampData joins its road room -
-- a road STOP (its title card, the decor / gathering / outpost keep circle; FLY to it once the camp is cleared: the stop's
-- `fly` is set at run time by M.tick, so the world map's camp marker (town/MapMarks via hm/HmFlyCamps) shows a CLEARED camp
-- only), a FLAT (the level ground), the FLY / arrival entry (legends/LegendEntries key "camp1:<id>", reserved), the people
-- (LOOKOUT on the tower, GATE GUARD on a look-out turn, PATROL on a beat, RING BOSS by the cage; all gone once the boss is
-- beaten), the A triggers (the CAGE, the tower's LADDER) and the world map's camp lines. The road rooms' files stay untouched.
-- RUN TIME (M.tick from PlusBoot's update, "-- camp1"): on a camp's road the structures are built once per segment into the
-- road's own decor list (st.decor, drawn by the road; the camp1 library models + library pieces by reference) with circle
-- colliders (the palisade ring with its gate open, the tower, tents, cargo, the cage) - BikeTune's yards' way; the cage
-- (intact / broken by the save's flag); the CAPTIVE (the species' own disc battle model by reference, idle clip, a slow
-- breath; it steps out of a broken cage); the lookout seated on the tower platform, sweeping his gaze - if Wes walks into
-- his cone he raises the ALARM (scene: the bell, the "!", the boss; the guard's and patrol's sight x1.6, the boss +2 levels);
-- the first-approach REVEAL scene; billboards (campfire smoke and embers, the energy lock's sparks / glow, the ice seal's
-- mist, the break's effect) from RoadPatch.draw3d's "-- camp1" line. The trainers' levels follow the party
-- (PlusBattle.trainerSpec wrapped for "camp1." refs: CampData.levelsFor). A freed captive joins through CampScript (p.camp*).
-- Colosseum+ only: nothing here runs in a vanilla game (PlusBoot / PlusContent are + only).

local D = require("src.colosseum.plus.enemycamp.CampData")

local M = {}
M.stats = { applied = 0, camps = 0, built = 0, colliders = 0, decor = 0, captives = 0, alarms = 0, reveals = 0, scaled = 0, errors = 0, recovered = 0 }
M.ON = true
M.REVEAL_R = 330       -- Wes this near the camp's centre (not cleared): the reveal scene, once per save
M.lastError = nil

local sqrt, sin, cos, rad, deg, atan2, floor, max, min, abs = math.sqrt, math.sin, math.cos, math.rad, math.deg, math.atan2, math.floor, math.max, math.min, math.abs
local function log(s) pcall(function() require("src.core.Logger").info("colosseum+ camp1: %s", s) end) end
M.log = log

local function byId(list, id) for _, e in ipairs(list or {}) do if e.id == id then return e end end end
local function F(id) return D.NS .. "." .. id end

-- ---- LOAD ---------------------------------------------------------------------------------------------------------------
-- the camp's centre in road units (x, z) and the road centre's x there
function M.centre(c, road)
  local T = require("src.colosseum.plus.road.Terrain")
  local rx = T.curve(road.segment.curve or { { 0, 0 } })
  local roadX = rx(c.z)
  return roadX + c.off, c.z, roadX
end

local function notCleared(c) return { flag = F(D.flag(c, "cleared")), is = false } end

function M.place(c, road, roadId)
  local cx, cz, roadX = M.centre(c, road)
  c._roadX, c._cx = roadX, cx
  local function at(u, v) return D.toRoad(c, roadX, u, v) end
  local seg = road.segment
  -- the stop (title card, keep circle; `fly` set at run time once cleared) and the level ground
  seg.stops = seg.stops or {}
  if not byId(seg.stops, "camp1_" .. c.id) then
    seg.stops[#seg.stops + 1] = { id = "camp1_" .. c.id, title = c.title, kind = "camp", x = floor(cx + 0.5), z = cz, r = 215, camp1 = c.id }
  end
  seg.flats = seg.flats or {}
  if not byId(seg.flats, "camp1_" .. c.id) then
    seg.flats[#seg.flats + 1] = { id = "camp1_" .. c.id, x = floor(cx + 0.5), z = cz, r = 180, ramp = 260, y = c.y, road = false, camp1 = c.id }
  end
  -- the FLY / arrival entry: outside the gate, facing the camp
  local LE = require("src.colosseum.plus.legends.LegendEntries")
  local ex, ez = at(-D.R - 60, 0)
  c._fly = LE.add(road, roadId, "camp1:" .. c.id, { floor(ex + 0.5), 0, ez, D.faceToRoad(c, 90) })
  -- the people (gone once the camp is cleared)
  road.npcs = road.npcs or {}
  local P = D.PEOPLE
  local function person(role, extra)
    local id = D.npcId(c, role)
    if byId(road.npcs, id) then return end
    local p = P[role]
    local x, z = at(p.u, p.v)
    local e = { id = id, char = (role == "boss") and c.boss.char or c.team[role].char, x = floor(x + 0.5), y = 0, z = z, f = D.faceToRoad(c, p.f),
      name = F(c.id .. "_" .. role .. "_name"), when = notCleared(c), camp1 = c.id, campRole = role }
    for k, v in pairs(extra or {}) do e[k] = v end
    road.npcs[#road.npcs + 1] = e
    return e
  end
  person("lookout", { talk = F("lookout_" .. c.id) })
  person("guard", { trainer = F(D.trainerId(c, "guard")), sight = P.guard.sight, -- (the generic trainer flow: sight, intro / after / beaten lines)
    routine = { kind = "look", faces = { D.faceToRoad(c, P.guard.look[1]), D.faceToRoad(c, P.guard.look[2]), D.faceToRoad(c, P.guard.look[3]) }, every = 3 } })
  do
    local pts = {}
    for _, q in ipairs(P.patrol.pts) do local x, z = at(q[1], q[2]); pts[#pts + 1] = { floor(x + 0.5), z } end
    person("patrol", { trainer = F(D.trainerId(c, "patrol")), sight = P.patrol.sight,
      routine = { kind = "walk", pts = pts, pause = { 1.5, 3 }, speed = 20 } })
  end
  person("boss", { talk = F("boss_" .. c.id) })
  -- the A triggers: the cage (its front), the tower's ladder
  road.triggers = road.triggers or {}
  if not byId(road.triggers, "camp1_cage_" .. c.id) then
    local x, z = at(D.CAGE_AT[1] - 26, D.CAGE_AT[2])
    road.triggers[#road.triggers + 1] = { id = "camp1_cage_" .. c.id, x = floor(x + 0.5), y = 0, z = z, w = 22, d = 30, h = 4000, script = F("cage_" .. c.id),
      when = { flag = F(D.flag(c, "claimed")), is = false }, uxHint = { icon = "clue" }, camp1 = c.id }
    local lx, lz = at(P.ladder.u, P.ladder.v)
    road.triggers[#road.triggers + 1] = { id = "camp1_ladder_" .. c.id, x = floor(lx + 0.5), y = 0, z = lz, w = 14, d = 14, h = 4000, script = F("lookout_" .. c.id),
      when = { all = { notCleared(c), { flag = F("beat_" .. D.trainerId(c, "lookout")), is = false } } }, uxHint = { icon = "clue" }, camp1 = c.id }
  end
  M.stats.camps = M.stats.camps + 1
  return true
end

function M.apply(c)
  if type(c) ~= "table" or type(c.rooms) ~= "table" then return 0 end
  if not (c.quests and c.quests[D.NS]) then
    c.warnings = c.warnings or {}
    c.warnings[#c.warnings + 1] = "camp1: the camp1 quest is not loaded (a partial content): no camps"
    return 0
  end
  local n = 0
  for _, cp in ipairs(D.CAMPS) do
    local road = c.rooms[cp.road]
    if road and type(road.segment) == "table" then
      local ok, err = pcall(M.place, cp, road, cp.road)
      if ok then n = n + 1 else c.errors[#c.errors + 1] = ("camp1 %s: %s"):format(cp.id, tostring(err)); M.stats.errors = M.stats.errors + 1 end
    else
      c.warnings = c.warnings or {}
      c.warnings[#c.warnings + 1] = "camp1: " .. cp.id .. " skipped (road " .. tostring(cp.road) .. " not loaded)"
    end
  end
  -- the journal / quest markers: each step's spot is the camp's real place on its road
  for _, stp in ipairs(c.quests[D.NS].steps or {}) do
    local cp = D.BY_ID[tostring(stp.id):gsub("^free_", "")]
    if cp and cp._cx and type(stp.where) == "table" then stp.where.x = floor(cp._cx + 0.5); stp.where.z = cp.z end
  end
  -- the world map's camp lines (town/MapMarks reads mapmarks.camp_<stop id>)
  local en = c.text and c.text.en
  if en then
    en.mapmarks = en.mapmarks or {}
    for _, cp in ipairs(D.CAMPS) do
      local k = "camp_camp1_" .. cp.id
      if en.mapmarks[k] == nil then en.mapmarks[k] = { cp.title .. " (CLEARED)", "The RUSTFANG RING's camp on", cp.roadName .. ". Freed: " .. cp.captive.name .. "." } end
    end
  end
  M.stats.applied = M.stats.applied + 1
  return n
end

-- ---- RUN TIME -----------------------------------------------------------------------------------------------------------
M.session = nil
local function store() local s = M.session; return s and s.store end
function M.flag(c, what) local st = store(); return st and st:flag(F(D.flag(c, what))) or false end
local function partyOf(f) local s = f and f.scripts and f.scripts.shop; return s and s.st and s.st.party or nil end

function M.install(session)
  M.session = session
  if M._installed then return end
  M._installed = true
  -- the camps' trainers follow the party (CampData.levelsFor: role offsets, the camp's band, the alarm)
  local okB, B = pcall(require, "src.colosseum.plus.PlusBattle")
  if okB and type(B) == "table" and type(B.trainerSpec) == "function" then
    local oS = B.trainerSpec
    B.trainerSpec = function(ref, t, nameText, ...)
      local spec = oS(ref, t, nameText, ...)
      if type(ref) == "string" and ref:match("^camp1%.") then pcall(M.scale, spec, t) end
      return spec
    end
  end
end

-- camp2: THROW AT A CAGE (BUILD's throw, plus/outpost/OutpostThrow): registered in OutpostThrow.TARGETS once that hook exists
-- (asked of the BUILD agent; until then cages break through A only). fn(f, o) at a landing: a cleared camp's unbroken cage within
-- THROW_R of the landing and a thrown POKeMON of a breaking type -> the break scene starts with that POKeMON (camp1.throw_<id>);
-- fn(f, nil, "can", x, z): is there such a cage near (x, z)? (lets a throw happen on a road without an outpost field).
M.THROW_R = 48
function M.throwTarget(f, o, mode, x, z)
  local rt = M.rt
  if not (rt and rt.f == f) then return false end
  local px, pz = x or (o and o.tx), z or (o and o.tz)
  if not px then return false end
  for id, k in pairs(rt.camps) do
    local c = k.c
    if M.flag(c, "cleared") and not M.flag(c, "broken") then
      local cx, _, cz = k.ground(D.CAGE_AT[1], D.CAGE_AT[2])
      if (px - cx) ^ 2 + (pz - cz) ^ 2 < M.THROW_R * M.THROW_R then
        if mode == "can" then return true end
        local okT, t = pcall(function() return require("src.colosseum.plus.puzzle.TypePuzzle").speciesTypes(f, o.member.species) end)
        if okT and D.breaker(c.cage, t) and M.session and M.session.runner then
          o.targetSecs = 6 -- (it stands by the cage while the break scene plays)
          M.session.runner:start("camp1.throw_" .. c.id, { interactive = true, arg = { member = o.member } })
          M.stats.throws = (M.stats.throws or 0) + 1
          return true
        elseif okT and M.session then -- csys2: a thrown POKeMON that cannot break this cage says so (it fell to the outpost's "found nothing to work here")
          o.targetSecs = 2.5
          local line = M.throwCantLine(c, o.member)
          pcall(function() M.session:toast(line, 4) end)
          M.stats.throwCant = (M.stats.throwCant or 0) + 1
          return true
        end
      end
    end
  end
  return false
end
-- csys2: the line for a thrown POKeMON whose type cannot break camp c's cage (text camp1.throw_cant; the cage's types)
function M.throwCantLine(c, member)
  local cage = D.CAGES[c.cage] and D.CAGES[c.cage].name or "cage"
  local s
  pcall(function()
    local se = M.session
    local content = se and ((se.watcher and se.watcher.content) or se.content)
    local t = require("src.colosseum.plus.PlusContent").text(content, "camp1", "throw_cant", "en")
    s = type(t) == "table" and table.concat(t, " ") or t
  end)
  s = s or "{helper} can't break the {cage}. A {types}-type POKeMON could break it open."
  local nm = tostring(member and member.name or "POKeMON"):upper()
  return (s:gsub("{helper}", nm):gsub("{cage}", cage):gsub("{types}", D.typeWords(c.cage)))
end

-- csys2: CHOOSING what to throw on a camp road with no outpost field. The outpost's input (outpost/Outpost) handles G / the
-- POKeMON chip / the THROW button only on a road with an outpost; on any other road only a right click / pad LB / B threw,
-- always the lead. Here (wrapped once, outermost): G and pad R3 (right stick) cycle the POKeMON, a tap on the chip cycles,
-- a tap on THROW throws - only while a camp's cage can take a throw from where Wes stands (OutpostThrow.targetsCan).
function M.camRoadThrow(f)
  local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]
  if not (OP and OP.ON and not OP.st and f and OP.road and OP.road(f)) then return false end
  if OP.quietField and OP.quietField(f) then return false end
  local OT = package.loaded["src.colosseum.plus.outpost.OutpostThrow"]
  if not (OT and (OT.out or OT.targetsCan(f))) then return false end
  return true, OT
end
function M.hookThrowInput()
  local OP = package.loaded["src.colosseum.plus.outpost.Outpost"]
  if not (type(OP) == "table" and OP.keypressed and OP.touchpressed and OP.gamepadpressed) or OP._csys2camp then return OP and OP._csys2camp or false end
  OP._csys2camp = true
  local function fieldOf(session) return session and session.field and session.field:field() end
  local oK, oP, oT = OP.keypressed, OP.gamepadpressed, OP.touchpressed
  OP.keypressed = function(session, key, ...)
    if key == "g" and not M.OFF then local f = fieldOf(session); local ok, OT = M.camRoadThrow(f); if ok then OT.cycle(f); M.stats.cycles = (M.stats.cycles or 0) + 1; return true end end
    return oK(session, key, ...)
  end
  OP.gamepadpressed = function(session, b, ...)
    if b == "rightstick" and not M.OFF then local f = fieldOf(session); local ok, OT = M.camRoadThrow(f); if ok then OT.cycle(f); M.stats.cycles = (M.stats.cycles or 0) + 1; return true end end
    return oP(session, b, ...)
  end
  OP.touchpressed = function(session, id, x, y, ...)
    if not M.OFF then
      local f = fieldOf(session); local ok, OT = M.camRoadThrow(f)
      if ok then
        local function inR(r) return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] end
        if inR(OT.throwRect) then return OT.request(f, id == "mouse" and "mouse" or "touch") end
        if inR(OT.chipRect) then OT.cycle(f); M.stats.cycles = (M.stats.cycles or 0) + 1; return true end
      end
    end
    return oT(session, id, x, y, ...)
  end
  log("throw input on camp roads (G / R3 / chip / THROW) wrapped over outpost/Outpost")
  return true
end

function M.hookThrow() -- (BUILD r3's hook: fn(f, o, what, x, z), what = "can" before a throw / "land" at the landing)
  pcall(M.hookThrowInput) -- csys2
  local okO, OT = pcall(require, "src.colosseum.plus.outpost.OutpostThrow")
  if not (okO and type(OT) == "table" and type(OT.TARGETS) == "table") then return false end
  for _, fn in ipairs(OT.TARGETS) do if fn == M.throwTarget then return true end end
  OT.TARGETS[#OT.TARGETS + 1] = M.throwTarget
  log("throw target registered with OutpostThrow.TARGETS")
  return true
end

function M.scale(spec, t)
  local c = t and t.camp and D.BY_ID[t.camp]
  if not (c and spec and spec.mons) then return end
  local s = M.session
  local f = s and s.field and s.field:field()
  local base = D.partyLevel(partyOf(f))
  local lv = D.levelsFor(c, t.role or "guard", base, #spec.mons, M.flag(c, "alarm"))
  for i, m in ipairs(spec.mons) do m.level = lv[i] or m.level end
  M.stats.scaled = M.stats.scaled + 1
  M.lastScale = { ref = spec.ref, base = base, levels = lv }
end

-- the camp state of the road on screen: { st, f, camps = { [id] = { c, decor, cageA, cageB, captive, ... } } }
M.rt = nil

local function roadState(f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and st.isSegment and st.frame and st.coll then return st end
  return nil
end

local function campsOn(roomName)
  local out = {}
  for _, c in ipairs(D.CAMPS) do if c.road == roomName then out[#out + 1] = c end end
  return out
end

local function removeActor(f, a)
  if not (f and a) then return end
  for i = #(f.npcs or {}), 1, -1 do if f.npcs[i] == a then table.remove(f.npcs, i) end end
end

function M.release(f)
  local rt = M.rt
  if rt then for _, k in pairs(rt.camps or {}) do removeActor(rt.f, k.captive) end end
  M.rt = nil
end

-- camp2: THE GAME'S OWN FIELD SIZE of a species - the walking-POKeMON follower's body (follow/Follow.build: the disc's field
-- walker where the species has one, else its battle model at the follower's scale, Follow.scaleFor) - so a captive, a breaker
-- and anything a camp spawns stands as big as that POKeMON walks beside Wes. -> body, apparent height (u)
M.sizes = {}
local bodies = setmetatable({}, { __mode = "k" })
function M.monBody(f, species)
  local F = require("src.colosseum.follow.Follow")
  local ok, body = pcall(F.build, f, { species = species, pid = 0 })
  if not (ok and body and body.actor) then return nil, nil end
  local H = (body.rig and body.rig.height or 8) * (body.scale or 1)
  M.sizes[species] = H
  return body, H
end
-- a battle-model actor (hm/HmAnim's helper) drawn at the species' field size
function M.fitActor(f, a, species)
  if not (a and a.m) then return false end
  local _, H = M.monBody(f, species)
  local rec = a.m.rec
  local hb = (rec and rec.bmax and rec.bmin) and (rec.bmax[2] - rec.bmin[2]) or nil
  if not (H and hb and hb > 0.5) then return false end
  local k = H / hb
  a.campFit = k
  a.world = function(self)
    local r = rad(self.facing or 0)
    local cc, sn = cos(r) * k, sin(r) * k
    return { cc, 0, sn, self.x, 0, k, 0, self.y, -sn, 0, cc, self.z, 0, 0, 0, 1 }
  end
  return true
end

-- the captive: the follower body of its species (its own disc model, idle), at the field size
local function captiveActor(f, species, x, y, z, face)
  local F = require("src.colosseum.follow.Follow")
  local body, H = M.monBody(f, species)
  if not body then return nil, "no follower body" end
  local a = body.actor
  a.x, a.y, a.z, a.facing = x, y, z, face or 0
  pcall(function() if body.disc then a:setRole("idle") end end)
  a.campScale, a.campBreath, a.campBody, a.campH = body.scale or 1, 1, body, H
  a.world = function(self)
    local b = self.campBody
    local lift = b.disc and 0 or (-(b.ground or 0) + (b.hover or 0))
    return F.matrix(self.x, self.y, self.z, self.facing or 0, 0, 0, 0, self.campScale * (self.campBreath or 1), 1, 1, lift)
  end
  a.radius = 0
  a.campCaptive = species
  return a
end
-- build one road's camps (structures, colliders, cage, captive) once per segment state
function M.build(st, f, session)
  local rt = { st = st, f = f, camps = {}, t = 0 }
  M.rt = rt
  local content = session and session.watcher and session.watcher.content
  local RD = require("src.colosseum.plus.road.RoadDecor")
  local fr = st.frame
  for _, c in ipairs(campsOn(f.rec and f.rec.name)) do
    local road = content and content.rooms[c.road]
    if road and not c._cx then pcall(M.place, c, road, c.road) end
    local roadX = c._roadX or 0
    local k = { c = c, decor = {}, fx = {}, sweep = 1, sweepT = 0 }
    rt.camps[c.id] = k
    local function W(u, v) local x, z = D.toRoad(c, roadX, u, v); return fr:toWorld(x, z) end
    local function put(ref, u, v, fl, scale)
      local x, z = D.toRoad(c, roadX, u, v)
      local a = RD.place(st, f, content, ref, x, z, D.faceToRoad(c, fl or 0), scale or 1, false)
      if a then k.decor[#k.decor + 1] = a; M.stats.decor = M.stats.decor + 1 end
      return a
    end
    local function circle(u, v, r) local wx, wz = W(u, v); st.coll:addCircle(wx, wz, r); M.stats.colliders = M.stats.colliders + 1 end
    -- the palisade ring and its gate
    for _, p in ipairs(D.palisade()) do put("camp1.palisade", p.u, p.v, p.f, 1) end
    for _, q in ipairs(D.ringColliders(8)) do circle(q[1], q[2], q[3]) end
    put("camp1.gate", D.GATE_AT[1], D.GATE_AT[2], 270, 1)
    for _, s in ipairs({ -1, 1 }) do circle(D.GATE_AT[1], s * 21, 4) end
    -- the camp's structures and its biome dressing
    k.cloths = {}
    for _, L in ipairs(D.LAYOUT) do
      put(L[1], L[2], L[3], L[4], L[5])
      if L[1] == "camp1.banner" then -- camp2: its cloth, swayed by the wind (M.tick)
        local cl = put("camp1.banner_cloth", L[2], L[3], L[4], 1)
        if cl then cl.campPhase = #k.cloths * 1.7 + L[3] * 0.01; k.cloths[#k.cloths + 1] = cl end
      end
      for _, q in ipairs(L.coll or {}) do circle(L[2] + q[1], L[3] + q[2], q[3]) end
    end
    for _, L in ipairs(D.DRESS[c.dress] or {}) do
      put(L[1], L[2], L[3], L[4], L[5])
      if L.solid ~= false then circle(L[2], L[3], 8 * (L[5] or 1)) end
    end
    -- the cage: intact and broken (one shown by the save's flag), its colliders while intact
    local cg = D.CAGES[c.cage]
    k.cageA = put(cg.piece, D.CAGE_AT[1], D.CAGE_AT[2], D.CAGE_FACE, 1)
    k.cageB = put(cg.done, D.CAGE_AT[1], D.CAGE_AT[2], D.CAGE_FACE, 1)
    k.cageColl = {}
    for _, q in ipairs(D.cageColliders()) do
      local wx, wz = W(q[1], q[2])
      st.coll:addCircle(wx, wz, q[3])
      local cc = st.coll.circles and st.coll.circles[#st.coll.circles]
      if cc then cc.r0, cc.x0 = cc.r, cc.x; k.cageColl[#k.cageColl + 1] = cc end
    end
    -- the captive in the cage
    do
      local wx, wz = W(D.CAGE_AT[1], D.CAGE_AT[2])
      local y = st.coll:sample(wx, wz) + (({ wood = 1, iron = 2.6, energy = 2.6, ice = 3.5 })[c.cage] or 3) -- (the pen's straw / the cages' floors / the ice plinth)
      local ok, a = pcall(captiveActor, f, c.captive.species, wx, y, wz, fr:facingToWorld(D.faceToRoad(c, 270)))
      if ok and a then
        k.captive, k.capY, k.capHome = a, y, { wx, wz }
        f.npcs[#f.npcs + 1] = a
        M.stats.captives = M.stats.captives + 1
        log(("%s: captive %s at the field size: %.1f u tall (Wes ~17.5)"):format(c.id, tostring(c.captive.name), a.campH or -1))
      else log(("%s: no captive model (%s)"):format(c.id, tostring(a))) end
    end
    k.ground = function(u, v) local wx, wz = W(u, v); return wx, st.coll:sample(wx, wz), wz end
    k.W = W
    M.stats.built = M.stats.built + 1
    log(("%s on %s: %d pieces, captive %s"):format(c.id, c.road, #k.decor, tostring(k.captive ~= nil)))
  end
  return rt
end

-- the lookout's cone (pure: tests): is Wes at (px, pz) seen by a lookout at (lx, lz) facing `face` (deg)?
function M.inCone(lx, lz, face, px, pz, range, cone)
  local dx, dz = px - lx, pz - lz
  local d = sqrt(dx * dx + dz * dz)
  if d > (range or 230) then return false end
  local b = deg(atan2(dx, dz))
  local diff = (b - (face or 0) + 540) % 360 - 180
  return abs(diff) <= (cone or 30)
end

local function busy(session, f)
  if f.battle or (f.events and (f.events.box or f.events.choiceBox or f.events.phase)) then return true end
  local r = session.runner
  return r and r.busy and r:busy() or false
end

function M.tick(session, f, dt)
  if not M.ON then return end
  M.session = session
  if not M.throwHooked then M.throwHooked = M.hookThrow() end
  if not M._throwInput then local okI, r = pcall(M.hookThrowInput); M._throwInput = okI and r or nil end -- csys2
  if not f then return end
  local st = roadState(f)
  if not st or #campsOn(f.rec and f.rec.name) == 0 then
    if M.rt then M.release(f) end
    return
  end
  if not M.rt or M.rt.st ~= st or M.rt.f ~= f then
    if M.rt then M.release(M.rt.f) end
    local ok, err = pcall(M.build, st, f, session)
    if not ok then M.stats.errors = M.stats.errors + 1; M.lastError = tostring(err); log("build: " .. tostring(err)); M.rt = { st = st, f = f, camps = {}, t = 0 }; return end
  end
  local rt = M.rt
  rt.t = rt.t + dt
  local s = session.store
  local idx = session.field and session.field.npcIndex or {}
  local p = f.player
  for id, k in pairs(rt.camps) do
    local c = k.c
    local cleared, broken, claimed = M.flag(c, "cleared"), M.flag(c, "broken"), M.flag(c, "claimed")
    -- the cage: intact / broken; its colliders parked once broken (moved away, BikeTune's way)
    if k.cageA then k.cageA.hidden = broken or nil end
    if k.cageB then k.cageB.hidden = (not broken) or nil end
    for _, cc in ipairs(k.cageColl or {}) do if broken then cc.x = (cc.x0 or cc.x) + 1e6 else cc.x = cc.x0 or cc.x end end
    -- the captive: breathing in the cage; out while it is being freed; gone once it joined
    local a = k.captive
    if a then
      local fr = M.freeing and M.freeing.id == c.id and M.freeing or nil
      if claimed and not fr then a.hidden = true
      elseif fr then
        fr.t = (fr.t or 0) + dt
        local u = min(1, fr.t / 1.4)
        local hx, hz = k.capHome[1], k.capHome[2]
        local tx, tz = k.W(D.CAGE_AT[1] - 40, D.CAGE_AT[2])
        a.x, a.z = hx + (tx - hx) * u, hz + (tz - hz) * u
        a.y = st.coll:sample(a.x, a.z) + abs(sin(u * math.pi * 3)) * 4 * (1 - u)
        a.facing = deg(atan2(tx - hx, tz - hz))
        if fr.joined then fr.fade = (fr.fade or 1) - dt * 2; a.campBreath = max(0.01, fr.fade); if fr.fade <= 0 then a.hidden = true end
        else a.hidden = nil; a.campBreath = 1 end
      else
        a.hidden = nil
        a.campBreath = 1 + 0.03 * sin(rt.t * 1.7)
        a.x, a.z = k.capHome[1], k.capHome[2]
        a.y = k.capY + (broken and 0 or 0)
      end
    end
    -- the lookout on the tower platform, sweeping his gaze; the ALARM when Wes walks into his cone
    local la = idx[D.npcId(c, "lookout")]
    if la and not cleared then
      local tx, ty, tz = k.ground(D.TOWER_AT[1] - 8, D.TOWER_AT[2]) -- (the platform's front edge, by the ladder: clear of the tower's ground collider)
      la.x, la.z, la.y = tx, tz, ty + D.TOWER_H + 1.2
      la.lifeSeat = true
      local beat = s:flag(F("beat_" .. D.trainerId(c, "lookout")))
      local L = D.PEOPLE.lookout
      if not beat then
        k.sweepT = k.sweepT + dt
        if k.sweepT > L.every then k.sweepT = 0; k.sweep = k.sweep % #L.sweep + 1 end
        local want = st.frame:facingToWorld(D.faceToRoad(c, L.sweep[k.sweep]))
        local diff = (want - (la.facing or 0) + 540) % 360 - 180
        la.facing = ((la.facing or 0) + max(-90 * dt, min(90 * dt, diff))) % 360
        local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
        local onFoot = not (RP and RP.state == st and st.mode == "ride")
        -- (only once the camp was revealed - its scene first - and not in the first seconds after arriving on the road)
        if busy(session, f) then k.calm = 0 else k.calm = (k.calm or 0) + dt end -- (2.5 s of free walking after any line / scene)
        if p and onFoot and rt.t > 4 and (k.calm or 0) > 2.5 and s:flag(F(D.flag(c, "seen"))) and not s:flag(F(D.flag(c, "alarm"))) and not busy(session, f)
          and M.inCone(la.x, la.z, la.facing, p.x, p.z, L.sight, L.cone) then
          M.stats.alarms = M.stats.alarms + 1
          log(("%s: ALARM (Wes seen from the tower)"):format(c.id))
          session.runner:start(F("alarm_" .. c.id), { interactive = true })
        end
      end
    end
    -- on alert: the guard and the patrol see farther
    do
      local set = session.field.roomSet and session.field:roomSet(f)
      local alarm = s:flag(F(D.flag(c, "alarm")))
      for _, role in ipairs({ "guard", "patrol" }) do
        local e = set and byId(set.npcs, D.npcId(c, role))
        local want = floor(D.PEOPLE[role].sight * (alarm and D.ALARM_SIGHT or 1))
        if e and e.sight ~= want then e.sight = want end
      end
    end
    -- the first approach: the reveal scene (once per save, not on the bike's way past: on foot or riding slow)
    if p and not cleared and not s:flag(F(D.flag(c, "seen"))) and not busy(session, f) then
      local cx, _, cz = k.ground(0, 0)
      if (p.x - cx) ^ 2 + (p.z - cz) ^ 2 < M.REVEAL_R * M.REVEAL_R then
        M.stats.reveals = M.stats.reveals + 1
        session.runner:start(F("reveal_" .. c.id), { interactive = true })
      end
    end
    -- the cleared camp: FLY to it (the world map's camp marker)
    do
      local content = session.watcher and session.watcher.content
      local road = content and content.rooms[c.road]
      local stop = road and road.segment and byId(road.segment.stops, "camp1_" .. c.id)
      if stop then stop.fly = cleared and c._fly or nil end
    end
    -- effects: campfire smoke + embers, the energy lock's sparks, the ice seal's mist
    k.fxT = (k.fxT or 0) + dt
    if k.fxT > 0.12 then
      k.fxT = 0
      local x, y, z = k.ground(D.CAMPFIRE_AT[1], D.CAMPFIRE_AT[2])
      local list = k.fx
      if #list < 120 then
        local FX9 = package.loaded["src.colosseum.plus.fx.FieldFx"] -- cpfxp2: the camp's fire is drawn from the clock (FieldFx.campfire): no dots made for it
        if not (FX9 and FX9.on()) then -- cpfxp2
        list[#list + 1] = { x = x + (math.random() - 0.5) * 3, y = y + 6, z = z + (math.random() - 0.5) * 3, vy = 12, vx = 2, t = 0, life = 2.6, col = { 0.42, 0.4, 0.38 }, size = 6, grow = 1.6 }
        list[#list + 1] = { x = x, y = y + 3, z = z, vy = 16, vx = (math.random() - 0.5) * 6, vz = (math.random() - 0.5) * 6, t = 0, life = 0.7, col = { 1, 0.55, 0.15 }, size = 3.2, add = true }
        end -- cpfxp2
        if not broken then
          local gx, gy, gz = k.ground(D.CAGE_AT[1], D.CAGE_AT[2])
          if c.cage == "energy" then
            local q = ({ { -15, -13 }, { 15, -13 }, { 15, 13 }, { -15, 13 } })[math.random(1, 4)]
            local ex, ey, ez = k.ground(D.CAGE_AT[1] + q[1], D.CAGE_AT[2] + q[2])
            list[#list + 1] = { x = ex, y = ey + 6 + math.random() * 16, z = ez, vy = 0, t = 0, life = 0.18, col = { 0.6, 0.95, 1 }, size = 1.6 + math.random() * 1.4, add = true }
            if math.random() < 0.35 then M.arc(k, D.CAGE_AT[1] + q[1], D.CAGE_AT[2] + q[2], 4 + math.random() * 16, 0.12, { 0.55, 0.92, 1 }) end -- (a small hum arc on a post)
          elseif c.cage == "ice" and math.random() < 0.5 then
            list[#list + 1] = { x = gx + (math.random() - 0.5) * 30, y = gy + 4, z = gz + (math.random() - 0.5) * 26, vy = 2, t = 0, life = 1.4, col = { 0.85, 0.95, 1 }, size = 2.4, grow = 0.8, faint = 0.22 }
          end
        end
      end
    end
    if k.burn then
      k.burn.t = k.burn.t - dt
      k.burn.acc = (k.burn.acc or 0) + dt
      if k.burn.t <= 0 then k.burn = nil elseif k.burn.acc > 0.06 then local kind = k.burn.kind; k.burn.acc = 0; local keepB = k.burn; M.burst(c.id, kind, 5); k.burn = keepB end
    end
    -- camp2: the banners' cloth in the wind (a shear from the crossbar down, gusting)
    for _, cl in ipairs(k.cloths or {}) do
      local t = rt.t + (cl.campPhase or 0)
      local gust = 0.55 + 0.45 * sin(t * 0.37)
      cl.campA = 0.05 * sin(t * 2.3) * gust
      cl.campB = (0.10 + 0.07 * sin(t * 3.1 + 0.8)) * gust
      if not cl.campWind then
        cl.campWind = true
        cl.world = function(self)
          local r = rad(self.facing or 0)
          local c0, s0 = cos(r), sin(r)
          local a, b, H = self.campA or 0, self.campB or 0, 34.4
          return { c0, -a * c0 - b * s0, s0, self.x + c0 * a * H + s0 * b * H,
                   0, 1, 0, self.y,
                   -s0, a * s0 - b * c0, c0, self.z - s0 * a * H + c0 * b * H,
                   0, 0, 0, 1 }
        end
      end
    end
    local arcs = {}
    for _, a in ipairs(k.arcs or {}) do a.t = a.t + dt; if a.t < a.life then arcs[#arcs + 1] = a end end
    k.arcs = arcs
    local keep = {}
    for _, e in ipairs(k.fx) do
      e.t = e.t + dt
      if e.g then e.vy = e.vy - e.g * dt; local _, gy = k.ground(0, 0); if e.y < gy + 0.5 then e.y, e.vy, e.vx, e.vz = gy + 0.5, 0, (e.vx or 0) * 0.5, (e.vz or 0) * 0.5 end end
      e.x, e.y, e.z = e.x + (e.vx or 0) * dt, e.y + (e.vy or 0) * dt, e.z + (e.vz or 0) * dt
      if e.t < e.life then keep[#keep + 1] = e end
    end
    k.fx = keep
  end
  -- a claim interrupted (the game closed between the gift and the flag): finished on the next load
  M.recoverPending(session, f)
end

-- a captive's gift is written in two steps (camp1.<id>_pending = true, the POKeMON given, then <id>_claimed = true and
-- the pending flag cleared); a load that finds pending without claimed checks the party / PC for the camp's member and
-- gives it only if it is not there (never twice, never lost)
function M.recoverPending(session, f)
  local s = session and session.store
  if not (s and f) then return end
  for _, c in ipairs(D.CAMPS) do
    if s:flag(F(D.flag(c, "pending"))) and not s:flag(F(D.flag(c, "claimed"))) then
      local have = M.findMember(f, c.id)
      if not have then
        local okG = pcall(M.give, f, c, s)
        log(("%s: pending claim re-given (%s)"):format(c.id, tostring(okG)))
      end
      s:setFlag(F(D.flag(c, "claimed")), true)
      s:setFlag(F(D.flag(c, "pending")), false)
      pcall(s.save, s)
      M.stats.recovered = M.stats.recovered + 1
    end
  end
end

function M.findMember(f, campId)
  local shop = f and f.scripts and f.scripts.shop
  local stt = shop and shop.st
  if not stt then return nil end
  for _, m in ipairs(stt.party or {}) do if type(m) == "table" and m.campId == campId then return m, "party" end end
  for _, m in ipairs(stt.box19 or {}) do if type(m) == "table" and m.campId == campId then return m, "pc" end end
  local okP, Pc = pcall(require, "src.colosseum.field.Pc33")
  if okP and Pc and Pc.boxes then
    local okB, bx = pcall(Pc.boxes, stt)
    for _, box in ipairs(okB and bx or {}) do for _, m in pairs(box) do if type(m) == "table" and m.campId == campId then return m, "pc" end end end
  end
  return nil
end

-- the freed POKeMON as a party member: level, moves, its memo ("Freed at <camp>"), the LIBERTY MARK, a Shadow's id
function M.member(f, c, level)
  local FP = require("src.colosseum.field.FieldParty")
  local m = FP.member(f, c.captive.species, level)
  if not m then return nil end
  pcall(function() require("src.colosseum.field.Gift26").fill(f, m) end)
  m.metLevel = level
  m.campId = c.id
  m.campMemo = ("Freed at %s."):format(c.title)
  m.marks = m.marks or {}
  m.marks[#m.marks + 1] = D.MARK
  m.campMark = D.MARK
  if c.captive.shadow then
    local PS = require("src.colosseum.plus.PlusShadow")
    m.shadow = PS.idOf(c.captive.shadow)
  end
  return m
end

-- give the member: the party, or the PC when six are along -> "party" | "pc" | nil
function M.give(f, c, s)
  local shop = f and f.scripts and f.scripts.shop
  local stt = shop and shop.st
  if not stt then return nil end
  local base = D.partyLevel(stt.party)
  local lv = D.captiveLevel(c, base)
  local m = M.member(f, c, lv)
  if not m then return nil end
  local where
  if #(stt.party or {}) >= 6 then
    stt.box19 = stt.box19 or {}
    stt.box19[#stt.box19 + 1] = m
    where = "pc"
  else
    stt.party[#stt.party + 1] = m
    where = "party"
  end
  pcall(shop.save, shop)
  if c.captive.shadow and s then s:setFlag("shadow.snag_" .. c.captive.shadow, true) end
  M.lastGift = { id = c.id, species = m.species, level = lv, where = where, shadow = m.shadow }
  log(("%s: %s Lv %d joined (%s)%s"):format(c.id, tostring(m.name), lv, where, m.shadow and (" shadow " .. tostring(m.shadow)) or ""))
  return where, m
end

-- ---- drawing (RoadPatch.draw3d's "-- camp1" line: inside the road's 3D pass) -------------------------------------------
local function proj(vp, x, y, z)
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 0.05 then return nil end
  local G = love.graphics
  local cv = G.getCanvas()
  local W, Hh
  if cv and cv.getDimensions then W, Hh = cv:getDimensions() else W, Hh = G.getDimensions() end
  return (cx / cw * 0.5 + 0.5) * W, (0.5 - cy / cw * 0.5) * Hh, cw
end
function M.draw3d(st, f, vp, view, opts)
  local rt = M.rt
  if not (rt and rt.st == st and rt.f == f) then return end
  local okF, FW = pcall(require, "src.colosseum.follow.Follow")
  if not (okF and FW and FW.billboard) then return end
  local G = love.graphics
  G.push("all")
  G.setDepthMode("lequal", false)
  local FX9 = require("src.colosseum.plus.fx.FieldFx") -- cpfxp2: the camp's fire, the locks' sparks, the break's flames / chips / leaves through the painter
  local new = FX9.on() -- cpfxp2
  for _, k in pairs(rt.camps) do
    if new then -- cpfxp2
      if not k.fireAt then local x, y, z = k.ground(D.CAMPFIRE_AT[1], D.CAMPFIRE_AT[2]); k.fireAt = { x, y + 1, z } end -- cpfxp2
      local q, p = k.fireAt, f.player -- cpfxp2
      if p and (p.x - q[1]) ^ 2 + (p.z - q[3]) ^ 2 < 1000 * 1000 then FX9.campfire(q[1], q[2], q[3], rt.t or 0, 1) end -- cpfxp2
      FX9.list(k.fx) -- cpfxp2
      for _, a in ipairs(k.arcs or {}) do FX9.arc(a.pts, a.col, 1 - a.t / a.life) end -- cpfxp2: inside the picture, not over it
    end -- cpfxp2
    for _, e in ipairs(new and FX9.NONE or k.fx or {}) do -- cpfxp2 (was k.fx or {})
      local u = e.t / e.life
      local a = (e.faint or (e.add and 0.9 or 0.55)) * (1 - u)
      FW.billboard(vp, e.x, e.y, e.z, (e.size or 3) * (1 + (e.grow or 0) * u), e.col[1], e.col[2], e.col[3], a, e.add)
    end
    -- camp2: ELECTRIC arcs (jagged lines between points on the bars), drawn twice: a wide soft glow and a white core
    for _, arc in ipairs(new and FX9.NONE or k.arcs or {}) do -- cpfxp2 (was k.arcs or {})
      local pts = {}
      for _, q in ipairs(arc.pts) do local sx, sy = proj(vp, q[1], q[2], q[3]); if sx then pts[#pts + 1] = sx; pts[#pts + 1] = sy end end
      if #pts >= 4 then
        local al = 1 - arc.t / arc.life
        G.setBlendMode("add")
        G.setLineWidth(5); G.setColor(arc.col[1], arc.col[2], arc.col[3], 0.35 * al); G.line(pts)
        G.setLineWidth(1.6); G.setColor(1, 1, 1, 0.95 * al); G.line(pts)
      end
    end
  end
  G.pop()
end

-- an electric arc on a camp's cage: from (u, v) at height h up / across, jagged (camp-local)
function M.arc(k, u, v, h, life, col, u2, v2, h2)
  if not (k and k.ground) then return end
  local x1, y1, z1 = k.ground(u, v); y1 = y1 + h
  local x2, y2, z2
  if u2 then x2, y2, z2 = k.ground(u2, v2); y2 = y2 + (h2 or h) else x2, y2, z2 = x1, y1 + 5 + math.random() * 7, z1 end
  local pts = { { x1, y1, z1 } }
  local n = 6
  for i = 1, n - 1 do
    local t = i / n
    pts[#pts + 1] = { x1 + (x2 - x1) * t + (math.random() - 0.5) * 3, y1 + (y2 - y1) * t + (math.random() - 0.5) * 3, z1 + (z2 - z1) * t + (math.random() - 0.5) * 3 }
  end
  pts[#pts + 1] = { x2, y2, z2 }
  k.arcs = k.arcs or {}
  k.arcs[#k.arcs + 1] = { pts = pts, t = 0, life = life or 0.15, col = col or { 0.55, 0.9, 1 } }
end

-- the cage's bars / posts (camp-local points round its outline), for the type effects
local function outline(n)
  local out = {}
  local cu, cv = D.CAGE_AT[1], D.CAGE_AT[2]
  local hw, hd = 15, 13
  for i = 0, n - 1 do
    local t = i / n * 4
    local side, f = math.floor(t), t - math.floor(t)
    local u, v
    if side == 0 then u, v = -hw + 2 * hw * f, -hd elseif side == 1 then u, v = hw, -hd + 2 * hd * f elseif side == 2 then u, v = hw - 2 * hw * f, hd else u, v = -hw, hd - 2 * hd * f end
    -- (the cage faces the gate: its local front -v is camp -u)
    out[#out + 1] = { cu + v, cv + u }
  end
  return out
end

-- camp2: the break's TYPE effect at a camp's cage (one burst; M.tick keeps emitting for ~2 s through k.burn):
--   fire   flames licking up the poles / ice columns, embers, a little smoke
--   spark  ELECTRIC arcs jumping along and between the bars, bright sparks falling
--   impact / metal / rock / dirt   chips and splinters thrown out of the cage's front with gravity, a dust puff at the foot
--   leaf   leaves whirled up the poles
function M.burst(campId, kind, n)
  local rt = M.rt
  local k = rt and rt.camps[campId]
  if not k then return false end
  k.burn = { kind = kind, t = 2.2 }
  n = n or 20
  local P = outline(16)
  local function add(e) k.fx[#k.fx + 1] = e end
  local rnd = math.random
  if kind == "fire" then
    for i = 1, n do
      local q = P[rnd(1, #P)]
      local x, y, z = k.ground(q[1], q[2])
      local h = rnd() * 16
      add({ x = x + (rnd() - 0.5) * 2, y = y + 2 + h, z = z + (rnd() - 0.5) * 2, vx = (rnd() - 0.5) * 4, vy = 18 + rnd() * 16, vz = (rnd() - 0.5) * 4, t = 0, life = 0.45 + rnd() * 0.4,
        col = (rnd() < 0.5) and { 1, 0.55, 0.12 } or { 1, 0.82, 0.3 }, size = 2.6 + rnd() * 2.4, grow = -0.4, add = true })
      if rnd() < 0.25 then add({ x = x, y = y + 4 + h, z = z, vx = (rnd() - 0.5) * 10, vy = 30, vz = (rnd() - 0.5) * 10, t = 0, life = 0.9, col = { 1, 0.6, 0.2 }, size = 0.9, add = true }) end
      if rnd() < 0.12 then add({ x = x, y = y + 18 + h, z = z, vy = 10, vx = 2, t = 0, life = 1.6, col = { 0.3, 0.28, 0.27 }, size = 4, grow = 1.2, faint = 0.4 }) end
    end
  elseif kind == "spark" then
    for i = 1, math.max(2, math.floor(n / 6)) do
      local a, b = rnd(1, #P), rnd(1, #P)
      local qa, qb = P[a], P[(a % #P) + 1]
      M.arc(k, qa[1], qa[2], 3 + rnd() * 18, 0.12 + rnd() * 0.1, { 0.6, 0.9, 1 }, qb[1], qb[2], 3 + rnd() * 18)
      local qc = P[b]
      M.arc(k, qc[1], qc[2], 2 + rnd() * 10, 0.14, { 1, 0.95, 0.5 })
    end
    for i = 1, n do
      local q = P[rnd(1, #P)]
      local x, y, z = k.ground(q[1], q[2])
      add({ x = x, y = y + 4 + rnd() * 18, z = z, vx = (rnd() - 0.5) * 50, vy = 20 + rnd() * 30, vz = (rnd() - 0.5) * 50, g = 180, t = 0, life = 0.35 + rnd() * 0.3,
        col = (rnd() < 0.5) and { 1, 1, 0.7 } or { 0.6, 0.9, 1 }, size = 0.9 + rnd() * 0.6, add = true })
    end
  elseif kind == "leaf" then
    for i = 1, n do
      local q = P[rnd(1, #P)]
      local x, y, z = k.ground(q[1], q[2])
      local an = rnd() * 6.283
      add({ x = x, y = y + 1 + rnd() * 6, z = z, vx = cos(an) * 14, vy = 16 + rnd() * 14, vz = sin(an) * 14, t = 0, life = 1.0 + rnd() * 0.6,
        col = (rnd() < 0.5) and { 0.42, 0.7, 0.28 } or { 0.66, 0.86, 0.36 }, size = 1.6 + rnd() * 1.0 })
    end
  else -- impact / metal / rock / dirt: chips out of the front face, gravity, a dust puff at the foot
    local cols = ({ impact = { { 0.55, 0.42, 0.28 }, { 0.75, 0.6, 0.42 } }, metal = { { 0.85, 0.88, 0.95 }, { 1, 0.9, 0.6 } },
      rock = { { 0.6, 0.5, 0.42 }, { 0.42, 0.34, 0.28 } }, dirt = { { 0.7, 0.55, 0.36 }, { 0.52, 0.4, 0.26 } } })[kind] or { { 0.6, 0.5, 0.4 } }
    local fu = D.CAGE_AT[1] - 14
    for i = 1, n do
      local x, y, z = k.ground(fu, D.CAGE_AT[2] + (rnd() - 0.5) * 24)
      local ox, _, oz = k.ground(fu - 10, 0)
      local cx, _, cz = k.ground(fu, 0)
      local dx, dz = ox - cx, oz - cz
      local L = math.max(1, sqrt(dx * dx + dz * dz))
      local sp = 30 + rnd() * 40
      add({ x = x, y = y + 3 + rnd() * 14, z = z, vx = dx / L * sp + (rnd() - 0.5) * 30, vy = 25 + rnd() * 35, vz = dz / L * sp + (rnd() - 0.5) * 30, g = 160, t = 0,
        life = 0.9 + rnd() * 0.5, col = cols[rnd(1, #cols)], size = 0.9 + rnd() * 0.9, add = (kind == "metal") or nil })
    end
    for i = 1, math.floor(n / 4) do
      local x, y, z = k.ground(fu - 4, D.CAGE_AT[2] + (rnd() - 0.5) * 26)
      add({ x = x, y = y + 1.5, z = z, vx = (rnd() - 0.5) * 10, vy = 4, vz = (rnd() - 0.5) * 10, t = 0, life = 1.0, col = { 0.78, 0.7, 0.58 }, size = 3.2, grow = 1.0, faint = 0.32 })
    end
  end
  return true
end
return M
