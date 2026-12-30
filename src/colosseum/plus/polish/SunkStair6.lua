-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- cpmap6 (CPLUS-MAPS-6, 2026-12-29): STAIRS THAT GO DOWN in an assembled room. Two doors were called a stair and showed none: the
-- Heart Tree's root stair down to E11 (a trunk and moss) and the Deep Lab's freight stair (a grate lying on the floor). The ground
-- itself sinks there now (polish/PolishRelief `relief.stairs`: the drawn floor AND the floor Wes walks on), treads with a bright
-- edge stand in the cut, a kerb closes its two long sides, and the light falls off toward the foot.
--   M.ROOMS[room] = { x0, z0, x1, z1 (on the relief's 5 u grid), axis = "x" | "z", dir = 1 | -1 (the way down), drop, steps,
--                     s = the treads' surface, kerb = the kerbs' surface, tread / edge / side = tints, dropProps = ids it replaces }
-- The door, its trigger circle and the arrival stay where they were. M.ON = false: as before.

local M = {}
M.ON = true
M.stats = { rooms = 0 }
M.ROOMS = {
  ["plus:lq15_heart"] = { x0 = 140, z0 = -240, x1 = 170, z1 = -210, axis = "z", dir = -1, drop = 13, steps = 8, s = "plate", kerb = "plate",
    tread = { 196, 186, 150 }, edge = { 236, 226, 180 }, side = { 132, 140, 96 } },
  ["plus:i3_lab"] = { x0 = -100, z0 = -125, x1 = -70, z1 = -95, axis = "x", dir = -1, drop = 13, steps = 8, s = "plate", kerb = "band",
    tread = { 176, 182, 192 }, edge = { 230, 190, 70 }, side = { 150, 156, 168 } },
}

-- the drop of the ground at a place (0 outside): PolishRelief's grid asks for it after its flat pads
function M.dig(list, x, z)
  local h = 0
  for _, s in ipairs(list or {}) do
    if x >= s.x0 and x <= s.x1 and z > s.z0 and z < s.z1 or (x > s.x0 and x < s.x1 and z >= s.z0 and z <= s.z1) then
      local t
      if s.axis == "x" then t = s.dir > 0 and (x - s.x0) / (s.x1 - s.x0) or (s.x1 - x) / (s.x1 - s.x0)
      else t = s.dir > 0 and (z - s.z0) / (s.z1 - s.z0) or (s.z1 - z) / (s.z1 - s.z0) end
      h = math.min(h, -s.drop * math.max(0, math.min(1, t)))
    end
  end
  return h
end

function M.apply(rec)
  local s = M.ON and type(rec) == "table" and M.ROOMS[rec.id]
  local g = s and rec.ground
  if type(g) ~= "table" or g._stair6 then return false end
  g._stair6 = true
  g.polish = g.polish or {}
  local P = g.polish
  P.relief = P.relief or {}
  P.relief.stairs = { s }
  P.hall = P.hall or {}
  P.hall.boxes = P.hall.boxes or {}
  local B = P.hall.boxes
  local along = s.axis == "x"
  local a0, a1 = along and s.x0 or s.z0, along and s.x1 or s.z1
  local c0, c1 = along and s.z0 or s.x0, along and s.z1 or s.x1
  local L = (a1 - a0) / s.steps
  local function box(p0, q0, y0, p1, q1, y1, surf, tint)
    if along then B[#B + 1] = { p0, y0, q0, p1, y1, q1, surf, tint = tint } else B[#B + 1] = { q0, y0, p0, q1, y1, p1, surf, tint = tint } end
  end
  local function dim(c, k) return { math.floor(c[1] * k), math.floor(c[2] * k), math.floor(c[3] * k) } end
  local r = s.drop / s.steps
  for i = 1, s.steps do -- i = 1: the first tread down
    local e0 = s.dir > 0 and a0 + (i - 1) * L or a1 - (i - 1) * L -- its upper end
    local e1 = e0 + s.dir * L
    local lo, hi = math.min(e0, e1), math.max(e0, e1)
    local y = -r * (i - 1) - 0.3 -- (over the sloping ground all along the tread)
    local k = 1 - 0.62 * (i - 1) / (s.steps - 1)
    box(lo, c0 + 4, y - r - 2, hi, c1 - 4, y, s.s, dim(s.tread, k))
    local n0, n1 = e1 - s.dir * 1.3, e1 + s.dir * 0.3 -- the bright edge at the lip of the next drop
    box(math.min(n0, n1), c0 + 4, y - 0.6, math.max(n0, n1), c1 - 4, y + 0.18, s.s, dim(s.edge, math.max(0.45, k)))
  end
  -- the kerbs along the two sides and behind the foot; the ground stays shut there (no way in from the side)
  local kh = 3.2
  local blocks = g.blocks or {}
  g.blocks = blocks
  for _, c in ipairs({ { c0 - 3, c0 + 4.5 }, { c1 - 4.5, c1 + 3 } }) do
    box(a0, c[1], -s.drop - 2, a1, c[2], kh, s.kerb, s.side)
    blocks[#blocks + 1] = along and { a0, c[1], a1, c[2] } or { c[1], a0, c[2], a1 }
  end
  local f = s.dir > 0 and a1 or a0
  box(math.min(f, f + s.dir * 4), c0 - 3, -s.drop - 2, math.max(f, f + s.dir * 4), c1 + 3, kh, s.kerb, dim(s.side, 0.8))
  blocks[#blocks + 1] = along and { math.min(f, f + s.dir * 4), c0 - 3, math.max(f, f + s.dir * 4), c1 + 3 } or { c0 - 3, math.min(f, f + s.dir * 4), c1 + 3, math.max(f, f + s.dir * 4) }
  M.stats.rooms = M.stats.rooms + 1
  return true
end

return M
