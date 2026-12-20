-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ KYOGRE round 1: THE DEEP joined to the loaded content (LQ05 "The Tide Cave"; COLOSSEUM_PLUS.md, LQ05 as built).
-- One "-- kyogre1" line in PlusContent.load calls apply(c):
--   * THE DROP-OFF: at the far end of the SALTWIND SEABED's GULL TRENCH (plus:sea_s1_deep - ROAD r3's room; its file is
--     not edited) the trench falls away into the deep - the remnant divers' anchor line and buoy hang over it; the door down
--     (`lq05_dropoff` -> plus:lq05_shelf entry 1, after the credits) and a keyed entry for the way back up
--     (LegendEntries, key "kyogre1:to_lq05_shelf", reserved for the seabed);
--   * THE BLACKWATER FLATS' undertows: each `ocean.maze` section becomes a set of undertow currents - every 12 u cell off
--     the safe lane, merged into rectangles, sweeping Wes back to the section's beacon;
--   * every `ocean.shape` room is traced (plus/ocean/OceanShape: collision, tiers, face runs) and the sculpted rock is
--     installed (plus/ocean/OceanRock -> LegendLook.extend).
-- Idempotent (a second apply changes nothing). Original code and placement; the pieces are the disc's / the library's.

local Shape = require("src.colosseum.plus.ocean.OceanShape")

local M = {}
M.SEABED = "plus:sea_s1_deep"
M.SHELF = "plus:lq05_shelf"
M.KEY = "kyogre1:to_lq05_shelf"
M.DROP = { x = -2300, z = 3700 }          -- the GULL TRENCH's far end (its capsule ends at -2200, 3800, r 520)
M.BACK = { -2300, 0, 3650, 180 }          -- out of the deep: on the trench floor, the drop-off ahead
M.OPEN = { credits = true }
M.stats = { applied = 0, mazeRects = 0, shaped = 0 }

local function find(list, id) for i, e in ipairs(list or {}) do if e.id == id then return i, e end end return nil end
local function add(room, list, e)
  room[list] = room[list] or {}
  if not find(room[list], e.id) then room[list][#room[list] + 1] = e end
end

-- the undertow rectangles of one maze section: every cell (cell u) of the section's rect whose centre is farther than
-- w / 2 from the lane, merged (pure; the tests count them and walk the lane)
function M.mazeRects(sec, cell)
  cell = cell or sec.cell or 12
  local x0, z0, x1, z1 = sec.x0, sec.z0, sec.x1, sec.z1
  local grid = { nx = math.ceil((x1 - x0) / cell), nz = math.ceil((z1 - z0) / cell), c = cell, x0 = x0, z0 = z0 }
  local half = (sec.w or 40) / 2
  local lane = sec.lane or {}
  local off = function(i, j)
    if i < 1 or j < 1 or i > grid.nx or j > grid.nz then return false end
    local x, z = x0 + (i - 0.5) * cell, z0 + (j - 0.5) * cell
    for k = 1, #lane - 1 do
      if Shape.segDist(x, z, lane[k][1], lane[k][2], lane[k + 1][1], lane[k + 1][2]) <= half then return false end
    end
    return true
  end
  return Shape.merge(grid, off)
end

function M.applyMaze(room)
  local oc = room and room.ocean
  if not (oc and oc.maze) or oc._mazeDone then return 0 end
  oc.currents = oc.currents or {}
  local n = 0
  for _, sec in ipairs(oc.maze) do
    for k, r in ipairs(M.mazeRects(sec)) do
      oc.currents[#oc.currents + 1] = { id = "maze_" .. tostring(sec.id) .. "_" .. k, x0 = r[1], z0 = r[2], x1 = r[3], z1 = r[4], dir = { 0, -1 },
        speed = 40, back = sec.back, line = sec.line or "undertow", maze = sec.id }
      n = n + 1
    end
  end
  oc._mazeDone = true
  M.stats.mazeRects = M.stats.mazeRects + n
  return n
end

function M.apply(c)
  if not (c and c.rooms) then return false, "no content" end
  pcall(function() require("src.colosseum.plus.ocean.OceanRock").install() end)
  for _, room in pairs(c.rooms) do
    if type(room) == "table" and type(room.ocean) == "table" then
      M.applyMaze(room)
      if room.ocean.shape and not room.ocean._faces then
        local ok = pcall(Shape.build, room)
        if ok then M.stats.shaped = M.stats.shaped + 1 end
      end
    end
  end
  -- THE DROP-OFF on the seabed's Gull Trench
  local bed = c.rooms[M.SEABED]
  if bed then
    local entry = bed._kyogre1
    if not entry then
      local okE, LE = pcall(require, "src.colosseum.plus.legends.LegendEntries")
      if okE then entry = LE.add(bed, M.SEABED, M.KEY, M.BACK) else bed.entries = bed.entries or {}; bed.entries[#bed.entries + 1] = M.BACK; entry = #bed.entries end
      bed._kyogre1 = entry
    end
    local D = M.DROP
    add(bed, "doors", { id = "lq05_dropoff", x = D.x, y = 0, z = D.z, r = 18, h = 4000, to = { room = M.SHELF, entry = 1 }, when = M.OPEN, _kyogre1 = true })
    add(bed, "obstacles", { id = "lq05_dropoff_sign", kind = "sign", x = D.x + 50, y = 0, z = D.z - 60, look = "lq05.dropoff_sign" })
    local seg = bed.segment
    local dec = seg and seg.decor
    if dec and dec.place and not dec._kyogre1 then
      dec._kyogre1 = true
      local P = dec.place
      P[#P + 1] = { "original2.anchor", D.x - 30, D.z + 30, 180, 1.3 }
      P[#P + 1] = { "original2.buoy", D.x + 34, D.z + 10, 0, 1 }
      P[#P + 1] = { "cipher_lab.metal_crates", D.x + 70, D.z - 20, 200, 0.7 }
      P[#P + 1] = { "lights.barrel_lantern", D.x - 60, D.z - 30, 0, 1, solid = false }
      P[#P + 1] = { "original3.kelp_tall", D.x - 90, D.z + 10, 30, 1.4, solid = false }
      P[#P + 1] = { "original3.kelp_tall", D.x + 100, D.z + 40, 110, 1.2, solid = false }
    end
    -- the deep's way back up lands on the keyed entry
    local shelf = c.rooms[M.SHELF]
    local _, up = find(shelf and shelf.doors, "to_seabed")
    if up and up.to then up.to.room = M.SEABED; up.to.entry = entry end
  end
  M.stats.applied = M.stats.applied + 1
  return true
end

return M
