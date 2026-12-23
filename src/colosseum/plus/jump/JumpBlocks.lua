-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ JUMP round 1 (COLOSSEUM_PLUS.md 46.3): JUMP BLOCKS on the open roads.
--
-- The roads' collision (road/TerrainCollision) is a height field with circle walls: it has no raised surfaces. A road's
-- jump site (`room.jump.blocks`, ROAD units) stands PILLARS (`{ id, x, z, r, h }`) and BLOCKS (`{ id, x0, z0, x1, z1, h }`)
-- on the land: each has a flat TOP at the land's height under its middle + h, a floor Wes / the follower / Rui stand on,
-- and SIDES that are walls to anyone whose feet are lower than the top less a step (Wes walking, the bike, the partner).
-- Walking off a top is a drop to the land (WesJump eases it as a fall).
--
-- Installed on the road's OWN collision object (instance fields floorAt / pushWalls over the class's - never a new object:
-- a dozen modules key their state on the identity of f.coll) once per road visit, by M.tick (WesJump's frame): the blocks
-- are put in WORLD units through the road's frame (a turned road's boxes stay boxes in road units: points are turned in).
-- Removed (the instance fields cleared) when the road is left or its site list is empty.

local M = {}
M.stats = { installs = 0, floors = 0, pushes = 0, removed = 0 }

local max, min, sqrt, abs = math.max, math.min, math.sqrt, math.abs
local STEP = 5
local FLAT = { nx = 0, ny = 1, nz = 0, attr = 0, kind = 3, jumpTop = true }

local function inside(b, x, z)
  if b.r then return (x - b.x) ^ 2 + (z - b.z) ^ 2 <= b.r * b.r end
  if b.frame then x, z = b.frame:toLocal(x, z) end
  local q = b.box
  return x >= q[1] and x <= q[3] and z >= q[2] and z <= q[4]
end
M.inside = inside

-- push (x, z) out of one block for a body of radius r -> x, z, moved
local function pushOut(b, x, z, r)
  if b.r then
    local dx, dz = x - b.x, z - b.z
    local rr = b.r + r
    local d2 = dx * dx + dz * dz
    if d2 >= rr * rr then return x, z, false end
    local d = sqrt(d2)
    if d < 1e-4 then dx, dz, d = 1, 0, 1 end
    return b.x + dx / d * rr, b.z + dz / d * rr, true
  end
  local lx, lz = x, z
  if b.frame then lx, lz = b.frame:toLocal(x, z) end
  local q = b.box
  local cx, cz = max(q[1], min(q[3], lx)), max(q[2], min(q[4], lz))
  local dx, dz = lx - cx, lz - cz
  local d2 = dx * dx + dz * dz
  if d2 >= r * r then return x, z, false end
  local nx, nz
  if d2 > 1e-8 then
    local d = sqrt(d2)
    nx, nz = cx + dx / d * r, cz + dz / d * r
  else
    local l, rr, t, bb = lx - q[1], q[3] - lx, lz - q[2], q[4] - lz
    local m = min(l, rr, t, bb)
    if m == l then nx, nz = q[1] - r, lz elseif m == rr then nx, nz = q[3] + r, lz elseif m == t then nx, nz = lx, q[2] - r else nx, nz = lx, q[4] + r end
  end
  if b.frame then nx, nz = b.frame:toWorld(nx, nz) end
  return nx, nz, true
end
M.pushOut = pushOut

