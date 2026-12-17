-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- WHICH PRESS-A PLANE A PRESS MEANS (round 23).
-- Round 7 took the press-A planes near Wes in id order, so in a room whose
-- shelves (low ids) stand next to a door's plane (the Pyrite guild's inner
-- door, id 6) A always read the shelf. RECONSTRUCTED (the game's own pick is
-- not read yet): the planes Wes faces come first - those whose nearest point
-- lies within 90 degrees of his facing, by the angle, then by distance; the
-- planes behind him are dropped. Slot-3 trigger planes (no box) keep their place
-- after the press-A planes.

local M = {}
M.MAX_ANGLE = 90

local function angDiff(a, b) return math.abs(((b - a + 180) % 360) - 180) end

-- list: { { id = press id }, ... } (press-A planes) followed by trigger rows; returns the new order
function M.order(f, list, nPress)
  local p = f and f.player
  local boxes = f and f.coll and require("src.colosseum.field.FieldPress").boxes(f.coll)
  if not (p and boxes and p.facing) then return list end
  local press, rest = {}, {}
  for i, e in ipairs(list) do
    if i <= nPress then
      local b = boxes[e.id]
      if b then
        local qx, qz = math.max(b.x0, math.min(b.x1, p.x)), math.max(b.z0, math.min(b.z1, p.z))
        local dx, dz = qx - p.x, qz - p.z
        local d = math.sqrt(dx * dx + dz * dz)
        local a = d < 0.5 and 0 or angDiff(p.facing, math.deg(math.atan2(dx, dz)))
        if a <= M.MAX_ANGLE then press[#press + 1] = { e = e, a = a, d = d } end
      end
    else rest[#rest + 1] = e end
  end
  table.sort(press, function(x, y) if math.abs(x.a - y.a) > 15 then return x.a < y.a end return x.d < y.d end)
  local out = {}
  for _, x in ipairs(press) do out[#out + 1] = x.e end
  for _, e in ipairs(rest) do out[#out + 1] = e end
  return out
end

return M
