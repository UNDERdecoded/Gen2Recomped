-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8: SURF and DIVE in the field (COLOSSEUM_PLUS.md 16.3 / 16.4, user request).
--
--   * `water` obstacles (circles { x, z, r }) are pools: they BLOCK Wes on foot (a collider per pool on the
--     room's collision); facing one and pressing A asks "Use SURF?" (hm/HmObstacles' prompt).
--   * Surfing: the party POKeMON that knows SURF rides under Wes (its own disc model by reference, its
--     walk / idle clips), Wes sits a few units higher; the pools stop blocking; walking out of every pool
--     lands him (the POKeMON goes back). While surfing, the water's own encounter table (`wild` on the
--     water obstacle) rolls per distance (the + encounter rule, PlusBattle.roll).
--   * `deep` obstacles (darker-blue patches inside a pool) + A while surfing over one: "Use DIVE?" -> the
--     room change to the patch's `to = { room, entry }` (an underwater + room); that room's `surface`
--     door brings Wes back to the patch, surfing again.
-- Surf state is per room (not saved): a room load ends it, as the other games restart on the shore.

local M = {}
M.RIDE_Y = 5          -- Wes's seat above the water (u)
M.MON_SINK = 3        -- the POKeMON sits this far into the water
M.ROLL_EVERY = 0      -- (the zone rule decides)
M.state = nil
M.stats = { surfs = 0, lands = 0, dives = 0, wild = 0, blocked = 0 }

-- ---- pure geometry -----------------------------------------------------------------------------------
-- kyogre2 (user 2026-12-19: "not every water or dive section should be circular"): a pool / dark-water patch may carry
-- `poly = { { x, z }, ... }` - its own natural outline (bays, headlands, coves) - and `holes = { poly, ... }` (an island,
-- a causeway): then the outline, not the circle, is the water. A plain pool keeps its circle (x, z, r).
local function inPoly(P, x, z)
  local inside, n = false, #P
  local j = n
  for i = 1, n do
    local xi, zi, xj, zj = P[i][1], P[i][2], P[j][1], P[j][2]
    if ((zi > z) ~= (zj > z)) and (x < (xj - xi) * (z - zi) / ((zj - zi) ~= 0 and (zj - zi) or 1e-9) + xi) then inside = not inside end
    j = i
  end
  return inside
end
M.inPoly = inPoly
local function shapeOf(o) local d = o.def or o; return d.poly, d.holes end
local function inCircle(o, x, z)
  local poly, holes = shapeOf(o)
  if poly then
    if not inPoly(poly, x, z) then return false end
    for _, h in ipairs(holes or {}) do if inPoly(h, x, z) then return false end end
    return true
  end
  local r = o.r or 24; return (x - o.x) ^ 2 + (z - o.z) ^ 2 <= r * r
