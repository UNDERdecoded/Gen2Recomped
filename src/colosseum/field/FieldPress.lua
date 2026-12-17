-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- PRESS-A PLANES (round 7): the collision file's slot 4.
--
-- No love.* here. Round 4 left slot 4 "short lists, unknown"; round 7 found
-- it holds the PRESS-A planes (PCs, shelves, signs, TVs indoors): quads
-- whose attribute is id << 16 (the id in the HIGH half, where slot 3's
-- trigger planes keep it in the low half). The id is the interaction
-- table's trigger id for method 3 (press A): M1_pc_1F's ids 0-3 = its four
-- press-A rows (three messages, the PC). FieldEvents asks near() when A is
-- pressed.

local P = {}

P.SLOT = 4

-- the planes' boxes per id (cached on the collision object)
local function boxes(coll)
  if coll._pressBoxes then return coll._pressBoxes end
  local out = {}
  for _, part in ipairs(coll.slots and coll.slots[P.SLOT] or {}) do
    for _, t in ipairs(part.tris or {}) do
      local id = math.floor(t.attr / 65536) % 65536
      local b = out[id]
      if not b then b = { id = id, x0 = math.huge, x1 = -math.huge, y0 = math.huge, y1 = -math.huge, z0 = math.huge, z1 = -math.huge }; out[id] = b end
      for k = 0, 2 do
        local x, y, z = t[k * 3 + 1] + part.dx, t[k * 3 + 2] + part.dy, t[k * 3 + 3] + part.dz
        b.x0, b.x1 = math.min(b.x0, x), math.max(b.x1, x)
        b.y0, b.y1 = math.min(b.y0, y), math.max(b.y1, y)
        b.z0, b.z1 = math.min(b.z0, z), math.max(b.z1, z)
      end
    end
  end
  coll._pressBoxes = out
  return out
end
P.boxes = boxes

-- ids of the press-A planes within r (XZ) of the body at x, y, z (height h)
function P.near(coll, x, y, z, r, h)
  local out = {}
  if not coll then return out end
  for id, b in pairs(boxes(coll)) do
    local dx = math.max(b.x0 - x, 0, x - b.x1)
    local dz = math.max(b.z0 - z, 0, z - b.z1)
    if dx * dx + dz * dz <= r * r and y + (h or 13) >= b.y0 - 4 and y <= b.y1 + 4 then out[#out + 1] = id end
  end
  table.sort(out)
  return out
end

return P
