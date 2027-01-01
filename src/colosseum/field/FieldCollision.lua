-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WALKING ON A ROOM'S .ccd (round 4). No love.* here.
--
-- Built from the cached .ccd bytes (CcdCollision decodes them). The parts'
-- own XZ grids are the broad phase (checked on the disc: every triangle a
-- cell lists overlaps that cell, every triangle is in a cell -- 120,057 cell
-- references, 0 misses).
--
--   slot 1 FLOORS: the height under the feet (the highest floor at or below
--          the feet + the step height), a slope limit on the triangle normal
--   slot 2 WALLS: the body (a vertical stack of spheres above the step
--          height) pushed out of the triangles, horizontally only
--          (slot 5 is a near copy of slot 2 -- same attribute counts -- and
--          is not used here)
--   slot 3 TRIGGER PLANES: not solid; vertical quads at doors, counters and
--          the area edges, attribute = class bits << 16 | trigger id
--          (FORMATS.md "Collision attributes"); touching one is reported
--   slot 4 short lists (no grid): unused
--
-- Attribute fields (round 4 survey, FORMATS.md): floors carry 0xFF000000
-- (plain) or a surface class in bytes 0-1; walls carry a 3-bit class mask
-- in byte 1 (1..7); trigger planes class bits in byte 1 and the trigger id
-- in the low 16 bits.

local Ccd = require("src.colosseum.CcdCollision")

local FC = {}
FC.__index = FC

FC.STEP = 5.0         -- step-up height (characters are ~17 units tall)
FC.MIN_FLOOR_NY = 0.5 -- floors steeper than ~60 degrees are not walkable
FC.TRIGGER_SLOT = 3

local floor, sqrt, max, min, abs = math.floor, math.sqrt, math.max, math.min, math.abs

-- part -> { tris = {...}, grid = { w, d, cw, cd, ox, oz, cells = { [c] = {tri,...} } } }
local function buildPart(s, p)
  local P = { tris = p.tris, count = p.count }
  if p.cellTable and p.gridW and p.gridW > 0 and p.gridD > 0 and p.cellW > 0 and p.cellD > 0 then
    local cells = {}
    local n = p.gridW * p.gridD
    for c = 0, n - 1 do
      local first, cnt = Ccd.u32(s, p.cellTable + c * 8), Ccd.u32(s, p.cellTable + c * 8 + 4)
      if cnt > 0 then
        local list = {}
        for k = 0, math.min(cnt, 65536) - 1 do
          list[k + 1] = Ccd.u32(s, p.cellIndex + (first + k) * 4) + 1
        end
        cells[c] = list
      end
    end
    P.grid = { w = p.gridW, d = p.gridD, cw = p.cellW, cd = p.cellD, ox = p.originX, oz = p.originZ, cells = cells }
  end
  return P
end

