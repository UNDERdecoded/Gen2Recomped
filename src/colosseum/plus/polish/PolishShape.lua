-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 11: THE ROOM SHAPE BUILDER (shared; any agent may use it from room data).
-- User, 2026-12-18: "we need more rooms like the pyrite caves, a lot of the new rooms are just square boxes". The disc's
-- Pyrite caves (M2_cave_*) are winding, irregular, narrow, on several floor levels (COLOSSEUM_PLUS.md 22-23 has the
-- measured numbers); an hm/HmGround room is a rectangle with box walls. This module turns an ORGANIC PLAN into the
-- records HmGround already understands (ground.walls / ground.levels / ground.ramps), so the drawing, the camera cut
-- (polish/PolishEdge), the rock faces (polish/PolishTerrain), the audit and the COLLISION all come from the same shape.
--
-- CAVES (sculpted rock):
--   local Shape = require("src.colosseum.plus.polish.PolishShape")
--   local out = Shape.cave({
--     x0 = -160, z0 = -240, x1 = 160, z1 = 190,          -- the ground's bounds (the shape is cut to them)
--     outline = { { x, z }, ... },                        -- the walkable floor as a polygon (any winding), and/or
--     paths = { { pts = { { x, z }, ... }, w = 40 } },    -- winding passages (a spline-ish polyline swept with a width;
--                                                         --   w may be a list, one width per point)
--     chambers = { { x, z, r } }, nooks = { { x, z, r } }, -- round rooms / alcoves added to the floor
--     pillars = { { x, z, r } },                          -- rock left standing inside the floor
--     keep = { { x0, z0, x1, z1 } },                      -- rectangles forced open (doorways, porches, puzzle floors)
--     jag = { amp = 14, scale = 40 },                     -- a rough, wandering rock edge (value noise; keep / pillars exact)
--     cell = 8, wallH = 60, seed = 1, rough = 0.25,       -- raster cell (u), rock height, seed, height variance (0..1)
--     lip = { 0.3, 0.65 },                                -- the rock's DEPTH: the first ring of rock is a ledge at 0.3
--                                                         --   of wallH, the second a shoulder at 0.65, the rest full
--     levels = { { outline = {...} | rect = { x0, z0, x1, z1 } | circle = { x, z, r }, h = 16 } }, -- raised floors
--     ramps = { Shape.steps(x0, z0, x1, z1, h0, h1, "x" | "z") },                                  -- flights / ramps
--   })
--   Shape.apply(room.ground, out)        -- appends out.walls / out.levels / out.ramps to the ground (tag shape11)
-- The walls are the rock OUTSIDE the floor, rasterised at `cell` and merged into the fewest boxes (greedy rectangles,
-- per depth ring), each ring a different height: the COLLISION. Round 12: they are tagged `rock12` and DRAWN as one
-- continuous sculpted surface by polish/PolishSculpt (smooth leaning faces following the outline, rounded corners, an
-- overhang lip at the top, strata bands, noise; the camera cut as a continuous slope: rock south of the walk rises with
-- its distance from it) - the boxes are no longer drawn (PolishEdge.drawWalls(def, true)). ground.sculpt = false keeps
-- the round-11 boxes; ground.sculpt = { cell, lean, lip, blur, noise, cut } tunes the surface.
--
-- BUILT INTERIORS (non-rectangular plans):
--   local out = Shape.plan({
--     x0, z0, x1, z1, kind = "L" | "U" | "T" | "rect", arm = 80, side = "w" | "e" (L), wallH = 40, cell = 4,
--     rooms = { { x0, z0, x1, z1 } },                     -- extra wings / bays (union with the plan)
--     mezzanines = { { x0, z0, x1, z1, h = 24, stair = { x0, z0, x1, z1, axis = "x" | "z", up = 1 | -1 } } },
--     catwalks = { { pts = { { x, z }, ... }, w = 14, h = 24 } },
--   })
--   Shape.apply(room.ground, out)
--   "L" = the south band (arm deep) + one side arm (side), "U" = the south band + both side arms, "T" = the north band +
--   a middle stem; the rest of the bounds is solid wall (flat, wallH). The south band is the camera side: the way in.
--
-- Pure Lua, no love.*; deterministic for a seed. Shape.inside(spec, x, z) answers the floor test for tools / tests.

local M = {}
M.stats = { caves = 0, plans = 0, walls = 0, levels = 0 }