end
M.inShape = inCircle
-- the distance from (x, z) to a pool's water (0 inside): its outline's nearest edge, or its circle
function M.distTo(o, x, z, shores)
  local poly, holes = shapeOf(o)
  if not poly then return math.sqrt((x - o.x) ^ 2 + (z - o.z) ^ 2) - (o.r or 24) end
  if inCircle(o, x, z) then return 0 end
  local best = math.huge
  local function edges(P)
    local n = #P
    for i = 1, n do
      local a, b = P[i], P[i % n + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local L2 = dx * dx + dz * dz
      local t = L2 > 0 and math.max(0, math.min(1, ((x - a[1]) * dx + (z - a[2]) * dz) / L2)) or 0
      local d = math.sqrt((a[1] + dx * t - x) ^ 2 + (a[2] + dz * t - z) ^ 2)
      if d < best then best = d end
    end
  end
  edges(poly)
  -- kyogre8 (played: A on the Isles' beach never offered SURF): standing on an island (a hole) in a sea-wide outline, the
  -- water is at the island's shore, not the outline's far edge - `shores` adds the holes' edges (A's facing test)
  if shores then for _, h in ipairs(holes or {}) do edges(h) end end
  return best
end
-- the on-foot colliders of an outline pool: rectangles over its water (a row of 6 u cells per run), padded
function M.polyRects(def, pad, cell)
  if def._rects then return def._rects end
  cell = cell or 6; pad = pad or 2
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  for _, q in ipairs(def.poly) do x0, z0, x1, z1 = math.min(x0, q[1]), math.min(z0, q[2]), math.max(x1, q[1]), math.max(z1, q[2]) end
  local out = {}
  for z = z0 - pad, z1 + pad, cell do
    local run
    for x = x0 - pad, x1 + pad + cell, cell do
      local cx, cz = x + cell / 2, z + cell / 2
      local wet = x <= x1 + pad and (inCircle(def, cx, cz) or M.distTo(def, cx, cz) <= pad)
      if wet then run = run or x
      elseif run then out[#out + 1] = { run, z, x, z + cell }; run = nil end
    end
  end
  def._rects = out
  return out
end

-- is (x, z) inside any `water` pool? list = obstacle defs (or runtime obstacles) with kind / x / z / r
function M.inWater(list, x, z)
  for _, o in ipairs(list) do if o.kind == "water" and inCircle(o, x, z) then return o end end
  return nil
end

-- the `deep` patch under (x, z), if any
function M.deepAt(list, x, z)
  for _, o in ipairs(list) do if o.kind == "deep" and inCircle(o, x, z) then return o end end
  return nil
end

-- the first dry spot from (x, z) along (dx, dz) (landing / the shore ahead); nil when none within 200 u
function M.shoreFrom(list, x, z, dx, dz)
  local l = math.sqrt(dx * dx + dz * dz)
  if l < 1e-6 then return nil end
  dx, dz = dx / l, dz / l
  for d = 2, 200, 2 do
    local px, pz = x + dx * d, z + dz * d
    if not M.inWater(list, px, pz) then return px + dx * 4, pz + dz * 4 end
  end
  return nil
end

-- the water entry point in front of Wes: the pool edge + 6 u along his facing
function M.entryPoint(o, px, pz, facing)
  local fr = math.rad(facing or 0)
  local dx, dz = math.sin(fr), math.cos(fr)
  for d = 0, (o.r or 24) * 2 + 20, 1 do
    local x, z = px + dx * d, pz + dz * d
    if inCircle(o, x, z) then return x + dx * 6, z + dz * 6 end
  end
  if shapeOf(o) then return px + dx * 8, pz + dz * 8 end -- kyogre2 (an outline pool: on into it)
  return o.x, o.z
end

-- ---- run time --------------------------------------------------------------------------------------
-- droid606: this runs every frame (road R4: 232 obstacles). FAST606: the list of last time is handed out again while every row still
-- says what the obstacles say (nobody writes to it); a pool too far away for walking into it is passed over by its bounding box
M.FAST606 = true
local defs606 = setmetatable({}, { __mode = "k" })
local function waterDefs(st)
  if M.FAST606 and st then -- droid606
    local old, n, same = defs606[st], 0, true
    if old then
      for _, o in ipairs(st.list or {}) do
        if o.kind == "water" or o.kind == "deep" then
          n = n + 1
          local w = old[n]
          if not (w and w.o == o and w.kind == o.kind and w.x == o.x and w.z == o.z and w.def == o.def and w.r == (o.def.r or 24)) then same = false; break end
        end
      end
      if same and old[n + 1] == nil then return old end
    end
  end
  local out = {}
  for _, o in ipairs(st and st.list or {}) do if o.kind == "water" or o.kind == "deep" then out[#out + 1] = { kind = o.kind, x = o.x, z = o.z, r = o.def.r or 24, def = o.def, o = o } end end
  if M.FAST606 and st then defs606[st] = out end -- droid606
  return out
end
M.waterDefs = waterDefs
-- droid606: is (x, z) certainly further than `reach` from this pool's water? (its outline's box; a plain pool: its circle)
local box606 = setmetatable({}, { __mode = "k" })
function M.farFrom(w, x, z, reach)
  local P = w.def and w.def.poly
  if not P then local r = (w.r or 24) + reach; return (x - w.x) ^ 2 + (z - w.z) ^ 2 > r * r end
  local b = box606[P]
  if not (b and b[5] == #P) then
    b = { math.huge, math.huge, -math.huge, -math.huge, #P }
    for i = 1, #P do local q = P[i]; b[1], b[2], b[3], b[4] = math.min(b[1], q[1]), math.min(b[2], q[2]), math.max(b[3], q[1]), math.max(b[4], q[2]) end
    box606[P] = b
  end
  return x < b[1] - reach or x > b[3] + reach or z < b[2] - reach or z > b[4] + reach
end

-- the pools block on foot (one circle collider each, on the obstacle state's collision)
-- (user feedback: Wes walked on the water's rim - the collider now covers the whole drawn pool and its rim;
-- a dark-water patch that lies outside every pool blocks too, always: it is reached by DIVE only)
M.BLOCK_PAD = 2
function M.setBlocking(st, on)
  if not (st and st.coll and st.coll.setDyn) then return end
  local list = waterDefs(st)
  for _, w in ipairs(list) do
    if w.kind == "water" and w.def.poly then -- kyogre2: an outline pool blocks with the rectangles over its water
      for k, r in ipairs(M.polyRects(w.def, M.BLOCK_PAD)) do st.coll:setDyn("surf_" .. w.o.id .. "_" .. k, on and { r[1], r[2], r[3], r[4] } or nil) end
    elseif w.kind == "water" then st.coll:setDyn("surf_" .. w.o.id, on and { x = w.x, z = w.z, r = w.r + M.BLOCK_PAD } or nil)
    elseif w.kind == "deep" and not M.inWater(list, w.x, w.z) then st.coll:setDyn("surf_" .. w.o.id, { x = w.x, z = w.z, r = w.r + M.BLOCK_PAD }) end
  end
end

-- walking into a pool for a moment with a POKeMON that can SURF asks SURF (as the other games)
M.BUMP_S = 0.35
function M.bump(session, f, st, dt)
  if not (st and f and f.player) or session.runner:busy() or not session.field:idle(f) then M.bumpT = 0; return end
  local p = f.player
  local moving = (f.speed or 0) > 0 or (M.lastBX and ((p.x - M.lastBX) ^ 2 + (p.z - M.lastBZ) ^ 2) > 0) or false
  M.lastBX, M.lastBZ = p.x, p.z
  local near
  local reach606 = 2 + M.BLOCK_PAD + (p.radius or 4) -- droid606: (near = d < 1.5 below)
  for _, w in ipairs(waterDefs(st)) do
    if w.kind == "water" and not (M.FAST606 and M.farFrom(w, p.x, p.z, reach606)) then -- droid606
      local d = M.distTo(w, p.x, p.z) - M.BLOCK_PAD - (p.radius or 4)
      local bearing = math.deg(math.atan2(w.x - p.x, w.z - p.z))
      if w.def and w.def.poly then -- kyogre2: an outline pool: the water just ahead of Wes, not its centre
        local fr = math.rad(p.facing or 0)
        bearing = (p.facing or 0)
        if not inCircle(w, p.x + math.sin(fr) * ((p.radius or 4) + M.BLOCK_PAD + 4), p.z + math.cos(fr) * ((p.radius or 4) + M.BLOCK_PAD + 4)) then d = 99 end
      end
      local diff = math.abs((bearing - (p.facing or 0) + 540) % 360 - 180)
      if d < 1.5 and diff < 70 then near = w end
    end
  end
  if not near then M.bumpAsked = nil end
  if not (near and (f.autoMoveInput or moving or (love.keyboard and love.keyboard.isDown("w", "a", "s", "d", "up", "down", "left", "right")))) then M.bumpT = 0; return end
  M.bumpT = (M.bumpT or 0) + dt
  if M.bumpT < M.BUMP_S or M.bumpAsked == near.o then return end
  M.bumpT = 0
  local HO = require("src.colosseum.plus.hm.HmObstacles")
  local u = HO.canUse(session, f, "surf")
  if not u.ok then return end
  M.bumpAsked = near.o
  M.stats.bumps = (M.stats.bumps or 0) + 1
  session.runner:start("hm.use_water", { interactive = true, fn = HO.script(session, f, st, near.o) })
end

-- the rider: the party POKeMON's own model (HmAnim's way), its walk clip while moving
local function riderActor(f, member)
  local ok, actor = pcall(function()
    local BA = require("src.colosseum.battle.BattleApp")
    local FA = require("src.colosseum.field.FieldActor")
    local S17 = require("src.colosseum.field.FieldSummary17")
    local d = BA.data(f)
    local archive = S17.archiveFor(d and d.pkx, member.species, member.pid or 0)
    local rec = archive and BA.findRec(f, archive)
    if not rec then return nil end
    local m = FA.model(f, rec)
    if not (m and m.mesh) then return nil end
    local p = f.player
    local act = FA.new(m, nil, p.x, p.y - M.MON_SINK, p.z, p.facing or 0)
    act.info = d and d.pkx and d.pkx.models and d.pkx.models[archive]
    -- ride2 (user: "azurill was playing the knockback animation"): its RESTING motion as its own table names it (motion 0). The
    -- field's rule for people - the first clip of half a second or more - took a hit or a cry for the rest of some species
    local rest = BA.motionClip(act.info, 0)
    local clip = rest and FA.clip(m, rest)
    if clip then act.clip, act.clipIx, act.frame, act.role = clip, rest, 0, "idle" end
    act.radius = 0
    act.hmSurf = true
    return act
  end)
  return ok and actor or nil
end

M.riderActor = riderActor -- ride2 (hm/Ride2: ROCK CLIMB rides the same model)

-- start surfing from the shore toward pool o (after the prompt and the HM animation)
function M.start(session, f, st, o, member)
  local w = M.state
  if w and w.f == f then return false end
  local p = f.player
  M.setBlocking(st, false)
  local x, z = M.entryPoint({ x = o.x, z = o.z, r = o.def.r or 24, def = o.def }, p.x, p.z, p.facing)
  local from2 = { p.x, p.y, p.z } -- ride2: where he hops on from
  p.x, p.z = x, z
  local s = { f = f, rec = f.rec, st = st, session = session, member = member, pool = o, lastX = x, lastZ = z, zone = {} }
  s.actor = riderActor(f, member)
  if s.actor then f.npcs[#f.npcs + 1] = s.actor end
  -- Wes's seat: his drawn height rides the POKeMON (collision keeps the floor's y)
  local pl = p
  s.drawOrig = rawget(pl, "draw")
  local okR, on2 = pcall(require("src.colosseum.plus.hm.Ride2").surfOn, s, from2) -- ride2: seated on its back, the POKeMON in the water
  if not (okR and on2) then pl.draw = function(self, ...)
    local y = self.y
    self.y = y + M.RIDE_Y
    local fn = s.drawOrig or getmetatable(self).__index.draw
    local r = fn(self, ...)
    self.y = y
    return r
  end end -- ride2
  M.state = s
  M.stats.surfs = M.stats.surfs + 1
  pcall(function() require("src.core.Logger").info("colosseum+ hm: SURF on (%s)", tostring(o.id)) end)
  return true
end

function M.stop(reason)
  local s = M.state
  if not s then return end
  local f = s.f
  if s.actor and f and f.npcs then for i = #f.npcs, 1, -1 do if f.npcs[i] == s.actor then table.remove(f.npcs, i) end end end
  if s.ride2 then pcall(require("src.colosseum.plus.hm.Ride2").surfOff, s) -- ride2: the hop off
  elseif f and f.player then f.player.draw = s.drawOrig end
  if s.st and s.st.rec == (f and f.rec) then M.setBlocking(s.st, true) end
  M.state = nil
  M.stats.lands = M.stats.lands + 1
  pcall(function() require("src.core.Logger").info("colosseum+ hm: SURF off (%s)", tostring(reason)) end)
end

function M.surfing(f) local s = M.state; return s ~= nil and (f == nil or s.f == f) end

-- per frame, after HmObstacles.update: the rider follows; landing; water encounters
function M.update(session, f, st, dt)
  pcall(require("src.colosseum.plus.hm.Ride2").tick, f, dt) -- ride2
  local s = M.state
  if s and (s.f ~= f or not f or s.rec ~= f.rec) then
    -- a room change ends the ride (a DIVE's room keeps nothing)
    if s.actor and s.f and s.f.npcs then for i = #s.f.npcs, 1, -1 do if s.f.npcs[i] == s.actor then table.remove(s.f.npcs, i) end end end
    if s.f and s.f.player then s.f.player.draw = s.drawOrig; pcall(require("src.colosseum.plus.hm.Ride2").freePartner, s.ride2); pcall(function() require("src.colosseum.plus.jump.JumpPose").clear(s.f.player) end) end -- ride2: + the pose
    M.state = nil
    s = nil
  end
  local pend = M.pendingSurface
  local surfacing = pend and f and f.rec and f.rec.name == pend.room
  if s and st then s.st = st end -- (the obstacle state may have moved onto a new collision: HmObstacles)
  if st and not st.surfBlock and not surfacing then st.surfBlock = true; M.setBlocking(st, not s) end
  if not s then
    -- a pending surface (back from a DIVE): ride again from the patch
    if surfacing and st and f.player and not (f.events and f.events.phase) then
      st.surfBlock = true
      M.pendingSurface = nil
      local pool
      for _, w in ipairs(waterDefs(st)) do if w.kind == "water" and inCircle(w, f.player.x, f.player.z) then pool = w.o end end
      if pool then
        M.setBlocking(st, false)
        local p = f.player
        local mem = pend.member or M.lastMember
        local s2 = { f = f, rec = f.rec, st = st, session = session, member = mem, pool = pool, lastX = p.x, lastZ = p.z, zone = {} }
        s2.actor = mem and riderActor(f, mem) or nil
        if s2.actor then f.npcs[#f.npcs + 1] = s2.actor end
        s2.drawOrig = rawget(p, "draw")
        local okR, on2 = pcall(require("src.colosseum.plus.hm.Ride2").surfOn, s2, nil) -- ride2
        if not (okR and on2) then p.draw = function(self, ...)
          local y = self.y; self.y = y + M.RIDE_Y
          local fn = s2.drawOrig or getmetatable(self).__index.draw
          local r = fn(self, ...); self.y = y; return r
        end end -- ride2
        M.state = s2
      end
    end
    -- on foot: walking into a pool asks SURF
    if st and f and not M.state then pcall(M.bump, session, f, st, dt) end
    return
  end
  M.bumpAsked = nil
  local p = f.player
  local list = waterDefs(st)
  -- the rider under Wes
  if s.actor then
    s.actor.x, s.actor.z, s.actor.y = p.x, p.z, p.y - M.MON_SINK
    s.actor.facing = p.facing or s.actor.facing
    local moving = (p.x - s.lastX) ^ 2 + (p.z - s.lastZ) ^ 2 > 0.0004
    local ok2, own2 = pcall(require("src.colosseum.plus.hm.Ride2").surfStep, s, dt, moving) -- ride2: it swims
    if not (ok2 and own2) then pcall(function() s.actor:setRole(moving and "walk" or "idle") end) end
    pcall(s.actor.update, s.actor, dt)
  end
  -- landing: out of every pool
  if not M.inWater(list, p.x, p.z) then M.stop("landed"); return end
  -- water encounters (the pool's `wild` table) per distance
  local dist = math.sqrt((p.x - s.lastX) ^ 2 + (p.z - s.lastZ) ^ 2)
  s.lastX, s.lastZ = p.x, p.z
  local pool = M.inWater(list, p.x, p.z)
  local tbl = pool and pool.def and pool.def.wild
  local rate = pool and pool.def and pool.def.rate
  tbl, rate = M.wildAt(pool and pool.def, p.x, p.z, tbl, rate)
  if tbl and dist > 0 and dist < 20 and not f.battle and session.field:idle(f) then
    local B = require("src.colosseum.plus.PlusBattle")
    s.cool = math.max(0, (s.cool or 0) - dt)
    if s.cool <= 0 and B.roll(s.zone, dist, rate, math.random) then
      M.stats.wild = M.stats.wild + 1
      s.cool = B.WILD_COOLDOWN or 4
      session.field:startWild(tbl, "surf_" .. tostring(pool.o.id), pool.def.stage)
    end
  end
end

-- kyogre15: a pool's local wild tables (def.wildAt = { { x, z, r, table, rate? }, ... }): the first circle round Wes
-- replaces the pool's own table (one sea, several waters - the Isles' reefs and coves - without a second pool's seam)
function M.wildAt(def, x, z, tbl, rate)
  for _, w in ipairs((def and def.wildAt) or {}) do
    if (x - w[1]) ^ 2 + (z - w[2]) ^ 2 <= w[3] ^ 2 then return w[4], w[5] or rate end
  end
  return tbl, rate
end

-- A while surfing: a deep patch under Wes asks DIVE; returns true when handled
function M.pressA(session, f, st)
  local s = M.state
  if not (s and s.f == f) then return false end
  local p = f.player
  local d = M.deepAt(waterDefs(st), p.x, p.z)
  if not d then return false end
  local HO = require("src.colosseum.plus.hm.HmObstacles")
  session.runner:start("hm.use_deep", { interactive = true, fn = HO.script(session, f, st, d.o) })
  return true
end

-- DIVE: down to the patch's room (HmObstacles' prompt said yes)
function M.dive(session, f, o, member)
  local to = o.def.to
  if not (to and to.room) then return false end
  M.stats.dives = M.stats.dives + 1
  M.lastMember = member
  M.stop("dive")
  session.field:warp(to.room, to.entry or 1)
  return true
end

-- SURFACE from an underwater room: back to the patch, riding again (a door with `surface = true`)
function M.surface(session, member, room)
  M.pendingSurface = { member = member, room = room }
end

return M