-- bytes: the .ccd. Returns obj or nil, why.
function FC.new(bytes)
  local res, err = Ccd.decode(bytes)
  if not res then return nil, err end
  local self = setmetatable({ slots = { {}, {}, {}, {}, {} }, stamp = {}, stampN = 0, decoded = res }, FC)
  for _, obj in ipairs(res.objects) do
    for slot, p in pairs(obj.parts) do
      local P = buildPart(bytes, p)
      P.dx, P.dy, P.dz = obj.pos[1], obj.pos[2], obj.pos[3]
      local list = self.slots[slot]
      list[#list + 1] = P
    end
  end
  -- floor bounds (spawn fallback, camera limits)
  local inf = math.huge
  local lo, hi = { inf, inf, inf }, { -inf, -inf, -inf }
  for _, P in ipairs(self.slots[1]) do
    for _, t in ipairs(P.tris) do
      for v = 0, 2 do
        for a = 1, 3 do
          local x = t[v * 3 + a]
          if x < lo[a] then lo[a] = x end
          if x > hi[a] then hi[a] = x end
        end
      end
    end
  end
  self.floorMin, self.floorMax = lo, hi
  return self
end

-- the triangle numbers near (x, z) +- r of a part (each once: a stamp)
local function candidates(self, P, x, z, r, out)
  local n = 0
  local g = P.grid
  if not g then
    for i = 1, P.count do n = n + 1; out[n] = i end
    return n
  end
  if not P.key then self.keyed = false; self:_keys(); if not P.key then P.key = (self.stampN + 1) * 1e6 end end -- wallkey1: a part that came in after the keys were given never stops the game
  self.stampN = self.stampN + 1
  local stamp, sn = self.stamp, self.stampN
  local x0 = floor((x - r - g.ox) / g.cw)
  local x1 = floor((x + r - g.ox) / g.cw)
  local z0 = floor((z - r - g.oz) / g.cd)
  local z1 = floor((z + r - g.oz) / g.cd)
  if x1 < 0 or z1 < 0 or x0 >= g.w or z0 >= g.d then return 0 end
  x0, z0 = max(0, x0), max(0, z0)
  x1, z1 = min(g.w - 1, x1), min(g.d - 1, z1)
  for cz = z0, z1 do
    for cx = x0, x1 do
      local list = g.cells[cz * g.w + cx]
      if list then
        for k = 1, #list do
          local ti = list[k]
          -- a stamp per part: key the triangle by part identity
          local key = P.key + ti
          if stamp[key] ~= sn then stamp[key] = sn; n = n + 1; out[n] = ti end
        end
      end
    end
  end
  return n
end

-- unique key bases per part (for the stamp table)
function FC:_keys()
  if self.keyed then return end
  local base = 0
  for slot = 1, 5 do
    for _, P in ipairs(self.slots[slot]) do P.key = base; base = base + P.count + 1 end
  end
  self.keyed = true
end

local cand = {}

-- The floor under (x, z): the highest walkable floor at or below
-- yFrom + up. Returns y, triangle (nil when there is none).
function FC:floorAt(x, z, yFrom, up)
  self:_keys()
  up = up or FC.STEP
  local limit = yFrom + up
  local bestY, bestT = nil, nil
  for _, P in ipairs(self.slots[1]) do
    local px, py, pz = x - P.dx, P.dy, z - P.dz
    local n = candidates(self, P, px, pz, 0, cand)
    for k = 1, n do
      local t = P.tris[cand[k]]
      local ny = t.ny
      if ny > 0.02 then
        local ax, az = t[1], t[3]
        local bx, bz = t[4], t[6]
        local cx, cz = t[7], t[9]
        -- point in triangle (XZ), either winding
        local d1 = (px - bx) * (az - bz) - (ax - bx) * (pz - bz)
        local d2 = (px - cx) * (bz - cz) - (bx - cx) * (pz - cz)
        local d3 = (px - ax) * (cz - az) - (cx - ax) * (pz - az)
        local neg = d1 < -1e-6 or d2 < -1e-6 or d3 < -1e-6
        local pos = d1 > 1e-6 or d2 > 1e-6 or d3 > 1e-6
        if not (neg and pos) then
          local y = t[2] - (t.nx * (px - ax) + t.nz * (pz - az)) / ny + py
          if y <= limit + 1e-4 and (not bestY or y > bestY) then bestY, bestT = y, t end
        end
      end
    end
  end
  return bestY, bestT
end

function FC.walkable(t) return t and t.ny >= FC.MIN_FLOOR_NY end

-- closest point on triangle abc to p (Ericson, Real-Time Collision
-- Detection 5.1.5)
local function closest(px, py, pz, t)
  local ax, ay, az, bx, by, bz, cx, cy, cz = t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9]
  local abx, aby, abz = bx - ax, by - ay, bz - az
  local acx, acy, acz = cx - ax, cy - ay, cz - az
  local apx, apy, apz = px - ax, py - ay, pz - az
  local d1 = abx * apx + aby * apy + abz * apz
  local d2 = acx * apx + acy * apy + acz * apz
  if d1 <= 0 and d2 <= 0 then return ax, ay, az end
  local bpx, bpy, bpz = px - bx, py - by, pz - bz
  local d3 = abx * bpx + aby * bpy + abz * bpz
  local d4 = acx * bpx + acy * bpy + acz * bpz
  if d3 >= 0 and d4 <= d3 then return bx, by, bz end
  local vc = d1 * d4 - d3 * d2
  if vc <= 0 and d1 >= 0 and d3 <= 0 then
    local v = d1 / (d1 - d3)
    return ax + v * abx, ay + v * aby, az + v * abz
  end
  local cpx, cpy, cpz = px - cx, py - cy, pz - cz
  local d5 = abx * cpx + aby * cpy + abz * cpz
  local d6 = acx * cpx + acy * cpy + acz * cpz
  if d6 >= 0 and d5 <= d6 then return cx, cy, cz end
  local vb = d5 * d2 - d1 * d6
  if vb <= 0 and d2 >= 0 and d6 <= 0 then
    local w = d2 / (d2 - d6)
    return ax + w * acx, ay + w * acy, az + w * acz
  end
  local va = d3 * d6 - d5 * d4
  if va <= 0 and (d4 - d3) >= 0 and (d5 - d6) >= 0 then
    local w = (d4 - d3) / ((d4 - d3) + (d5 - d6))
    return bx + w * (cx - bx), by + w * (cy - by), bz + w * (cz - bz)
  end
  local denom = 1 / (va + vb + vc)
  local v, w = vb * denom, vc * denom
  return ax + abx * v + acx * w, ay + aby * v + acy * w, az + abz * v + acz * w
end
FC.closest = closest