local floor, max, min, sqrt, abs = math.floor, math.max, math.min, math.sqrt, math.abs

local function inPoly(poly, x, z)
  local inside, n = false, #poly
  local j = n
  for i = 1, n do
    local xi, zi, xj, zj = poly[i][1], poly[i][2], poly[j][1], poly[j][2]
    if ((zi > z) ~= (zj > z)) and (x < (xj - xi) * (z - zi) / (zj - zi) + xi) then inside = not inside end
    j = i
  end
  return inside
end
M.inPoly = inPoly

local function segDist(px, pz, ax, az, bx, bz)
  local dx, dz = bx - ax, bz - az
  local L = dx * dx + dz * dz
  local t = L > 0 and max(0, min(1, ((px - ax) * dx + (pz - az) * dz) / L)) or 0
  local qx, qz = ax + dx * t, az + dz * t
  return sqrt((px - qx) ^ 2 + (pz - qz) ^ 2), t
end

local function inPath(p, x, z)
  local pts = p.pts
  for i = 1, #pts - 1 do
    local d, t = segDist(x, z, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2])
    local w = p.w
    if type(w) == "table" then w = (w[i] or w[#w]) * (1 - t) + (w[i + 1] or w[#w]) * t end
    if d <= (w or 40) / 2 then return true end
  end
  return false
end

local function inCircles(list, x, z)
  for _, c in ipairs(list or {}) do if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 <= c[3] * c[3] then return true end end
  return false
end
local function inRects(list, x, z)
  for _, r in ipairs(list or {}) do if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then return true end end
  return false
end

local function hash2(i, j, seed)
  local h = (i * 73856093 + j * 19349663 + (seed or 1) * 83492791) % 2147483647
  h = (h * 16807) % 2147483647; h = (h * 16807) % 2147483647
  return (h % 10000) / 10000
end
-- smooth value noise in -1..1 (bilinear over a hash lattice)
local function vnoise(x, z, seed)
  local i, j = math.floor(x), math.floor(z)
  local fx, fz = x - i, z - j
  fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
  local a, b = hash2(i, j, seed), hash2(i + 1, j, seed)
  local c, d = hash2(i, j + 1, seed), hash2(i + 1, j + 1, seed)
  return ((a + (b - a) * fx) * (1 - fz) + (c + (d - c) * fx) * fz) * 2 - 1
end
M.vnoise = vnoise

-- the floor test of a cave spec (spec.jag = { amp = 14, scale = 40 }: the floor's edge wanders by up to amp u - a
-- rough, irregular rock edge instead of the outline's straight runs; `keep` and the pillars are not jagged)
function M.inside(spec, x, z)
  if inRects(spec.keep, x, z) then return true end
  if inCircles(spec.pillars, x, z) then return false end
  local jg = spec.jag
  if jg then
    local sc, amp = jg.scale or 40, jg.amp or 14
    x = x + vnoise(x / sc, z / sc, (spec.seed or 1) * 2 + 1) * amp
    z = z + vnoise(x / sc + 17.3, z / sc + 5.1, (spec.seed or 1) * 2 + 2) * amp
  end
  if spec.outline and inPoly(spec.outline, x, z) then return true end
  for _, p in ipairs(spec.paths or {}) do if inPath(p, x, z) then return true end end
  if inCircles(spec.chambers, x, z) or inCircles(spec.nooks, x, z) then return true end
  return false
end

local function hash(i, j, seed)
  local h = (i * 73856093 + j * 19349663 + (seed or 1) * 83492791) % 2147483647
  h = (h * 16807) % 2147483647
  return (h % 1000) / 1000
end

-- greedy rectangles over a cell grid: cls[j][i] = class (nil = empty) -> { { i0, j0, i1, j1, class } }
local function greedy(cls, ni, nj)
  local used, out = {}, {}
  for j = 0, nj - 1 do
    used[j] = used[j] or {}
    for i = 0, ni - 1 do
      local c = cls[j] and cls[j][i]
      if c and not used[j][i] then
        local i1 = i
        while i1 + 1 < ni and cls[j][i1 + 1] == c and not used[j][i1 + 1] do i1 = i1 + 1 end
        local j1 = j
        while j1 + 1 < nj do
          local ok = true
          for ii = i, i1 do if not (cls[j1 + 1] and cls[j1 + 1][ii] == c) or (used[j1 + 1] and used[j1 + 1][ii]) then ok = false; break end end
          if not ok then break end
          j1 = j1 + 1
        end
        for jj = j, j1 do used[jj] = used[jj] or {}; for ii = i, i1 do used[jj][ii] = true end end
        out[#out + 1] = { i, j, i1, j1, c }
      end
    end
  end
  return out
end

local function rasterLevels(spec, levels, x0, z0, C, ni, nj, floorTest)
  local out = {}
  for _, l in ipairs(levels or {}) do
    local cls = {}
    for j = 0, nj - 1 do
      cls[j] = {}
      for i = 0, ni - 1 do
        local x, z = x0 + (i + 0.5) * C, z0 + (j + 0.5) * C
        local hit
        if l.outline then hit = inPoly(l.outline, x, z)
        elseif l.circle then hit = (x - l.circle[1]) ^ 2 + (z - l.circle[2]) ^ 2 <= l.circle[3] ^ 2
        elseif l.rect then hit = x >= l.rect[1] and x <= l.rect[3] and z >= l.rect[2] and z <= l.rect[4] end
        if hit and (not floorTest or floorTest(x, z)) then cls[j][i] = 1 end
      end
    end
    for _, r in ipairs(greedy(cls, ni, nj)) do
      out[#out + 1] = { x0 + r[1] * C, z0 + r[2] * C, x0 + (r[3] + 1) * C, z0 + (r[4] + 1) * C, l.h or 16, shape11 = true }
    end
  end
  return out
end

-- a flight of steps / a ramp (HmGround draws ramps as stairs): h0 at the low edge (x0 or z0), h1 at the high one
function M.steps(x0, z0, x1, z1, h0, h1, axis) return { x0, z0, x1, z1, h0 or 0, h1 or 16, axis = axis or "z", shape11 = true } end

function M.cave(spec)
  local C = spec.cell or 8
  local x0, z0, x1, z1 = spec.x0, spec.z0, spec.x1, spec.z1
  local ni, nj = floor((x1 - x0) / C + 0.5), floor((z1 - z0) / C + 0.5)
  local H = spec.wallH or 60
  local lip = spec.lip or { 0.3, 0.65 }
  local rough = spec.rough or 0.25
  -- floor cells, then the depth ring of every rock cell (BFS from the floor)
  local isFloor, ring, q = {}, {}, {}
  for j = 0, nj - 1 do
    isFloor[j], ring[j] = {}, {}
    for i = 0, ni - 1 do
      if M.inside(spec, x0 + (i + 0.5) * C, z0 + (j + 0.5) * C) then isFloor[j][i] = true; ring[j][i] = 0; q[#q + 1] = { i, j } end
    end
  end
  local h = 1
  while h <= #q do
    local i, j = q[h][1], q[h][2]; h = h + 1
    local r = ring[j][i]
    if r < 3 then
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } }) do
        local ii, jj = i + d[1], j + d[2]
        if ii >= 0 and jj >= 0 and ii < ni and jj < nj and ring[jj][ii] == nil then ring[jj][ii] = r + 1; q[#q + 1] = { ii, jj } end
      end
    end
  end
  -- rock classes: ring 1 = ledge, 2 = shoulder, 3+ = full (two roughness variants per 3x3 block)
  local cls = {}
  for j = 0, nj - 1 do
    cls[j] = {}
    for i = 0, ni - 1 do
      if not isFloor[j][i] then
        local r = ring[j][i] or 3
        local v = hash(floor(i / 3), floor(j / 3), spec.seed) < 0.5 and 0 or 1
        cls[j][i] = (r == 1 and 10 or (r == 2 and 20 or 30)) + v
      end
    end
  end
  local walls = {}
  for _, b in ipairs(greedy(cls, ni, nj)) do
    local c = b[5]
    local base = (c >= 30) and 1 or ((c >= 20) and lip[2] or lip[1])
    local var = (c % 10 == 1) and (1 - rough * 0.5) or 1
    local hh = math.max(6, floor(H * base * var + 0.5))
    walls[#walls + 1] = { x0 + b[1] * C, z0 + b[2] * C, x0 + (b[3] + 1) * C, z0 + (b[4] + 1) * C, hh, shape11 = true, rock12 = true, ring13 = hh, full13 = math.max(hh, floor(H * var + 0.5)) } -- (polish12: rock12 = drawn by polish/PolishSculpt; polish13: ring13 / full13 = its ring height / the full rock height, see PolishSculpt `steep`)
  end
  local levels = rasterLevels(spec, spec.levels, x0, z0, C, ni, nj, function(x, z) return M.inside(spec, x, z) end)
  local ramps = {}
  for _, r in ipairs(spec.ramps or {}) do local c = {}; for k, v in pairs(r) do c[k] = v end; c.shape11 = true; ramps[#ramps + 1] = c end
  M.stats.caves = M.stats.caves + 1
  return { walls = walls, levels = levels, ramps = ramps, cells = { ni = ni, nj = nj, C = C } }
end

-- the plan's floor rectangles
local function planRects(spec)
  local x0, z0, x1, z1, a = spec.x0, spec.z0, spec.x1, spec.z1, spec.arm or 80
  local k = spec.kind or "rect"
  local R = {}
  if k == "L" then
    R[#R + 1] = { x0, z1 - a, x1, z1 }
    if (spec.side or "w") == "w" then R[#R + 1] = { x0, z0, x0 + a, z1 } else R[#R + 1] = { x1 - a, z0, x1, z1 } end
  elseif k == "U" then
    R[#R + 1] = { x0, z1 - a, x1, z1 }; R[#R + 1] = { x0, z0, x0 + a, z1 }; R[#R + 1] = { x1 - a, z0, x1, z1 }
  elseif k == "T" then
    local cx = (x0 + x1) / 2
    R[#R + 1] = { x0, z0, x1, z0 + a }; R[#R + 1] = { cx - a / 2, z0, cx + a / 2, z1 }
  else R[#R + 1] = { x0, z0, x1, z1 } end
  for _, r in ipairs(spec.rooms or {}) do R[#R + 1] = r end
  return R
end
M.planRects = planRects

function M.plan(spec)
  local C = spec.cell or 4
  local x0, z0, x1, z1 = spec.x0, spec.z0, spec.x1, spec.z1
  local ni, nj = floor((x1 - x0) / C + 0.5), floor((z1 - z0) / C + 0.5)
  local R = planRects(spec)
  local cls = {}
  for j = 0, nj - 1 do
    cls[j] = {}
    for i = 0, ni - 1 do if not inRects(R, x0 + (i + 0.5) * C, z0 + (j + 0.5) * C) then cls[j][i] = 1 end end
  end
  local walls = {}
  for _, b in ipairs(greedy(cls, ni, nj)) do walls[#walls + 1] = { x0 + b[1] * C, z0 + b[2] * C, x0 + (b[3] + 1) * C, z0 + (b[4] + 1) * C, spec.wallH or 40, shape11 = true } end
  local levels, ramps = {}, {}
  for _, m in ipairs(spec.mezzanines or {}) do
    levels[#levels + 1] = { m[1], m[2], m[3], m[4], m.h or 24, shape11 = true }
    local s = m.stair
    if s then
      local up = s.up or 1
      ramps[#ramps + 1] = M.steps(s[1], s[2], s[3], s[4], up > 0 and 0 or (m.h or 24), up > 0 and (m.h or 24) or 0, s.axis or "z")
    end
  end
  for _, cw in ipairs(spec.catwalks or {}) do
    local path = { pts = cw.pts, w = cw.w or 14 }
    local lv = rasterLevels(spec, { { h = cw.h or 24, rect = { x0, z0, x1, z1 } } }, x0, z0, C, ni, nj, function(x, z) return inPath(path, x, z) end)
    for _, l in ipairs(lv) do levels[#levels + 1] = l end
  end
  M.stats.plans = M.stats.plans + 1
  return { walls = walls, levels = levels, ramps = ramps, rects = R }
end

-- append a builder's output to a ground record (idempotent per output table)
function M.apply(g, out)
  if not (g and out) or out._applied then return g end
  out._applied = true
  for _, key in ipairs({ "walls", "levels", "ramps" }) do
    if out[key] and #out[key] > 0 then
      g[key] = g[key] or {}
      for _, w in ipairs(out[key]) do g[key][#g[key] + 1] = w end
      if key == "walls" then M.stats.walls = M.stats.walls + #out[key] elseif key == "levels" then M.stats.levels = M.stats.levels + #out[key] end
    end
  end
  return g
end

return M
