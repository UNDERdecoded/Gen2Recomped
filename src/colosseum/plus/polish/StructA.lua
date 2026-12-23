-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH A round 2 (coordinator: "reshape the seven side caves to the shape standard: irregular cave walls instead of
-- rectangles with log partitions, keeping their finds and puzzles reachable"; COLOSSEUM_PLUS.md 23). The road side caves
-- (r1_hollow, r2_grotto, r3_hollow, r4_wellcave, r5_bankcave, r6_shaft, r9_slot) were the 360 x 480 ground rectangle cut
-- by straight rock bars. Each now gets an ORGANIC OUTLINE (polish/PolishShape.cave through polish/PolishStruct, the same
-- record polish/StructB uses): the floor's edge wanders in and out by M.INSET (bays and shoulders, seeded per room), rock
-- pillars stand in the widest floors, nooks open in the shoulders. The puzzle bars stay (they ARE the puzzles: cracked
-- rock, the boulder gates, the STRENGTH sites), and everything the player needs keeps its floor: every find, obstacle,
-- person, door, entry, zone and STRENGTH site is a `keep` box (M.KEEP u round it), the south porch and the bars' gaps
-- too (a gap = the floor between a bar's end and the room's side). The spec is built from the loaded room at apply time.
-- Registered into PolishStruct by one line (as StructB). Pure Lua (no love.*).

local M = {}
M.ROOMS = { ["plus:r1_hollow"] = 11, ["plus:r2_grotto"] = 12, ["plus:r3_hollow"] = 13, ["plus:r4_wellcave"] = 14,
  ["plus:r5_bankcave"] = 15, ["plus:r6_shaft"] = 16, ["plus:r9_slot"] = 19 }
M.INSET = { 10, 44 }      -- u the floor's edge stands in from the ground's bounds (min, max)
M.STEP = 34               -- u between outline points
M.KEEP = 28
M.stats = { rooms = 0, keeps = 0 }

local function rng(seed)
  local k = seed * 7919 + 13
  return function() k = (k * 1103515245 + 12345) % 2147483648; return k / 2147483648 end
end

-- pure: the outline polygon of a room's bounds (counter-clockwise), the south side (the porch) left straight
function M.outline(g, seed)
  local r = rng(seed)
  local x0, z0, x1, z1 = g.x0, g.z0, g.x1, g.z1
  local a, b = M.INSET[1], M.INSET[2]
  local function ins() return a + (b - a) * r() end
  local pts = {}
  pts[#pts + 1] = { x0 + a, z1 }                                                         -- south-west (porch row)
  for z = z1 - M.STEP, z0 + M.STEP, -M.STEP do pts[#pts + 1] = { x0 + ins(), z + (r() - 0.5) * 10 } end -- west side, north
  pts[#pts + 1] = { x0 + ins(), z0 + ins() }
  for x = x0 + M.STEP * 1.5, x1 - M.STEP * 1.5, M.STEP do pts[#pts + 1] = { x + (r() - 0.5) * 10, z0 + ins() } end -- back wall
  pts[#pts + 1] = { x1 - ins(), z0 + ins() }
  for z = z0 + M.STEP, z1 - M.STEP, M.STEP do pts[#pts + 1] = { x1 - ins(), z + (r() - 0.5) * 10 } end -- east side, south
  pts[#pts + 1] = { x1 - a, z1 }
  return pts
end

-- pure: the keep boxes of a room (everything the player needs keeps its floor)
function M.keeps(rec)
  local K = {}
  local k = M.KEEP
  local function box(x, z, r) if type(x) == "number" and type(z) == "number" then K[#K + 1] = { x - r, z - r, x + r, z + r } end end
  for _, l in ipairs({ "finds", "obstacles", "npcs", "doors", "triggers" }) do for _, e in ipairs(rec[l] or {}) do box(e.x, e.z, k + (e.r or 0)) end end
  for _, e in ipairs(rec.props or {}) do if e.talk or e.look then box(e.x, e.z, k) end end
  for _, e in ipairs(rec.entries or {}) do box(e[1], e[3], k + 10) end
  for _, zz in ipairs(rec.zones or {}) do if (zz.w or 999) < 120 then box(zz.x, zz.z, math.max(zz.w or 0, zz.d or 0)) end end
  local okS, Sites = pcall(require, "src.colosseum.plus.hm.StrengthSites34")
  for _, s in ipairs(okS and type(Sites) == "table" and Sites.list or {}) do
    if s.room == rec.id then
      if s.x then box(s.x, s.z, 60) end
      if s.window then K[#K + 1] = { s.window[1], s.window[2], s.window[3], s.window[4] } end
    end
  end
  -- the bars' gaps: the floor between a bar's end and the room's side stays open its whole width
  local g = rec.ground or {}
  for _, w in ipairs(g.walls or {}) do
    if not w.s11 and not w.interiorA then
      if w[1] - g.x0 > 20 then K[#K + 1] = { g.x0, w[2] - 26, w[1], w[4] + 26 } end
      if g.x1 - w[3] > 20 then K[#K + 1] = { w[3], w[2] - 26, g.x1, w[4] + 26 } end
    end
  end
  -- the south porch's row
  K[#K + 1] = { -40, g.z1 - 60, 40, g.z1 + 10 }
  return K
end

-- pure: the PolishStruct record of a room (nil when it is not one of ours)
function M.record(rec)
  local seed = rec and M.ROOMS[rec.id]
  if not seed or type(rec.ground) ~= "table" then return nil end
  local g = rec.ground
  local keep = M.keeps(rec)
  M.stats.keeps = M.stats.keeps + #keep
  return { own = true, cave = { seed = seed, cell = 8, rough = 0.3, jag = { amp = 10, scale = 30 }, lip = { 0.3, 0.62 },
    outline = M.outline(g, seed), keep = keep } }
end

function M.register(PS)
  if type(PS) ~= "table" or type(PS.apply) ~= "function" or PS._structA then return false end
  PS._structA = true
  local orig = PS.apply
  PS.apply = function(rec)
    local mine = rec and rec.id and PS.ROOMS[rec.id] == nil and M.record(rec)
    if mine then
      PS.ROOMS[rec.id] = mine
      local ok, r = pcall(orig, rec)
      PS.ROOMS[rec.id] = nil
      M.stats.rooms = M.stats.rooms + 1
      return ok and r or false
    end
    return orig(rec)
  end
  return true
end

return M