-- Push a body (feet at x, y, z; radius r; height h) out of the walls,
-- horizontally. Spheres from above the step height to the head.
-- Returns x, z, hits.
function FC:pushWalls(x, y, z, r, h, slots)
  self:_keys()
  slots = slots or { 2 }
  local hits = 0
  local y0 = y + FC.STEP + r
  local y1 = y + max(h - r, FC.STEP + r)
  local heights = { y0, (y0 + y1) / 2, y1 }
  for _ = 1, 3 do
    local moved = false
    for _, slot in ipairs(slots) do
      for _, P in ipairs(self.slots[slot]) do
        local px, pz = x - P.dx, z - P.dz
        local n = candidates(self, P, px, pz, r, cand)
        for k = 1, n do
          local t = P.tris[cand[k]]
          if abs(t.ny) < 0.9 then
            for hi = 1, #heights do
              local cy = heights[hi] - P.dy
              local qx, qy, qz = closest(px, cy, pz, t)
              local dx, dy, dz = px - qx, cy - qy, pz - qz
              local d2 = dx * dx + dy * dy + dz * dz
              if d2 < r * r then
                local hl = sqrt(dx * dx + dz * dz)
                local nx, nz
                if hl > 1e-4 then nx, nz = dx / hl, dz / hl
                else
                  local l = sqrt(t.nx * t.nx + t.nz * t.nz)
                  if l < 1e-4 then nx, nz = 0, 0 else nx, nz = t.nx / l, t.nz / l end
                end
                -- the horizontal distance that clears the sphere
                local need = sqrt(max(0, r * r - dy * dy)) - hl
                if need > 0 and (nx ~= 0 or nz ~= 0) then
                  px, pz = px + nx * need, pz + nz * need
                  hits, moved = hits + 1, true
                end
              end
            end
          end
        end
        x, z = px + P.dx, pz + P.dz
      end
    end
    if not moved then break end
  end
  return x, z, hits
end

-- Trigger planes (slot 3) within r of the body: { { id, class, attr } }.
function FC:triggers(x, y, z, r, h)
  self:_keys()
  local out = {}
  local seen = {}
  local cy = y + (h or 13) * 0.5
  for _, P in ipairs(self.slots[FC.TRIGGER_SLOT]) do
    local px, pz = x - P.dx, z - P.dz
    local n = candidates(self, P, px, pz, r, cand)
    for k = 1, n do
      local t = P.tris[cand[k]]
      local qx, qy, qz = closest(px, cy - P.dy, pz, t)
      local dx, dy, dz = px - qx, cy - P.dy - qy, pz - qz
      if dx * dx + dz * dz <= r * r and abs(dy) <= (h or 13) * 0.5 + 1 then
        local a = t.attr
        if not seen[a] then
          seen[a] = true
          out[#out + 1] = { id = a % 65536, class = floor(a / 65536) % 256, attr = a }
        end
      end
    end
  end
  return out
end

-- All trigger ids of the room (for the HUD / round 5's door list):
-- { [id] = { classes = {...}, center = {x,y,z}, tris = n } }
function FC:triggerList()
  local out = {}
  for _, P in ipairs(self.slots[FC.TRIGGER_SLOT]) do
    for _, t in ipairs(P.tris) do
      local id = t.attr % 65536
      local cls = floor(t.attr / 65536) % 256
      local e = out[id]
      if not e then e = { classes = {}, sx = 0, sy = 0, sz = 0, tris = 0 }; out[id] = e end
      e.classes[cls] = true
      e.tris = e.tris + 1
      e.sx = e.sx + (t[1] + t[4] + t[7]) / 3 + P.dx
      e.sy = e.sy + (t[2] + t[5] + t[8]) / 3 + P.dy
      e.sz = e.sz + (t[3] + t[6] + t[9]) / 3 + P.dz
    end
  end
  for _, e in pairs(out) do e.center = { e.sx / e.tris, e.sy / e.tris, e.sz / e.tris } end
  return out
end

-- A walkable spot: the floor triangle whose centroid is nearest (x, z).
function FC:nearestFloor(x, z)
  local best, bd
  for _, P in ipairs(self.slots[1]) do
    for _, t in ipairs(P.tris) do
      if FC.walkable(t) then
        local cx = (t[1] + t[4] + t[7]) / 3 + P.dx
        local cy = (t[2] + t[5] + t[8]) / 3 + P.dy
        local cz = (t[3] + t[6] + t[9]) / 3 + P.dz
        local d = (cx - x) ^ 2 + (cz - z) ^ 2
        if not bd or d < bd then best, bd = { cx, cy, cz }, d end
      end
    end
  end
  return best
end

pcall(function() require("src.colosseum.field.Walls58").install(FC, candidates) end) -- story58: walls stop from their front side only (0x8010E53C)

return FC