-- the world blocks of a road room (def = the room record in road units, frame = RoadFrame, sample(x, z) -> land y)
function M.world(def, frame, sample)
  local out = {}
  for _, b in ipairs(def and def.jump and def.jump.blocks or {}) do
    local w = { id = b.id, h = b.h }
    if b.r then
      w.x, w.z = frame:toWorld(b.x, b.z)
      w.r = b.r
    else
      w.box = { b.x0, b.z0, b.x1, b.z1 }
      w.frame = frame
      w.x, w.z = frame:toWorld((b.x0 + b.x1) / 2, (b.z0 + b.z1) / 2)
    end
    local base = b.base
    if not base and b.baseAt and sample then local bx0, bz0 = frame:toWorld(b.baseAt[1], b.baseAt[2]); base = sample(bx0, bz0) end -- jump2: a stack's base = the shore's height
    base = base or (sample and sample(w.x, w.z)) or 0
    w.base = base
    w.top = base + (b.h or 20)
    w.top0, w.crumble, w.respawn = w.top, b.crumble, b.respawn -- jump2: a crumbling slab
    out[#out + 1] = w
  end
  return out
end

-- install on a collision object (instance fields over its class methods)
function M.install(coll, blocks)
  if not coll then return false end
  local cls = getmetatable(coll)
  cls = cls and cls.__index or cls
  if type(cls) ~= "table" then return false end
  if not (blocks and #blocks > 0) then return M.remove(coll) end
  local st = rawget(coll, "_jump1")
  if st and st.blocks == blocks then return true end
  local baseFloor, basePush = cls.floorAt, cls.pushWalls
  if not (baseFloor and basePush) then return false end
  coll._jump1 = { blocks = blocks }
  coll.floorAt = function(self, x, z, yFrom, up)
    local y, t = baseFloor(self, x, z, yFrom, up)
    local j = rawget(self, "_jump1")
    if not j then return y, t end
    local limit = (yFrom or 1e9) + (up or STEP) + 1e-4
    for _, b in ipairs(j.blocks) do
      if b.top <= limit and (not y or b.top > y) and inside(b, x, z) then y, t = b.top, FLAT; M.stats.floors = M.stats.floors + 1 end
    end
    return y, t
  end
  coll.pushWalls = function(self, x, y, z, r, h, ...)
    local j = rawget(self, "_jump1")
    -- jump2: a body standing ON a top (a sea stack, a stepping stone in a river) is not pushed out of the water under it
    local onTop = false
    if j then for _, b in ipairs(j.blocks) do if y and math.abs(b.top - y) <= STEP and inside(b, x, z) then onTop = true; break end end end
    if not onTop then x, z = basePush(self, x, y, z, r, h, ...) end
    if not j then return x, z end
    r = r or 4
    for _ = 1, 2 do
      local any = false
      for _, b in ipairs(j.blocks) do
        if b.top > (y or 0) + STEP then
          local mv
          x, z, mv = pushOut(b, x, z, r)
          if mv then any = true; M.stats.pushes = M.stats.pushes + 1 end
        end
      end
      if not any then break end
    end
    return x, z
  end
  M.stats.installs = M.stats.installs + 1
  return true
end

function M.remove(coll)
  if coll and rawget(coll, "_jump1") then
    coll._jump1, coll.floorAt, coll.pushWalls = nil, nil, nil
    M.stats.removed = M.stats.removed + 1
  end
  return true
end

-- the land under a road block (TerrainCollision:sample without the blocks)
function M.landAt(coll, x, z)
  if coll and coll.sample then local ok, y = pcall(coll.sample, coll, x, z); if ok then return y end end
  return 0
end

-- jump2: CRUMBLING SLABS (`crumble` = s a body may stand on it, `respawn` = s until it is back): stood on, the slab shakes,
-- then sinks into the ground (its top gone: no floor, no wall) and rises again once nobody is over it. -> list of blocks
-- that went down this frame (WesJump eases Wes's fall off them). Pure on the blocks + (x, y, z) + dt.
M.SINK_T = 0.5
M.CRUMBLE_HOLD = false -- (harness only: hold the timers while a take-off is being set up)
function M.crumbleTick(blocks, px, py, pz, dt, airborne)
  local fell = {}
  for _, b in ipairs(blocks or {}) do
    if b.crumble then
      if b.down then
        b.downT = (b.downT or 0) + dt
        if b.downT >= (b.respawn or 3.5) and not inside(b, px, pz) then b.down, b.downT, b.ct, b.top = nil, nil, 0, b.top0 end
      else
        local on = not airborne and py and math.abs(py - b.top0) < 1 and inside(b, px, pz)
        if on and not M.CRUMBLE_HOLD then
          b.ct = (b.ct or 0) + dt
          if b.ct >= b.crumble then b.down, b.downT, b.top = true, 0, b.base - 500; fell[#fell + 1] = b; M.stats.crumbles = (M.stats.crumbles or 0) + 1 end
        elseif not on then b.ct = math.max(0, (b.ct or 0) - dt * 2) end
      end
    end
  end
  return fell
end
-- the slab's drawn offset now (sink below its base; a shake before it goes)
function M.sinkOf(b, t)
  if not b.crumble then return 0, 0 end
  if b.down then
    local d = b.downT or 0
    local back = (b.respawn or 3.5) - 0.6
    if d > back then return -(b.h + 2) * math.max(0, 1 - (d - back) / 0.6), 0 end
    return -(b.h + 2) * math.min(1, d / M.SINK_T), 0
  end
  local k = (b.ct or 0) / b.crumble
  if k > 0.35 then return 0, math.sin((t or 0) * 70) * 0.5 * k end
  return 0, 0
end

-- per frame (WesJump.tick): the current road's blocks on its collision
function M.tick(session, f)
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local rs = RP and RP.state
  if not (rs and rs.f == f and rs.coll and rs.frame) then
    if M.cur and M.cur.coll then M.remove(M.cur.coll) end
    M.cur = nil
    return nil
  end
  local def = f.rec and f.rec.plusRoom
  if not (def and def.jump and def.jump.blocks) then
    if M.cur and M.cur.coll then M.remove(M.cur.coll) end
    M.cur = nil
    return nil
  end
  local cur = M.cur
  if not cur or cur.coll ~= rs.coll or cur.def ~= def or cur.frame ~= rs.frame then
    if cur and cur.coll and cur.coll ~= rs.coll then M.remove(cur.coll) end
    local blocks = M.world(def, rs.frame, function(x, z) return M.landAt(rs.coll, x, z) end)
    cur = { coll = rs.coll, def = def, frame = rs.frame, blocks = blocks }
    M.cur = cur
  end
  M.install(rs.coll, cur.blocks)
  -- jump2: the field's collision may be HmGround's PROXY over the road's (PiecesField / HmObstacles put box / SURF colliders on
  -- it): a body standing on a top is not pushed by those (the lagoon's SURF block would push Wes off a sea stack)
  local fc = f.coll
  if fc and fc ~= rs.coll and rawget(fc, "hmBase") == rs.coll and rawget(fc, "_j1push") == nil then
    local orig = rawget(fc, "pushWalls")
    if orig then
      fc._j1push = orig
      fc.pushWalls = function(self, x, y, z, r, h, ...)
        local j = rawget(rs.coll, "_jump1")
        if j and y then for _, b in ipairs(j.blocks) do if math.abs(b.top - y) <= STEP and inside(b, x, z) then return rs.coll:pushWalls(x, y, z, r, h, ...) end end end
        return orig(self, x, y, z, r, h, ...)
      end
    end
  end
  return cur
end

return M
