-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 3: the SEABED MAP (user feedback 2026-12-16: "The SEA should have MANY different
-- DIVE locations, with UNDERWATER sea areas all on the SAME MAP for the sea, with some areas only accessible from
-- other dive locations, similar to how Hoenn does it.").
--
-- One connected underwater road room (`rooms/sea_s1_deep.lua`) under the SALTWIND SEA: the same segment frame
-- and chunks as `sea_s1`, so a point (x, z) of the sea is the same (x, z) on the seabed - every DIVE spot lands at
-- the matching seabed point and every light shaft surfaces at the matching sea point. PURE (the terrain worker
-- builds the seabed's grids with it). The def:
--   seabed = { level (the surface above), floor (the open seabed's height),
--     regions = { <id> = { title, biomes = { all | sand | hardpan | green | rock = { table, night, rate } } } },
--     shapes = { { id, region, a = { x, z }, b = { x, z }, r, depth?, kelp?, coral?, ruins? } } - capsules of OPEN
--       water; everything else is rock rising to just under the surface (the walls between seabed regions),
--     tunnels = { { a, b, r } } - open water through island roots and walls (the only way into some regions),
--     islands = { { id, x, z, r, h } } (the sea's islands: their roots stand as rock pillars to the surface),
--     rings = { { id, x, z, inner, outer } } (a cliff-ring atoll's root: a wall unless a tunnel cuts it) }
-- Swimming on the seabed is walking on its floor (Wes swims: hm/HmUnderwater); rock BLOCKS (seg.biomePush).

local M = {}
local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max
local B = require("src.colosseum.plus.road.RoadBiome")
local vnoise, sstep = B.vnoise, B.sstep

M.WALL_RISE = 170     -- u over which a wall climbs from the floor to its top
M.TOP_BELOW = 14      -- a wall's top stays this far under the surface
M.PAL = { [1] = { 196, 186, 152 }, [2] = { 188, 150, 140 }, [4] = { 92, 100, 98 }, [8] = { 92, 120, 86 }, [7] = { 170, 160, 132 } }

local function capDist(c, x, z)
  local ax, az, bx, bz = c.a[1], c.a[2], c.b[1], c.b[2]
  local ex, ez = bx - ax, bz - az
  local l2 = ex * ex + ez * ez
  local t = l2 > 0 and ((x - ax) * ex + (z - az) * ez) / l2 or 0
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  local px, pz = ax + ex * t, az + ez * t
  return sqrt((x - px) ^ 2 + (z - pz) ^ 2) - (c.r or 200)
end
M.capDist = capDist

function M.prep(d, seed)
  local S = { def = d, level = tonumber(d.level) or 0, floor = tonumber(d.floor) or -170, seed = (seed or 7) + 77,
    shapes = {}, tunnels = {}, islands = {}, rings = {}, regions = d.regions or {} }
  for _, c in ipairs(d.shapes or {}) do
    local a = c.a or { c.x or 0, c.z or 0 }
    S.shapes[#S.shapes + 1] = { id = c.id, region = c.region, a = a, b = c.b or a, r = c.r or 300, depth = c.depth or 0,
      kelp = c.kelp, coral = c.coral, ruins = c.ruins, def = c }
  end
  for _, c in ipairs(d.tunnels or {}) do
    local a = c.a or { c.x or 0, c.z or 0 }
    S.tunnels[#S.tunnels + 1] = { a = a, b = c.b or a, r = c.r or 90 }
  end
  for _, i in ipairs(d.islands or {}) do S.islands[#S.islands + 1] = { id = i.id, x = i.x, z = i.z, r = i.r or 200, h = i.h or 30 } end
  for _, g in ipairs(d.rings or {}) do S.rings[#S.rings + 1] = { id = g.id, x = g.x, z = g.z, inner = g.inner or 300, outer = g.outer or 500 } end
  return S
end

-- the open-water shape nearest inside: d (< 0 inside), the shape
function M.openAt(S, x, z)
  local bd, bs
  for _, c in ipairs(S.shapes) do
    local d = capDist(c, x, z)
    if not bd or d < bd then bd, bs = d, c end
  end
  return bd or 1e9, bs
end
function M.tunnelAt(S, x, z, pad)
  for _, t in ipairs(S.tunnels) do if capDist(t, x, z) < -(pad or 0) then return t end end
  return nil
end
-- an island / ring root's rock at a point: 0 (none) .. 1 (inside the root)
function M.rootAt(S, x, z)
  local best = 0
  for _, i in ipairs(S.islands) do
    local d = sqrt((x - i.x) ^ 2 + (z - i.z) ^ 2)
    local rr = i.r * (0.86 + 0.28 * vnoise(x, z, 180, S.seed + 3))
    local v = sstep(rr + 90, rr * 0.8, d)
    if v > best then best = v end
  end
  for _, g in ipairs(S.rings) do
    local d = sqrt((g.x - x) ^ 2 + (g.z - z) ^ 2)
    local mid, half = (g.inner + g.outer) / 2, (g.outer - g.inner) / 2
    local v = sstep(half + 70, half * 0.7, abs(d - mid))
    if v > best then best = v end
  end
  return best
end

-- the seabed height at a road point (pure)
function M.height(S, x, z)
  local dIn, sh = M.openAt(S, x, z)
  local fl = S.floor + (sh and sh.depth or 0)
  -- the floor: slow swells, sand ripples
  local base = fl + (vnoise(x, z, 520, S.seed) - 0.5) * 30 + (vnoise(x, z, 140, S.seed + 1) - 0.5) * 8
    + math.sin((x * 0.6 + z) / 46 + vnoise(x, z, 300, S.seed + 2) * 4) * 1.4
  local top = S.level - M.TOP_BELOW - vnoise(x, z, 210, S.seed + 4) * 22
  local h = base + (top - base) * sstep(-10, M.WALL_RISE, dIn)
  -- island / ring roots: rock pillars to above the surface
  local root = M.rootAt(S, x, z)
  if root > 0 then h = h + ((S.level + 40) - h) * root end
  -- tunnels: open water cut through walls and roots
  for _, t in ipairs(S.tunnels) do
    local d = capDist(t, x, z)
    if d < 60 then
      local u = sstep(60, -20, d)
      h = h + ((base) - h) * u
    end
  end
  return h
end

-- road5: the rock test through a lazily filled CELL GRID (every move step of Wes / the divers asked the full test:
-- every capsule, tunnel and island root with its noise - 32 ms an update on LOW + JIT off). A cell is decided once
-- from its centre with the cell's half-diagonal as the margin (capDist is 1-Lipschitz; a root's reach is bounded by
-- r * 1.14 + 90): 0 = open for any body up to GRID_R, 1 = rock, 2 = mixed (the exact test runs there).
M.CELL, M.GRID_R = 24, 16
local function cellState(S, cx, cz)
  local cell = M.CELL
  local x, z = (cx + 0.5) * cell, (cz + 0.5) * cell
  local h = cell * 0.7072
  local m = h + M.GRID_R
  for _, t in ipairs(S.tunnels) do if capDist(t, x, z) < m then return 2 end end -- (near a tunnel: exact)
  local nearRoot = false
  for _, i in ipairs(S.islands) do
    if sqrt((x - i.x) ^ 2 + (z - i.z) ^ 2) < i.r * 1.14 + 90 + m then nearRoot = true; break end
  end
  if not nearRoot then
    for _, g in ipairs(S.rings) do
      local d = sqrt((g.x - x) ^ 2 + (g.z - z) ^ 2)
      if abs(d - (g.inner + g.outer) / 2) < (g.outer - g.inner) / 2 + 70 + m then nearRoot = true; break end
    end
  end
  local dIn = M.openAt(S, x, z)
  if dIn > m then return 1 end                   -- rock for every point and body of the cell
  if dIn < -m and not nearRoot then return 0 end -- open for every point and body of the cell
  return 2
end
M.gridStats = { hits = 0, exact = 0, cells = 0 }
function M.solid(S, x, z, r)
  if (r or 4) <= M.GRID_R and not M.NO_GRID then
    local g = S._sgrid
    if not g then g = {}; S._sgrid = g end
    local cx, cz = floor(x / M.CELL), floor(z / M.CELL)
    local k = cx * 65536 + cz
    local v = g[k]
    if not v then v = cellState(S, cx, cz); g[k] = v; M.gridStats.cells = M.gridStats.cells + 1 end
    if v == 0 then M.gridStats.hits = M.gridStats.hits + 1; return false end
    if v == 1 then M.gridStats.hits = M.gridStats.hits + 1; return true end
    M.gridStats.exact = M.gridStats.exact + 1
  end
  return M.solidExact(S, x, z, r)
end

-- solid rock at a road point for a body of radius r? (the exact test)
function M.solidExact(S, x, z, r)
  r = r or 4
  if M.tunnelAt(S, x, z, r * 0.5) then return false end
  local dIn = M.openAt(S, x, z)
  if dIn > -r then return true end
  if M.rootAt(S, x, z) > 0.35 then return true end
  return false
end

-- the nearest free point (road units) from a solid one
M.DIRS = 16
function M.pushOut(S, x, z, r)
  if not M.solid(S, x, z, r) then return x, z, false end
  -- fast path (every frame Wes swims into a wall): straight back inside the nearest open capsule
  local _, sh = M.openAt(S, x, z)
  if sh then
    local ax, az, bx, bz = sh.a[1], sh.a[2], sh.b[1], sh.b[2]
    local ex, ez = bx - ax, bz - az
    local l2 = ex * ex + ez * ez
    local t = l2 > 0 and ((x - ax) * ex + (z - az) * ez) / l2 or 0
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local px, pz = ax + ex * t, az + ez * t
    local dx, dz = x - px, z - pz
    local d = sqrt(dx * dx + dz * dz)
    local lim = sh.r - (r or 4) - 1.5
    if d > lim and d > 1e-6 then
      local nx, nz = px + dx / d * lim, pz + dz / d * lim
      if not M.solid(S, nx, nz, r) then return nx, nz, true end
    end
  end
  -- fast path 2: out of an island's / ring's rock root, straight away from its centre
  for _, i in ipairs(S.islands) do
    local dx, dz = x - i.x, z - i.z
    local d = sqrt(dx * dx + dz * dz)
    local need = i.r * 1.14 + 40 + (r or 4)
    if d < need and d > 1e-6 then
      local nx, nz = i.x + dx / d * need, i.z + dz / d * need
      if not M.solid(S, nx, nz, r) then return nx, nz, true end
    end
  end
  for _, g in ipairs(S.rings) do
    local dx, dz = x - g.x, z - g.z
    local d = sqrt(dx * dx + dz * dz)
    if d > 1e-6 and d > g.inner - 80 and d < g.outer + 80 then
      for _, want in ipairs({ g.inner - 70 - (r or 4), g.outer + 70 + (r or 4) }) do
        local nx, nz = g.x + dx / d * want, g.z + dz / d * want
        if not M.solid(S, nx, nz, r) then return nx, nz, true end
      end
    end
  end
  local rad = 0
  while rad < 64 do
    rad = rad + (rad < 64 and 4 or 16)
    local bx, bz
    for k = 0, M.DIRS - 1 do
      local a = k / M.DIRS * math.pi * 2
      local px, pz = x + math.sin(a) * rad, z + math.cos(a) * rad
      if not M.solid(S, px, pz, r) then bx, bz = px, pz; break end
    end
    if bx then return bx, bz, true end
  end
  return x, z, false
end

-- the kind of a point: sand / coral rubble (hardpan) / kelp bed (green) / rock walls
function M.kind(S, x, z, T)
  local dIn, sh = M.openAt(S, x, z)
  if dIn > 40 or M.rootAt(S, x, z) > 0.5 then return T.KIND.rock end
  if M.tunnelAt(S, x, z, 0) then return T.KIND.wash end
  if sh and sh.kelp and vnoise(x, z, 200, S.seed + 9) > 0.35 then return T.KIND.green end
  if sh and sh.coral and vnoise(x, z, 170, S.seed + 10) > 0.4 then return T.KIND.hardpan end
  if M.SPECKS and vnoise(x, z, 400, S.seed + 11) > 0.72 then return T.KIND.hardpan end -- under1: off (the peak of the noise coloured one thin row of tiles: a long brown slab lay in the cove)
  return T.KIND.sand
end

-- the region record at a road point (wild tables, the HUD)
function M.regionAt(S, x, z)
  local dIn, sh = M.openAt(S, x, z)
  if not sh or dIn > 0 then
    -- a tunnel belongs to the region it opens into
    return nil
  end
  local R = sh.region and S.regions[sh.region]
  if R then R.id = R.id or sh.region end
  return R, sh
end

-- Terrain.segment's object -> the seabed's heights / kinds / blocking (RoadBiome.apply calls this)
function M.apply(s, def, T)
  local S = M.prep(def.seabed, s.seed)
  s.seabed = S
  local fr = s.frame
  function s.heightL(x, z) return M.height(S, x, z) end
  function s.kindL(x, z) return M.kind(S, x, z, T) end
  function s.biomeTint(k, wx, wz, p) return M.PAL[k] or p end
  function s.regionAt(x, z) return (M.regionAt(S, x, z)) end
  function s.biomePush(x, z, r)
    local lx, lz = fr:toLocal(x, z)
    local nx, nz, pushed = M.pushOut(S, lx, lz, r)
    if pushed then x, z = fr:toWorld(nx, nz); M.pushes = (M.pushes or 0) + 1 end
    return x, z, pushed
  end
  return s
end

-- ---- reachability (tests / the report): which shapes connect without leaving the water ---------------------------
-- returns { [shape id] = group number }: shapes that touch (overlap) or share a tunnel are one group
function M.groups(S)
  local parent = {}
  local function find(a) while parent[a] ~= a do a = parent[a] end return a end
  local function union(a, b) parent[find(a)] = find(b) end
  for _, c in ipairs(S.shapes) do parent[c.id] = c.id end
  local function touch(c1, c2)
    -- sample along c1's axis: a point of c1 within c2
    for k = 0, 20 do
      local t = k / 20
      local x = c1.a[1] + (c1.b[1] - c1.a[1]) * t
      local z = c1.a[2] + (c1.b[2] - c1.a[2]) * t
      if capDist(c2, x, z) < c1.r * 0.6 - 30 then return true end
    end
    return false
  end
  for i = 1, #S.shapes do
    for j = i + 1, #S.shapes do
      if touch(S.shapes[i], S.shapes[j]) or touch(S.shapes[j], S.shapes[i]) then union(S.shapes[i].id, S.shapes[j].id) end
    end
  end
  -- a tunnel joins the shapes its two ends open into
  for _, t in ipairs(S.tunnels) do
    local ea, eb
    for _, c in ipairs(S.shapes) do
      if capDist(c, t.a[1], t.a[2]) < 0 then ea = ea or c end
      if capDist(c, t.b[1], t.b[2]) < 0 then eb = eb or c end
    end
    if ea and eb then union(ea.id, eb.id) end
  end
  local out, n, map = {}, 0, {}
  for _, c in ipairs(S.shapes) do
    local r = find(c.id)
    if not map[r] then n = n + 1; map[r] = n end
    out[c.id] = map[r]
  end
  return out, n
end

return M
