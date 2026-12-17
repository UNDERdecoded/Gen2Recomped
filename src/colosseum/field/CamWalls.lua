-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CAMERA WALLS (front round 2e, user request): whether the field camera is pulled in toward Wes when a wall
-- stands between them (field/CameraOcclusion, round 4 - the PORT's own addition), for Field.lua's camera
-- follow (one "-- front" line) and the OPTIONS row "CAMERA WALLS" (ColoOptionsSettings, "camWalls").
--
-- FROM THE GAME'S CODE (start.dol, USA): the field camera's module (0x80175800..0x80178800; the per-frame update
-- 0x80177A64, natives 36 / 37 / 40 / 41 / 179's handlers) calls only vector / matrix math (0x800D1xxx -
-- 0x800E0xxx), model-object calls (0x800EE150 / 0x800EE3BC / 0x800EE828) and two room-state getters (0x801174C4 /
-- 0x801174EC): no collision or ray test. The game's camera never pulls in; its rooms rely on the near walls'
-- GX cull (a back-culled wall seen from behind is not drawn). So the default is OFF (the game's behaviour).
--   OFF   never pull in
--   SIDE  only walls whose face turns to the side of the view can pull the camera in: a wall facing along the
--         view (the room's near wall between the camera and Wes, or the far one) is ignored (|cos| of the angle
--         between its horizontal normal and the view's horizontal direction above M.FACING)
--   ON    round 4's behaviour: every drawn wall on the segment
-- Not a love.* module (tests run it under plain Lua).

local W = {}
W.FACING = math.cos(math.rad(45))
W.DEFAULT = "off"
W.stats = { checks = 0, skipped = 0 }

local floor, min, max, sqrt, abs = math.floor, math.min, math.max, math.sqrt, math.abs

function W.mode()
  local ok, S = pcall(require, "src.colosseum.ColoOptionsSettings")
  if not ok then return W.DEFAULT end
  local okD, doc = pcall(S.doc)
  local v = okD and S.get(doc, "camWalls") or nil
  if v == "off" or v == "side" or v == "on" then return v end
  return W.DEFAULT
end

-- pure: does a triangle (9 floats at P[o+1..o+9]) face along the view (dx, dz)?
function W.facesView(P, o, dx, dz)
  local ax, ay, az = P[o + 1], P[o + 2], P[o + 3]
  local e1x, e1y, e1z = P[o + 4] - ax, P[o + 5] - ay, P[o + 6] - az
  local e2x, e2y, e2z = P[o + 7] - ax, P[o + 8] - ay, P[o + 9] - az
  local nx, nz = e1y * e2z - e1z * e2y, e1x * e2y - e1y * e2x
  local ln, ld = sqrt(nx * nx + nz * nz), sqrt(dx * dx + dz * dz)
  if ln < 1e-9 or ld < 1e-9 then return false end
  return abs(nx * dx + nz * dz) / (ln * ld) > W.FACING
end

-- Möller-Trumbore with the GX cull rule (the same test as CameraOcclusion's)
local function hit(P, o, cullMode, ox, oy, oz, dx, dy, dz)
  local ax, ay, az = P[o + 1], P[o + 2], P[o + 3]
  local e1x, e1y, e1z = P[o + 4] - ax, P[o + 5] - ay, P[o + 6] - az
  local e2x, e2y, e2z = P[o + 7] - ax, P[o + 8] - ay, P[o + 9] - az
  local px, py, pz = dy * e2z - dz * e2y, dz * e2x - dx * e2z, dx * e2y - dy * e2x
  local det = e1x * px + e1y * py + e1z * pz
  if det > -1e-9 and det < 1e-9 then return nil end
  if cullMode == 2 or cullMode == 1 then
    local nx, ny, nz = e1y * e2z - e1z * e2y, e1z * e2x - e1x * e2z, e1x * e2y - e1y * e2x
    local s = dx * nx + dy * ny + dz * nz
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

-- the first blocking hit (0..1 of the segment) under the mode; nil = clear (or OFF)
function W.firstHit(occ, ox, oy, oz, ex, ey, ez, mode)
  mode = mode or W.mode()
  if mode == "off" or not occ then return nil end
  if mode == "on" then return occ:firstHit(ox, oy, oz, ex, ey, ez) end
  W.stats.checks = W.stats.checks + 1
  local CELL = 24
  pcall(function() CELL = require("src.colosseum.field.CameraOcclusion").CELL end)
  local dx, dy, dz = ex - ox, ey - oy, ez - oz
  local x0, x1 = floor(min(ox, ex) / CELL), floor(max(ox, ex) / CELL)
  local z0, z1 = floor(min(oz, ez) / CELL), floor(max(oz, ez) / CELL)
  occ.sn = (occ.sn or 0) + 1
  local sn, stamp, P, cull = occ.sn, occ.stamp, occ.P, occ.cull
  local best
  local len = sqrt(dx * dx + dz * dz)
  for gz = z0, z1 do
    for gx = x0, x1 do
      local cx, cz = (gx + 0.5) * CELL - ox, (gz + 0.5) * CELL - oz
      local off = len > 1e-6 and abs(cx * dz - cz * dx) / len or 0
      if off <= CELL * 0.75 then
        local list = occ.cells[gz * 65536 + gx]
        for k = 1, list and #list or 0 do
          local ti = list[k]
          if stamp[ti] ~= sn then
            stamp[ti] = sn
            local o = (ti - 1) * 9
            if W.facesView(P, o, dx, dz) then W.stats.skipped = W.stats.skipped + 1
            else
              local t = hit(P, o, cull[ti], ox, oy, oz, dx, dy, dz)
              if t and t < 1 and (not best or t < best) then best = t end
            end
          end
        end
      end
    end
  end
  return best
end

return W
