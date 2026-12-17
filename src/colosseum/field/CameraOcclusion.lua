-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- KEEPING THE FIELD CAMERA OUT OF THE ROOM'S WALLS (round 4).
--
-- The follow camera sits up and behind the player; a building between the
-- two would hide him. The room's collision walls are only body high, so the
-- check is against the room's RENDER triangles (the cached .cmdl, read once
-- at room load into an XZ grid). A triangle only blocks the view from the
-- side GX draws: the parts' GX cull modes are respected (a back-culled
-- wall seen from behind is invisible, as the hotel's near wall is), so
-- dollhouse rooms stay open. Triangles wider than BIG (sky domes, the
-- ground plane under everything) are left out, as are translucent parts.
--
-- No love.* here except through the FFI view of the bytes.

local Cmdl = require("src.colosseum.CmdlFormat")
local ffi = require("ffi")

local CO = {}
CO.__index = CO

CO.CELL = 24
CO.BIG = 260
CO.MAX_TRIS = 120000

local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt

-- bytes: an uncompressed .cmdl (the room)
function CO.new(bytes)
  local m, err = Cmdl.parse(bytes)
  if not m then return nil, err end
  local self = setmetatable({ cells = {}, tris = 0 }, CO)
  local base = ffi.cast("const uint8_t*", bytes)
  local vf = ffi.cast("const float*", base + m.vertexOffset)
  local i16 = ffi.cast("const uint16_t*", base + m.indexOffset)
  local i32 = ffi.cast("const uint32_t*", base + m.indexOffset)
  local nT = 0
  local P = {} -- 9 floats per kept triangle + a cull flag
  local cull = {}
  for _, mat in ipairs(m.materials) do
    if not mat.translucent then
      for k = mat.first, mat.first + mat.count - 3, 3 do
        if nT >= CO.MAX_TRIS then break end
        local a, b, c
        if m.indexSize == 2 then a, b, c = i16[k], i16[k + 1], i16[k + 2]
        else a, b, c = i32[k], i32[k + 1], i32[k + 2] end
        if a < m.vertexCount and b < m.vertexCount and c < m.vertexCount then
          local ax, ay, az = vf[a * 7], vf[a * 7 + 1], vf[a * 7 + 2]
          local bx, by, bz = vf[b * 7], vf[b * 7 + 1], vf[b * 7 + 2]
          local cx, cy, cz = vf[c * 7], vf[c * 7 + 1], vf[c * 7 + 2]
          local x0, x1 = min(ax, bx, cx), max(ax, bx, cx)
          local z0, z1 = min(az, bz, cz), max(az, bz, cz)
          if x1 - x0 < CO.BIG and z1 - z0 < CO.BIG and max(ay, by, cy) - min(ay, by, cy) < CO.BIG then
            nT = nT + 1
            local o = (nT - 1) * 9
            P[o + 1], P[o + 2], P[o + 3] = ax, ay, az
            P[o + 4], P[o + 5], P[o + 6] = bx, by, bz
            P[o + 7], P[o + 8], P[o + 9] = cx, cy, cz
            cull[nT] = mat.cull or 0
            for gz = floor(z0 / CO.CELL), floor(z1 / CO.CELL) do
              for gx = floor(x0 / CO.CELL), floor(x1 / CO.CELL) do
                local key = gz * 65536 + gx
                local list = self.cells[key]
                if not list then list = {}; self.cells[key] = list end
                list[#list + 1] = nT
              end
            end
          end
        end
      end
    end
  end
  self.P, self.cull, self.tris = P, cull, nT
  self.stamp, self.sn = {}, 0
  return self
end

-- Möller-Trumbore; returns t along (d) or nil. Respects the GX cull mode:
-- GX fronts wind clockwise, so the drawn side's normal is -(b-a)x(c-a)
local function hit(P, o, cullMode, ox, oy, oz, dx, dy, dz)
  local ax, ay, az = P[o + 1], P[o + 2], P[o + 3]
  local e1x, e1y, e1z = P[o + 4] - ax, P[o + 5] - ay, P[o + 6] - az
  local e2x, e2y, e2z = P[o + 7] - ax, P[o + 8] - ay, P[o + 9] - az
  local px, py, pz = dy * e2z - dz * e2y, dz * e2x - dx * e2z, dx * e2y - dy * e2x
  local det = e1x * px + e1y * py + e1z * pz
  if det > -1e-9 and det < 1e-9 then return nil end
  if cullMode == 2 or cullMode == 1 then
    -- geometric normal n = e1 x e2; the ray (from the player toward the
    -- eye) meets the face's drawn side when the eye is on the drawn side:
    -- dot(d, n) = det-like sign. drawn side normal = -n (GX clockwise).
    local nx, ny, nz = e1y * e2z - e1z * e2y, e1z * e2x - e1x * e2z, e1x * e2y - e1y * e2x
    local s = dx * nx + dy * ny + dz * nz -- > 0: the eye is on the +n side
    -- cull back (2): only the -n side is drawn -> blocks when s < 0
    if cullMode == 2 and s >= 0 then return nil end
    if cullMode == 1 and s <= 0 then return nil end
  end
  local inv = 1 / det
  local tx, ty, tz = ox - ax, oy - ay, oz - az
  local u = (tx * px + ty * py + tz * pz) * inv
  if u < 0 or u > 1 then return nil end
  local qx, qy, qz = ty * e1z - tz * e1y, tz * e1x - tx * e1z, tx * e1y - ty * e1x
  local v = (dx * qx + dy * qy + dz * qz) * inv
  if v < 0 or u + v > 1 then return nil end
  local t = (e2x * qx + e2y * qy + e2z * qz) * inv
  if t <= 0 then return nil end
  return t
end

-- The first blocking hit on the segment from (ox, oy, oz) to (ex, ey, ez),
-- as a fraction 0..1 of it (nil: clear).
function CO:firstHit(ox, oy, oz, ex, ey, ez)
  local dx, dy, dz = ex - ox, ey - oy, ez - oz
  local x0, x1 = floor(min(ox, ex) / CO.CELL), floor(max(ox, ex) / CO.CELL)
  local z0, z1 = floor(min(oz, ez) / CO.CELL), floor(max(oz, ez) / CO.CELL)
  self.sn = self.sn + 1
  local sn, stamp, P, cull = self.sn, self.stamp, self.P, self.cull
  local best = nil
  local len = sqrt(dx * dx + dz * dz)
  for gz = z0, z1 do
    for gx = x0, x1 do
      -- cells off the segment's XZ line (with one cell of slack) are skipped
      local cx, cz = (gx + 0.5) * CO.CELL - ox, (gz + 0.5) * CO.CELL - oz
      local off = len > 1e-6 and math.abs(cx * dz - cz * dx) / len or 0
      if off <= CO.CELL * 0.75 then
        local list = self.cells[gz * 65536 + gx]
        if list then
          for k = 1, #list do
            local ti = list[k]
            if stamp[ti] ~= sn then
              stamp[ti] = sn
              local t = hit(P, (ti - 1) * 9, cull[ti], ox, oy, oz, dx, dy, dz)
              if t and t < 1 and (not best or t < best) then best = t end
            end
          end
        end
      end
    end
  end
  return best
end

return CO
