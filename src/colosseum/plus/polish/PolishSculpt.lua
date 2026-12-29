-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 12: SCULPTED ROCK for the shape builder's walls (polish/PolishShape; COLOSSEUM_PLUS.md 23).
-- Round 11's builder rasterises the rock outside an organic floor and merges it into greedy rectangles; drawn as boxes
-- (HmGround strata, HmDress boxes, PolishTerrain skins per box face) the rock read as STEPPED BLOCKS (GROUDON r1's shots:
-- staircases along every diagonal, flat-topped terraces of cubes). This module draws the same rock as ONE CONTINUOUS
-- SCULPTED SURFACE instead, while the collision stays the boxes (ground.walls is never touched):
--   * a signed distance field of the floor / rock boundary (chamfer distance over a fine grid, blurred: rounded corners),
--   * a height field over it: the rock rises from the floor edge along a leaning face (`lean` u to full height), the
--     ledge / shoulder rings of the builder kept as smooth terraces (the box heights blurred), noise on the tops,
--   * an OVERHANG LIP at the top of each face (the vertices near the top pushed out toward the floor),
--   * strata bands, light / dark masses and a darkened foot in the vertex colour, smooth per-vertex normals,
--   * THE CAMERA CUT kept as a continuous rule: rock with walkable floor north of it (between the field camera and Wes)
--     rises from camCut.h at 0.8 of the line of sight's slope (0.8 tan(pitch) per u of distance from that floor, never
--     above the line itself) - a slope away from the walk instead of PolishEdge's block shelves; within 64 u of the
--     room's south edge (the camera's side) it stays low as a whole.
--   * polish13: THE FRAME RULE replaces that cut by default (see the block in M.field; COLOSSEUM_PLUS.md 23.4): only rock
--     a walk cell's default camera sees between itself and Wes is lowered (to max(camCut.h, the frame's bottom ray +
--     over)); round 12's neighbour minimum smeared caps along whole rows (fixed for both rules). ground.sculpt.los =
--     false keeps the old rule; { over = 10, lat = 4, pitch = 0.85, dist = 80, minWalk } tune the new one.
-- Which walls: those the builder tags `rock12` (PolishShape.cave, round 12) and, for rooms baked before round 12, the
-- `shape11` walls of a non-hall room (a hall's shape11 walls are PolishShape.plan's BUILT walls: never sculpted).
-- ground.sculpt = false switches a room off; ground.sculpt = { cell = 4, lean = 10, lip = 3, blur = 2, noise = 0.12,
-- cut = true|false, rise = 0.8 (the camera-side slope as a share of the line of sight's) } tunes it. PolishEdge.drawWalls(def, true) leaves the sculpted walls out of the box drawing.
-- Pure Lua (no love.*): M.field(def) / M.heightAt(def, x, z) / M.tris(def) are what the tests and the camera guard use.
-- polish14 (the user: the rock still read as FLAT DARK CUT-OUT SHAPES from the top-down camera; GROUDON's LavaRock reads
-- better - its wide concave run, foot crevice, strata shelf and crest shading generalised here): ROCK THAT READS AS CLIFFS
-- FROM ABOVE -
--   * the face LEANS (default lean 14 u, was 10) in a STEPPED profile (treads and risers whose height wanders): ledges
--     the camera sees, broken / uneven tops (ridged crag noise on the crest);
--   * the vertex colour is a baked light model (M.shade): the disc towns' sun (PolishRelief.SUN, from the back left),
--     tops brighter than faces, a LIT RIM along every convex top edge (brighter on the sun's side), dark creases, a
--     strong ambient-occlusion foot, strata bands on the faces, warm / cool colour masses;
--   * COVER settled on the tops and ledges per biome (snow, grass, sand, dust, regolith: M.COVER by room id through
--     M.tag at content load, or ground.sculpt.cover = name | { r, g, b }; false = none);
--   * a translucent FOOT SHADOW on the floor (ambient occlusion + the rock's cast shadow away from the sun; M.shadowVerts),
--   * BOULDERS and rubble at the feet (faceted, inside the rock's collision; M.boulders).
--   ground.sculpt = { lean, steps (0 = smooth), crag, rim, ao, shadow = false, boulders = false, cover } tunes it.

local M = {}
M.stats = { builds = 0, tris = 0, ms = 0, cells = 0 }
M.LOS = true -- polish13: the frame rule (false = round 12's blanket cap; the kit's "before")
M.BUDGET = 7000 -- rock quads per room (about twice as many triangles) before the grid coarsens

local floor, min, max, sqrt, abs, sin = math.floor, math.min, math.max, math.sqrt, math.abs, math.sin

local function hash2(i, j, seed)
  local h = (i * 73856093 + j * 19349663 + (seed or 1) * 83492791) % 2147483647
  h = (h * 16807) % 2147483647; h = (h * 16807) % 2147483647
  return (h % 10000) / 10000
end
local function vnoise(x, z, seed)
  local i, j = floor(x), floor(z)
  local fx, fz = x - i, z - j
  fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
  local a, b = hash2(i, j, seed), hash2(i + 1, j, seed)
  local c, d = hash2(i, j + 1, seed), hash2(i + 1, j + 1, seed)
  return ((a + (b - a) * fx) * (1 - fz) + (c + (d - c) * fx) * fz) * 2 - 1
end
M.vnoise = vnoise

-- polish14: the face profile (t = 0 at the foot .. 1 at the face's full height): a concave rise (LavaRock's) mixed with
-- `steps` treads and risers (ledges the top-down camera sees), the tread line wandering with w (-1..1)
M.LEAN, M.NOISE, M.STEPS, M.CRAG = 14, 0.16, 3, 0.16
local function smooth(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end
M.smooth = smooth
function M.profile(t, steps, w)
  if t <= 0 then return 0 end
  if t >= 1 then return 1 end
  local base = 1 - (1 - t) ^ 2.3
  if not steps or steps <= 0 then return base end
  local q = base * steps + 0.22 * (w or 0)
  local fl = floor(q)
  local st = (fl + smooth(((q - fl) - 0.3) / 0.7)) / steps
  return max(0, min(1, base * 0.5 + st * 0.5))
end

-- is a wall record sculpted in this room?
function M.sculpted(def, w)
  if not def or def.sculpt == false then return false end
  if w.rock12 then return true end
  return w.shape11 == true and (def.kind or "hall") ~= "hall"
end

function M.active(def)
  if not (def and def.walls and def.x0 and def.x1 and def.z0 and def.z1) or def.sculpt == false then return false end
  for _, w in ipairs(def.walls) do if M.sculpted(def, w) then return true end end
  return false
end

local function opt(def, k, d)
  local s = type(def.sculpt) == "table" and def.sculpt or nil
  local v = s and s[k]
  if v == nil then return d end
  return v
end

-- THE FIELD: corner grid (ni + 1) x (nj + 1) of the room's bounds: s (signed distance to the rock edge, u, > 0 in rock),
-- ht (the target rock height), h (the drawn height), lift (x / z push), cached on the def per wall list
function M.field(def)
  if not M.active(def) then return nil end
  local c = def._sculpt12
  if c and c.src == def.walls and c.n == #def.walls then return c end
  local t0 = os.clock()
  local x0, z0, x1, z1 = def.x0, def.z0, def.x1, def.z1
  local C = opt(def, "cell", 4)
  while ((x1 - x0) / C) * ((z1 - z0) / C) > 24000 do C = C + 2 end
  -- a triangle budget (phones): the rock's area in grid quads kept under M.BUDGET (a coarser grid for big rock masses)
  local rockA = 0
  for _, w in ipairs(def.walls) do
    if M.sculpted(def, w) then rockA = rockA + max(0, min(x1, w[3]) - max(x0, w[1])) * max(0, min(z1, w[4]) - max(z0, w[2])) end
  end
  if not (type(def.sculpt) == "table" and def.sculpt.cell) then while rockA / (C * C) > M.BUDGET do C = C + 1 end end
  local ni, nj = math.ceil((x1 - x0) / C), math.ceil((z1 - z0) / C)
  -- cell classes: rock height (sculpted wall) or floor (0)
  local rockH, isRock = {}, {}
  for j = 0, nj - 1 do rockH[j], isRock[j] = {}, {} end
  local anyH = 0
  -- polish13 `steep` (with the frame rule): the shape builder's ledge / shoulder rings (a depth cue for the camera side)
  -- stand at the full rock height; the frame rule lowers only what the camera needs lowered, so the back and side walls
  -- read as tall walls. A ring a room lowered after the builder (LEGENDS' frontCap / low strips: w[5] < ring13) is kept.
  local steep = opt(def, "steep", true) ~= false and opt(def, "los", M.LOS) ~= false and opt(def, "cut", true) ~= false
  for _, w in ipairs(def.walls) do
    if M.sculpted(def, w) then
      local h = w[5] or def.wallH or 60
      if steep and w.full13 and w.ring13 and h >= w.ring13 - 0.01 then h = h + (w.full13 - w.ring13) end
      anyH = max(anyH, h)
      local i0, i1 = max(0, floor((w[1] - x0) / C + 0.5)), min(ni - 1, floor((w[3] - x0) / C - 0.5))
      local j0, j1 = max(0, floor((w[2] - z0) / C + 0.5)), min(nj - 1, floor((w[4] - z0) / C - 0.5))
      for j = j0, j1 do
        local zc = z0 + (j + 0.5) * C
        if zc > w[2] and zc < w[4] then
          for i = i0, i1 do
            local xc = x0 + (i + 0.5) * C
            if xc > w[1] and xc < w[3] then isRock[j][i] = true; if h > (rockH[j][i] or 0) then rockH[j][i] = h end end
          end
        end
      end
    end
  end
  -- chamfer distances (cells): to the nearest floor (rock cells) / nearest rock (floor cells)
  local BIG = 1e9
  local function chamfer(want)
    local d = {}
    for j = 0, nj - 1 do d[j] = {}; for i = 0, ni - 1 do d[j][i] = (isRock[j][i] == true) == want and 0 or BIG end end
    local R2 = 1.41421356
    for j = 0, nj - 1 do
      for i = 0, ni - 1 do
        local v = d[j][i]
        if v > 0 then
          if i > 0 then v = min(v, d[j][i - 1] + 1) end
          if j > 0 then v = min(v, d[j - 1][i] + 1); if i > 0 then v = min(v, d[j - 1][i - 1] + R2) end; if i < ni - 1 then v = min(v, d[j - 1][i + 1] + R2) end end
          d[j][i] = v
        end
      end
    end
    for j = nj - 1, 0, -1 do
      for i = ni - 1, 0, -1 do
        local v = d[j][i]
        if v > 0 then
          if i < ni - 1 then v = min(v, d[j][i + 1] + 1) end
          if j < nj - 1 then v = min(v, d[j + 1][i] + 1); if i < ni - 1 then v = min(v, d[j + 1][i + 1] + R2) end; if i > 0 then v = min(v, d[j + 1][i - 1] + R2) end end
          d[j][i] = v
        end
      end
    end
    return d
  end
  local toFloor, toRock = chamfer(false), chamfer(true) -- (want = false: the floor cells are the sources)
  local function cellS(i, j)
    if i < 0 or j < 0 or i >= ni or j >= nj then
      local ii, jj = max(0, min(ni - 1, i)), max(0, min(nj - 1, j))
      local s = cellS(ii, jj)
      return s + C * max(abs(i - ii), abs(j - jj)) -- (past the bounds: the perimeter's rock)
    end
    if isRock[j][i] then return (min(toFloor[j][i], 1e6) - 0.5) * C end
    return -(min(toRock[j][i], 1e6) - 0.5) * C
  end
  local function cellH(i, j)
    i, j = max(0, min(ni - 1, i)), max(0, min(nj - 1, j))
    return rockH[j][i] or 0
  end
  -- corners: s and the target height (the mean of the four cells around)
  local S, HT = {}, {}
  for j = 0, nj do
    S[j], HT[j] = {}, {}
    for i = 0, ni do
      S[j][i] = (cellS(i - 1, j - 1) + cellS(i, j - 1) + cellS(i - 1, j) + cellS(i, j)) / 4
      local hs, nh = 0, 0
      for _, q in ipairs({ { i - 1, j - 1 }, { i, j - 1 }, { i - 1, j }, { i, j } }) do local hh = cellH(q[1], q[2]); if hh > 0 then hs = hs + hh; nh = nh + 1 end end
      HT[j][i] = nh > 0 and hs / nh or 0
    end
  end
  -- blur: rounded corners (s) and smooth terraces (ht)
  local function blur(G, passes, keepZero)
    for _ = 1, passes do
      local N = {}
      for j = 0, nj do
        N[j] = {}
        for i = 0, ni do
          local acc, w = 0, 0
          for dj = -1, 1 do
            local row = G[j + dj]
            if row then
              for di = -1, 1 do
                local v = row[i + di]
                if v and not (keepZero and v <= 0) then local k = (di == 0 and dj == 0) and 4 or ((di == 0 or dj == 0) and 2 or 1); acc = acc + v * k; w = w + k end
              end
            end
          end
          N[j][i] = (keepZero and G[j][i] <= 0) and G[j][i] or (w > 0 and acc / w or G[j][i])
        end
      end
      G = N
    end
    return G
  end
  local passes = opt(def, "blur", 2)
  S = blur(S, passes, false)
  HT = blur(HT, passes + 1, true)
  -- heights: a leaning face (lean u from the floor edge to the full height), noise on the tops
  local lean = opt(def, "lean", M.LEAN)
  local noise = opt(def, "noise", M.NOISE)
  local seed = opt(def, "seed", 3)
  local steps = opt(def, "steps", M.STEPS)
  local crag = opt(def, "crag", M.CRAG)
  local H = {}
  for j = 0, nj do
    H[j] = {}
    for i = 0, ni do
      local s, ht = S[j][i], HT[j][i]
      local h = 0
      if s > 0 and ht > 0 then
        local x, z = x0 + i * C, z0 + j * C
        local t = min(1, s / min(lean, 2 + 0.3 * ht)) -- (polish14: a low rock keeps a short run - the slide rocks stay solid)
        local prof = M.profile(t, steps, vnoise(x / 31, z / 31, seed + 13))
        local top = 1 + noise * (0.6 * vnoise(x / 23, z / 23, seed) + 0.4 * vnoise(x / 7, z / 7, seed + 5)) * min(1, t * 1.4)
        -- polish14: broken crests (ridged noise: notches and knobs past the face's top)
        top = top + crag * (0.5 - abs(vnoise(x / 13, z / 13, seed + 7))) * min(1, max(0, (s - lean * 0.8) / 10))
        h = ht * prof * top
      end
      H[j][i] = h
    end
  end
  -- THE CAMERA CUT (continuous): rock with floor north of it is capped by the line of sight from Wes at that floor
  local cc = type(def.camCut) == "table" and def.camCut or {}
  local cutOn = opt(def, "cut", true)
  local capped = 0
  local CAPD = {} -- (polish14: the corners the camera rule lowered: no cover settles on the camera-side shelves)
  local CAP, WALK
  if cutOn and opt(def, "los", M.LOS) ~= false then
    -- polish13: THE FRAME RULE (true line of sight per rock vertex; round 12's blanket cap left canyons without walls).
    -- For every walk cell (floor no wall / block box covers; its level's height) the default field camera stands
    -- dist u back at pitch, 45 deg vertical fov. Rock k u south of that cell, within LAT u of its column (the camera
    -- looks straight north at Wes), is in the frame only above the frame's BOTTOM RAY (eye -> the floor d0 u south of
    -- Wes); below that line it is off screen, so it keeps its height. Rock inside the frame stands no higher than the
    -- bottom ray + `over` (default 8: a lip of rock at the frame's foot; the polish8 audit's screen-fill band stays
    -- under 17 % of the screen) and never under camCut.h. Rock no walk cell sees between the camera and Wes - the back
    -- walls, the side walls, rock past the frame - is not lowered at all.
    CAP = {}
    for j = 0, nj do CAP[j] = {} end
    local ch = opt(def, "camH", cc.h or 12) -- (polish15: ground.sculpt.camH = the sculpted rock's own floor of the cut)
    local pitch, dist = opt(def, "pitch", 0.85), opt(def, "dist", 80)
    local eyeH, back = 9 + sin(pitch) * dist, math.cos(pitch) * dist
    local sB = math.tan(min(1.5, pitch + math.rad(22.5)))
    local d0 = back - eyeH / sB
    local over = opt(def, "over", 10)
    local LAT = opt(def, "lat", 12)
    local Dlim = d0 + (max(anyH, def.wallH or 60) * 1.25 + 10 - over) / sB
    -- walk cells (centres): not rock, not under any collision box; their floor height (levels)
    local boxes = {}
    for _, w in ipairs(def.walls) do boxes[#boxes + 1] = w end
    for _, b in ipairs(def.blocks or {}) do boxes[#boxes + 1] = b end
    local walk = {}
    WALK = walk
    for j = 0, nj - 1 do
      walk[j] = {}
      local zc = z0 + (j + 0.5) * C
      for i = 0, ni - 1 do
        if not isRock[j][i] then
          local xc = x0 + (i + 0.5) * C
          local free = true
          for _, b in ipairs(boxes) do if xc > b[1] and xc < b[3] and zc > b[2] and zc < b[4] then free = false; break end end
          if free then
            local hl = 0
            for _, l in ipairs(def.levels or {}) do if xc >= l[1] and xc <= l[3] and zc >= l[2] and zc <= l[4] then hl = max(hl, l[5] or 30) end end
            walk[j][i] = hl
          end
        end
      end
    end
    -- walk = free cells in a connected walk of at
    -- least `minWalk` cells (the shape builder's one- / two-cell pockets inside the rock are no walk: round 12's rule
    -- lowered every rock mass south of such a pocket)
    local er = {}
    for j = 0, nj - 1 do
      er[j] = {}
      for i = 0, ni - 1 do
        local h = walk[j][i]
        if h then er[j][i] = h end -- (polish13 audit: no erosion - a narrow corridor eroded to nothing lost its cut)
      end
    end
    local minWalk = opt(def, "minWalk", math.ceil(400 / (C * C)))
    local seen = {}
    for j = 0, nj - 1 do seen[j] = {} end
    for j0 = 0, nj - 1 do
      for i0 = 0, ni - 1 do
        if er[j0][i0] and not seen[j0][i0] then
          local comp, q, qi = {}, { { i0, j0 } }, 1
          seen[j0][i0] = true
          while qi <= #q do
            local c0 = q[qi]; qi = qi + 1
            comp[#comp + 1] = c0
            for _, dd in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
              local a, b = c0[1] + dd[1], c0[2] + dd[2]
              if a >= 0 and b >= 0 and a < ni and b < nj and er[b][a] and not seen[b][a] then seen[b][a] = true; q[#q + 1] = { a, b } end
            end
          end
          if #comp < minWalk then for _, c0 in ipairs(comp) do er[c0[2]][c0[1]] = nil end end
        end
      end
    end
    walk = er
    WALK = walk
    local L = math.ceil(LAT / C)
    -- the zoomed-out phone camera (dist 330) sees rock far south of Wes: within `zoomD` u it stands no more than `zoomH`
    -- over the walk (the audit's zoom-cam screen-fill line, ~21 % of the frame)
    local zoomH, zoomD = opt(def, "zoomH", 66), opt(def, "zoomD", 140)
    -- near the camera itself (the frame's foot, d up to the eye's distance) the rock stays under 3/4 of the eye's height:
    -- the audit's band of a 60 u block 10 u in front of the eye filled 70 % of the frame
    local nearMax = opt(def, "nearMax", 0.72 * eyeH)
    Dlim = max(Dlim, back + 14)
    local K = math.ceil(max(Dlim, zoomD) / C) + 1
    for j = 0, nj do
      local zz = z0 + j * C
      for i = 0, ni do
        if H[j][i] > 0 then
          local cap
          for ci = max(0, i - L), min(ni - 1, i + L - 1) do
            for k = 1, K do
              local cj = j - k
              if cj < 0 then break end
              local hw = walk[cj][ci]
              if hw then
                local d = zz - (z0 + (cj + 0.5) * C)
                local c2 = hw + zoomH
                if d <= Dlim then c2 = hw + min(zoomH, nearMax, max(ch - 1.5 + 1.5 * vnoise((x0 + i * C) / 9, zz / 9, seed + 41), sB * (d - d0) + over)) end
                if not cap or c2 < cap then cap = c2 end
                break
              end
            end
          end
          CAP[j][i] = cap
        end
      end
    end
    -- the neighbours' minimum from a COPY of the row (polish13: round 12 wrote the minimum back in place while walking
    -- the row, so one cap ran east along the whole row - the long flat streaks that took the canyons' walls)
    for j = 0, nj do
      local row = {}
      for i = 0, ni do row[i] = CAP[j][i] end
      for i = 0, ni do
        local cap = row[i]
        for di = -1, 1 do local v = row[i + di]; if v and (not cap or v < cap) then cap = v end end
        if cap and H[j][i] > cap then H[j][i] = cap; capped = capped + 1; CAPD[j * 65536 + i] = true end
        CAP[j][i] = cap
      end
    end
  elseif cutOn then
    local ch = cc.h or 12
    local slope = math.tan(cc.pitch or 0.85)
    local Dmax = math.ceil((max(anyH, def.wallH or 60) * 1.2 - ch) / slope / C) + 2
    CAP = {}
    for j = 0, nj do CAP[j] = {} end
    for i = 0, ni do
      for j = 0, nj do
        local cap
        if S[j][i] > 0 then
          for k = 1, Dmax do
            local jj = j - k
            if jj < 0 then break end
            if S[jj][i] <= 0 then
              -- the cut made continuous: the rock rises from the walk at 0.8 of the line of sight's slope (a full-slope
              -- face filled the frame's foreground - the polish8 audit's c SOUTH screen-fill class; a flat shelf to
              -- PolishEdge's depth D read as box slabs again), broken by noise, never above the line of sight; rock
              -- by the room's south edge (where the camera stands) stays low as a whole (PolishEdge's rule)
              local s0 = max(0, (k - 1) * C)
              local zz = z0 + j * C
              local rise = (zz > z1 - 64) and 0.15 or opt(def, "rise", 0.8)
              cap = ch + rise * slope * s0 + 3 * vnoise((x0 + i * C) / 9, zz / 9, seed + 41)
              cap = max(2, min(cap, ch + slope * s0))
              break
            end
          end
        end
        CAP[j][i] = cap
      end
    end
    -- the neighbours' minimum from a COPY of the row (polish13: round 12 wrote the minimum back in place while walking
    -- the row, so one cap ran east along the whole row - the long flat streaks that took the canyons' walls)
    for j = 0, nj do
      local row = {}
      for i = 0, ni do row[i] = CAP[j][i] end
      for i = 0, ni do
        local cap = row[i]
        for di = -1, 1 do local v = row[i + di]; if v and (not cap or v < cap) then cap = v end end
        if cap and H[j][i] > cap then H[j][i] = cap; capped = capped + 1; CAPD[j * 65536 + i] = true end
        CAP[j][i] = cap
      end
    end
  end
  -- positions: the lip (top of a face pushed out toward the floor), a little jitter off the foot
  local lip = opt(def, "lip", 3)
  local P = {}
  for j = 0, nj do
    P[j] = {}
    for i = 0, ni do
      local x, z, h = x0 + i * C, z0 + j * C, H[j][i]
      local px, pz = x, z
      if h > 0.2 then
        local ht = max(1, HT[j][i])
        local t = h / ht
        -- the gradient of s (points into the rock)
        local gx = ((S[j][i + 1] or S[j][i]) - (S[j][i - 1] or S[j][i]))
        local gz = ((S[j + 1] and S[j + 1][i] or S[j][i]) - (S[j - 1] and S[j - 1][i] or S[j][i]))
        local gl = sqrt(gx * gx + gz * gz)
        local capd = CAP and CAP[j][i] and h >= CAP[j][i] - 0.5
        if gl > 1e-6 and not capd and S[j][i] < lean + C * 1.5 then
          local b = max(0, 1 - ((t - 0.9) / 0.16) ^ 2)
          local out = lip * b
          px, pz = px - gx / gl * out, pz - gz / gl * out
        end
        local jit = 1.3 * min(1, t * 2)
        px = px + jit * vnoise(x / 9, z / 9, seed + 21)
        pz = pz + jit * vnoise(x / 9 + 31, z / 9 + 7, seed + 22)
      end
      P[j][i] = { px, h, pz }
    end
  end
  local out = { src = def.walls, n = #def.walls, C = C, ni = ni, nj = nj, x0 = x0, z0 = z0, S = S, HT = HT, H = H, P = P, capped = capped, walk = WALK, capd = CAPD }
  def._sculpt12 = out
  M.stats.cells = (ni + 1) * (nj + 1)
  M.stats.ms = (os.clock() - t0) * 1000
  return out
end

-- the drawn rock height at (x, z) (bilinear over the field; 0 on the floor / outside the sculpted rock)
function M.heightAt(def, x, z)
  local F = M.field(def)
  if not F then return 0 end
  local fi, fj = (x - F.x0) / F.C, (z - F.z0) / F.C
  if fi < 0 or fj < 0 or fi > F.ni or fj > F.nj then return 0 end
  local i, j = min(F.ni - 1, floor(fi)), min(F.nj - 1, floor(fj))
  local a, b = fi - i, fj - j
  local H = F.H
  return (H[j][i] * (1 - a) + H[j][i + 1] * a) * (1 - b) + (H[j + 1][i] * (1 - a) + H[j + 1][i + 1] * a) * b
end

-- the sculpted rock as OCCLUDER boxes for audits / tools (the drawn surface, not the collision boxes): every sculpted wall
-- split into strips along z (one grid cell deep by default), each as tall as the highest drawn rock over it (strips under 0.5 u dropped)
function M.occluders(def, strip)
  local F = M.field(def)
  if not F then return {} end
  strip = strip or F.C
  local out = {}
  for _, w in ipairs(def.walls) do
    if M.sculpted(def, w) then
      local z = w[2]
      while z < w[4] - 0.01 do
        local z2 = min(w[4], z + strip)
        local x = w[1]
        while x < w[3] - 0.01 do -- (and pieces across: a wide box's tall far end is not its near end; polish13: 2 cells, the
          local x2 = min(w[3], x + (M.OCC_X or 2 * F.C)) -- frame rule lowers a band only 4 u either side of a walk column)
          local top = 0
          local i0, i1 = max(0, floor((x - F.x0) / F.C)), min(F.ni, math.ceil((x2 - F.x0) / F.C))
          local j0, j1 = max(0, floor((z - F.z0) / F.C)), min(F.nj, math.ceil((z2 - F.z0) / F.C))
          for j = j0, j1 do for i = i0, i1 do local h = F.H[j][i]; if h > top then top = h end end end
          if top >= 0.5 then out[#out + 1] = { x, z, x2, z2, top, rock12 = true } end
          x = x2
        end
        z = z2
      end
    end
  end
  return out
end

-- the surface as triangles: { { p1, p2, p3, n1, n2, n3, k1, k2, k3 } } (k = the vertex shade 0..1.2)
function M.tris(def)
  local F = M.field(def)
  if not F then return {} end
  local P, H, ni, nj = F.P, F.H, F.ni, F.nj
  local seed = opt(def, "seed", 3)
  -- smooth normals from the position grid
  local N, K = {}, {}
  for j = 0, nj do
    N[j], K[j] = {}, {}
    for i = 0, ni do
      local pa, pb = P[j][max(0, i - 1)], P[j][min(ni, i + 1)]
      local pc, pd = P[max(0, j - 1)][i], P[min(nj, j + 1)][i]
      local ax, ay, az = pb[1] - pa[1], pb[2] - pa[2], pb[3] - pa[3]
      local bx, by, bz = pd[1] - pc[1], pd[2] - pc[2], pd[3] - pc[3]
      local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
      if ny < 0 then nx, ny, nz = -nx, -ny, -nz end
      local l = sqrt(nx * nx + ny * ny + nz * nz)
      if l < 1e-9 then N[j][i] = { 0, 1, 0 } else N[j][i] = { nx / l, ny / l, nz / l } end
    end
  end
  -- polish14: the baked light model (M.shade): rims, creases, the foot, strata, colour masses, cover
  local sh = M.shadeOpts(def)
  local MUL = {}
  for j = 0, nj do
    MUL[j] = {}
    for i = 0, ni do
      local h = H[j][i]
      local nb = (H[j][max(0, i - 1)] + H[j][min(ni, i + 1)] + H[max(0, j - 1)][i] + H[min(nj, j + 1)][i]) / 4
      local m = M.shade(sh, P[j][i], N[j][i], h - nb, seed, F.capd and F.capd[j * 65536 + i])
      MUL[j][i] = m
      K[j][i] = m[5]
    end
  end
  F.MUL = MUL
  local out = {}
  for j = 0, nj - 1 do
    for i = 0, ni - 1 do
      local h00, h10, h01, h11 = H[j][i], H[j][i + 1], H[j + 1][i], H[j + 1][i + 1]
      if h00 > 0.2 or h10 > 0.2 or h01 > 0.2 or h11 > 0.2 then
        local a, b, c, d = { i, j }, { i + 1, j }, { i + 1, j + 1 }, { i, j + 1 }
        local tri1, tri2
        if abs(h00 - h11) > abs(h10 - h01) then tri1, tri2 = { a, b, d }, { b, c, d } else tri1, tri2 = { a, b, c }, { a, c, d } end
        for _, t in ipairs({ tri1, tri2 }) do
          local e = { mul = {} } -- (polish14: e.mul[q] = { r, g, b, cover, k } of each vertex; #e stays 9)
          for q = 1, 3 do local ci, cj = t[q][1], t[q][2]; e[q] = P[cj][ci]; e[q + 3] = N[cj][ci]; e[q + 6] = K[cj][ci]; e.mul[q] = MUL[cj][ci] end
          if e[1][2] > 0.2 or e[2][2] > 0.2 or e[3][2] > 0.2 then out[#out + 1] = e end
        end
      end
    end
  end
  return out
end

-- planar uv of one triangle in a sub-rectangle (no wrap: a triangle across a picture tile takes its own origin)
local function triUV(e, tu, tv)
  local nx, ny, nz = (e[4][1] + e[5][1] + e[6][1]), (e[4][2] + e[5][2] + e[6][2]), (e[4][3] + e[5][3] + e[6][3])
  local ua, va = {}, {}
  for q = 1, 3 do
    local p = e[q]
    if abs(ny) > 0.7 * sqrt(nx * nx + ny * ny + nz * nz) then ua[q], va[q] = p[1], p[3]
    elseif abs(nx) > abs(nz) then ua[q], va[q] = p[3], -p[2]
    else ua[q], va[q] = p[1], -p[2] end
  end
  local function fit(a, T)
    local lo, hi = min(a[1], a[2], a[3]), max(a[1], a[2], a[3])
    local o = floor(lo / T) * T
    if hi - o > T then o = hi - T end
    return { max(0, min(1, (a[1] - o) / T)), max(0, min(1, (a[2] - o) / T)), max(0, min(1, (a[3] - o) / T)) }
  end
  return fit(ua, tu), fit(va, tv)
end
M.triUV = triUV

-- ---- polish14: the baked light model, cover, foot shadow, boulders ------------------------------------------------
-- the cover settled on tops and ledges per biome (a colour, 0..255, multiplied with the rock picture like the tint)
M.COVERS = {
  snow = { 250, 252, 255, amt = 0.85, tex = "dust", bias = 0.32 }, frost = { 226, 236, 250, amt = 0.6, tex = "dust" }, grass = { 104, 142, 64, amt = 0.8 },
  sand = { 232, 204, 150, amt = 0.75 }, dust = { 206, 190, 168, amt = 0.45 }, regolith = { 128, 158, 190, amt = 0.55 },
  ash = { 120, 112, 110, amt = 0.4 },
}
-- the cover by room id (M.tag stores the id on the ground at content load; ground.sculpt.cover wins)
M.COVER = {
  ["plus:desert_dugout"] = "sand", ["plus:i1_camp"] = "sand", ["plus:i1_trail"] = "sand", ["plus:i6_yard"] = "sand",
  ["plus:lq02_mesa"] = "sand", ["plus:i5_ridge"] = "grass", ["plus:i5_vista"] = "grass", ["plus:lq01_trail"] = "snow",
  ["plus:ice_cave1"] = "frost", ["plus:ice_cave2"] = "frost", ["plus:lq01_chamber"] = "frost", ["plus:lq14_moon"] = "regolith",
  ["plus:lq14_lab3"] = "dust", ["plus:i7_platform"] = "dust", ["plus:i3_adit"] = "dust", ["plus:i3_gallery"] = "dust",
  ["plus:i3_haulage"] = "dust", ["plus:i8_oreline"] = "dust", ["plus:e3_chute"] = "dust", ["plus:e3_dig"] = "dust",
}
M.AOW, M.AOA, M.CASTA, M.CASTR = 13, 0.55, 0.28, 44 -- the foot shadow: width (u), ambient occlusion alpha at the foot, cast shadow alpha
-- the cover pictures a cover names (`tex`) instead of the room's floor: Mt. Battle's pale grey dust (D2_out) for snow /
-- frost (the ice rooms' floors are the magma cavern's dark rock or turf; times white it reads as settled snow)
M.COVER_TEX = { dust = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 } }
M.SUN = { -0.46, 0.8, -0.38 } -- (= polish/PolishRelief.SUN: the disc towns' light, from the back left)

-- content load (polish/PolishPatch.apply, every + room): the room id onto its ground (the cover table's key)
function M.tag(rec)
  local g = rec and rec.ground
  if type(g) == "table" and rec.id and g._sculptId == nil then g._sculptId = rec.id end
end

function M.coverOf(def)
  local c = opt(def, "cover", nil)
  if c == false then return nil end
  if c == nil then c = def._sculptId and M.COVER[def._sculptId] end
  if c == nil then c = (def.kind == "canyon") and "dust" or "dust" end
  if type(c) == "string" then c = M.COVERS[c] end
  if type(c) ~= "table" then return nil end
  return c
end

function M.shadeOpts(def)
  local sun = opt(def, "sun", M.SUN)
  local l = sqrt(sun[1] ^ 2 + sun[2] ^ 2 + sun[3] ^ 2)
  local st = opt(def, "strata", nil) -- cpsalv5
  return { lx = sun[1] / l, ly = sun[2] / l, lz = sun[3] / l, rim = opt(def, "rim", 0.7), ao = opt(def, "ao", 0.5),
    cover = M.coverOf(def), strata = (M.STRATA5 and type(st) == "table") and st or nil } -- cpsalv5: strata
end

-- cpsalv5 (USER: "Skyfall needs a lot more polish"; SALVAGE-5 item 1, THE LONG FURROW's rock): ground.sculpt.strata =
-- { period = u, amp = 0..1, seam = 0..1, wave = u, warm = { r, g, b }, cool = { r, g, b } } - SANDSTONE BEDS on the steep
-- faces: beds `period` u thick whose line wanders `wave` u, each bed its own brightness (amp) and alternately warm / cool,
-- a dark seam under each bed (seam) and the bed's top lip a little brighter. Baked into the vertex colour (no draw cost).
M.STRATA5 = true -- cpsalv5 (false = the kit's "before")
function M.strataMul(S, x, y, z, up, seed) -- cpsalv5: -> r, g, b multipliers (1, 1, 1 off the faces)
  local face = smooth((0.82 - up) / 0.3)
  if face <= 0 then return 1, 1, 1 end
  local yy = y + (S.wave or 4) * (2 * vnoise(x / 45, z / 45, seed + 41) - 1)
  local u = yy / (S.period or 16)
  local bed = floor(u)
  return M.bedMul(S, bed, u - bed, face, seed) -- cpsalv6 (the bed's colour split out for the sliced faces)
end
function M.bedMul(S, bed, fr, face, seed) -- cpsalv6: bed index + the fraction up it (0 foot .. 1 top), face share 0..1
  local k = 1 + (S.amp or 0.5) * 0.36 * (hash2(bed, 7, seed + 43) - 0.5)
  k = k * (1 - (S.seam or 0.3) * (1 - smooth(fr / 0.12)))          -- the seam at the bed's foot
  k = k * (1 + 0.08 * smooth((fr - 0.82) / 0.18))                   -- the bed's weathered lip
  local wc = (bed % 2 == 0) and (S.warm or { 1.06, 1.0, 0.92 }) or (S.cool or { 0.92, 0.92, 0.96 })
  local r = 1 + face * (k * wc[1] - 1)
  local g = 1 + face * (k * wc[2] - 1)
  local b = 1 + face * (k * wc[3] - 1)
  return r, g, b
end
-- cpsalv6: a room's strata table + the sculpt seed (nil when off) - the sliced tall faces (M.sliceTri) and polish/PolishTerrain's
-- rock skins bed with the SAME beds (SALVAGE-6 r2: the Furrow's walls on screen are this surface, the skins are hidden behind it)
function M.strataOf(def) -- cpsalv6
  if not (M.STRATA5 and type(def) == "table") then return nil end
  local st = opt(def, "strata", nil)
  if type(st) ~= "table" then return nil end
  return st, opt(def, "seed", 3)
end

-- one vertex: p (position), n (normal), cv (its height over the mean of its 4 neighbours: + = a convex edge / crest,
-- - = a crease). -> { r, g, b, cover, k } (r g b = multipliers on the tint, cover 0..1 = the cover colour's share, k =
-- the luminance multiplier the old scalar shade carried)
function M.shade(sh, p, n, cv, seed, capd)
  local x, y, z = p[1], p[2], p[3]
  local up = n[2]
  local diff = max(0, n[1] * sh.lx + n[2] * sh.ly + n[3] * sh.lz)
  -- light: tops brighter than faces whatever the room's lights do; the sun side brighter
  local k = (0.76 + 0.36 * diff) * (0.86 + 0.2 * up)
  -- the rock's own masses and strata (bands only on the faces)
  k = k * (0.88 + 0.2 * (0.5 + 0.5 * vnoise(x / 13 + z / 29, y / 11, seed + 11)))
  if up < 0.8 then
    k = k * (0.92 + 0.1 * sin(y / 4.6 + 2.4 * vnoise(x / 40, z / 40, seed + 19)))
    if (floor(y / 11 + 0.5 * vnoise(x / 50, z / 50, seed + 23)) % 3) == 1 then k = k * 0.84 end
  end
  -- the foot: ambient occlusion where the face meets the floor
  k = k * (1 - sh.ao + sh.ao * smooth(y / 12))
  -- the lit RIM along convex top edges (brighter facing the sun); creases darker
  local rim = smooth((cv - 0.4) / 2.2) * smooth((y - 4) / 8)
  k = k * (1 + sh.rim * rim * (0.6 + 0.7 * diff))
  k = k * (1 - 0.3 * smooth((-cv - 0.6) / 3))
  -- warm / cool colour masses
  local w = vnoise(x / 60, z / 60, seed + 31)
  local r, g, b = k * (1 + 0.07 * w), k * (1 + 0.015 * w), k * (1 - 0.07 * w)
  if sh.strata then local sr, sg, sb = M.strataMul(sh.strata, x, y, z, up, seed); r, g, b = r * sr, g * sg, b * sb end -- cpsalv5: sandstone beds
  -- cover on tops and ledges (patchy), lit by the same light
  local cov = 0
  local C = sh.cover
  if C then
    if M.COVER15 then
      -- polish15 (the coordinator: round 14's grass read as GREEN BLOTCHES - flat paint sheets on the tops): cover only
      -- where the rock is near level (tops and the stepped treads), settled into hollows and shed off crests, its edge
      -- broken by two noise octaves (a coarse patch field and a fine one that frays it), never a whole top
      local flat = smooth((up - 0.8) / 0.15)
      local settle = max(0, min(1.25, 1 + 0.5 * smooth((-cv - 0.2) / 1.5) - 0.8 * smooth((cv - 0.5) / 2)))
      local n1 = vnoise(x / 19, z / 19, seed + 33)
      local n2 = vnoise(x / 6.5, z / 6.5, seed + 34)
      local mask = smooth((0.6 * n1 + 0.4 * n2 + (C.bias or 0.18)) / 0.55) -- (`bias`: snow lies wider than turf)
      cov = flat * smooth((y - 3) / 6) * mask * settle * (C.amt or 0.7)
    else
      cov = smooth((up - 0.68) / 0.2) * smooth((y - 3) / 6) * smooth((vnoise(x / 15, z / 15, seed + 33) + 0.5) / 0.55) * (C.amt or 0.7)
      cov = cov * (1 - 0.6 * smooth((cv - 1.5) / 3)) -- (the very rim stays bare rock: the edge reads)
    end
    if capd then cov = 0 end -- (a camera-side shelf the rule lowered: a cover sheet there read as floor floating over the rock)
  end
  return { r, g, b, cov, k, up }
end

-- polish15: the cover's colour on one vertex - desaturated toward the rock's grey and darker where the rock steepens
-- (a ledge's turf / snow fades into the face instead of a bright sheet ending at a triangle edge)
M.COVER15 = true
local function coverCol(C, m)
  if not M.COVER15 then return C[1], C[2], C[3] end
  local st = 1 - smooth(((m and m[6] or 1) - 0.82) / 0.14)
  local l = C[1] * 0.3 + C[2] * 0.59 + C[3] * 0.11
  local ds, dk = 0.2 + 0.4 * st, 0.9 - 0.25 * st
  return (C[1] + (l - C[1]) * ds) * dk, (C[2] + (l - C[2]) * ds) * dk, (C[3] + (l - C[3]) * ds) * dk
end
M.coverCol = coverCol

-- a vertex colour (0..255) from a shade record over the tint and the cover
local function colourOf(m, base, C, lum, share)
  local r, g, b = base[1] * m[1], base[2] * m[2], base[3] * m[3]
  if C and m[4] > 0 then
    local kk = m[5] * (lum or 1)
    local t = m[4] * (share or 1)
    local cr, cg, cb = coverCol(C, m)
    r, g, b = r + (cr * kk - r) * t, g + (cg * kk - g) * t, b + (cb * kk - b) * t
  end
  return min(255, max(0, floor(r))), min(255, max(0, floor(g))), min(255, max(0, floor(b)))
end
M.colourOf = colourOf

-- the floor height of the room's levels at (x, z) (the foot shadow's base; relief rooms add the relief in PolishRelief)
local function levelAt(def, x, z)
  local hl = 0
  for _, l in ipairs(def.levels or {}) do if x >= l[1] and x <= l[3] and z >= l[2] and z <= l[4] then hl = max(hl, l[5] or 30) end end
  return hl
end

-- THE FOOT SHADOW: per floor corner of the field, ambient occlusion within `aoW` u of the rock + the rock's cast shadow
-- away from the sun (a march toward the sun over the drawn heights). -> { [j] = { [i] = alpha 0..1 } } (nil where none)
function M.shadowField(def)
  local F = M.field(def)
  if not F then return nil end
  local sh = M.shadeOpts(def)
  local aoW, aoA, castA = opt(def, "aoW", M.AOW), opt(def, "aoA", M.AOA), opt(def, "castA", M.CASTA)
  local hl = sqrt(sh.lx * sh.lx + sh.lz * sh.lz)
  local dx, dz = sh.lx / max(1e-6, hl), sh.lz / max(1e-6, hl)
  local tanE = sh.ly / max(1e-6, hl)
  local A = {}
  local S, C = F.S, F.C
  local step = C * 0.75
  for j = 0, F.nj do
    A[j] = {}
    for i = 0, F.ni do
      local s = S[j][i]
      if F.H[j][i] <= 0.2 and s > -(aoW + 60) then
        local x, z = F.x0 + i * C, F.z0 + j * C
        local d = -s
        local a = aoA * (1 - smooth(d / aoW)) ^ 1.3
        if d < M.CASTR then
          local cast = 0
          local t = step
          while t <= M.CASTR do
            local h = M.heightAt(def, x + dx * t, z + dz * t)
            local over = h - t * tanE
            if over > 0 then cast = max(cast, smooth(over / 6)); if cast >= 1 then break end end
            t = t + step
          end
          a = max(a, castA * cast)
        end
        if a > 0.01 then A[j][i] = a end
      end
    end
  end
  return A
end

-- the foot shadow as translucent vertices (black, vertex alpha) over the floor cells next to the rock
function M.shadowVerts(def, S)
  local F = M.field(def)
  local A = F and M.shadowField(def)
  if not A then return {} end
  local v, n = {}, 0
  local r = S and S.rect or { 0, 1, 0, 1 }
  local u0, v0 = (r[1] + r[2]) / 2, (r[3] + r[4]) / 2
  local lift = def._relief and 0.5 or 0.2 -- (relief rooms: PolishRelief lays the patch on the relief and lifts it 0.22 more; the floor's coarser triangles
  -- bow up to ~0.6 u over the patch's own on the trails' grooves - lifted clear of them)
  local C = F.C
  local function put(i, j, a)
    local x, z = F.x0 + i * C, F.z0 + j * C
    v[n + 1], v[n + 2], v[n + 3] = x, levelAt(def, x, z) + lift, z
    v[n + 4], v[n + 5] = u0, v0
    v[n + 6], v[n + 7], v[n + 8], v[n + 9] = 0, 0, 0, floor(255 * a)
    v[n + 10], v[n + 11], v[n + 12] = 0, 1, 0
    n = n + 12
  end
  for j = 0, F.nj - 1 do
    for i = 0, F.ni - 1 do
      local a00, a10, a01, a11 = A[j][i], A[j][i + 1], A[j + 1][i], A[j + 1][i + 1]
      if a00 or a10 or a01 or a11 then
        -- a corner under the rock: as dark as the darkest floor corner of the cell (the rock covers it)
        local amax = max(a00 or 0, a10 or 0, a01 or 0, a11 or 0)
        local function al(a, ci, cj) if a then return a end; return F.H[cj][ci] > 0.2 and amax or 0 end
        local b00, b10, b01, b11 = al(a00, i, j), al(a10, i + 1, j), al(a01, i, j + 1), al(a11, i + 1, j + 1)
        put(i, j, b00); put(i + 1, j, b10); put(i + 1, j + 1, b11)
        put(i, j, b00); put(i + 1, j + 1, b11); put(i, j + 1, b01)
      end
    end
  end
  return v
end

-- BOULDERS at the feet: faceted rocks just inside the rock's collision (the corners 1-2 cells into the rock), kept by
-- a hash; -> triangle records like M.tris (flat normals, the same shade model)
function M.boulders(def)
  local F = M.field(def)
  if not F or opt(def, "boulders", true) == false then return {} end
  local seed = opt(def, "seed", 3)
  local keep = opt(def, "boulderK", 0.09)
  local sh = M.shadeOpts(def)
  local C = F.C
  local out = {}
  local taken = {}
  local function tri(a, b, c)
    local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
    local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
    local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
    local l = sqrt(nx * nx + ny * ny + nz * nz)
    if l < 1e-9 then return end
    nx, ny, nz = nx / l, ny / l, nz / l
    if ny < -0.2 then return end
    local nn = { nx, ny, nz }
    local e = { a, b, c, nn, nn, nn, 1, 1, 1, mul = {} }
    for q = 1, 3 do local m = M.shade(sh, e[q], nn, 0.8 * ny, seed + 5); e.mul[q] = m; e[q + 6] = m[5] end
    out[#out + 1] = e
  end
  for j = 1, F.nj - 1 do
    for i = 1, F.ni - 1 do
      local s = F.S[j][i]
      if s > 0.3 * C and s < 1.6 * C and F.H[j][i] > 0.5 and hash2(i, j, seed + 51) < keep and not taken[j * 100000 + i] then
        local x, z = F.x0 + i * C, F.z0 + j * C
        -- toward the floor (the gradient of s points into the rock)
        local gx = (F.S[j][i + 1] - F.S[j][i - 1]); local gz = (F.S[j + 1][i] - F.S[j - 1][i])
        local gl = sqrt(gx * gx + gz * gz)
        if gl > 1e-6 then
          gx, gz = gx / gl, gz / gl
          local R = 2.4 + 3.4 * hash2(i, j, seed + 52)
          local cx, cz = x - gx * (s - R * 0.35), z - gz * (s - R * 0.35) -- (it pokes out of the face at most 0.65 R)
          local y0 = levelAt(def, cx, cz) - 0.4
          local Hh = R * (0.65 + 0.35 * hash2(i, j, seed + 53))
          local K = 7
          local rot = hash2(i, j, seed + 54) * 6.283
          local ring0, ring1 = {}, {}
          for q = 0, K - 1 do
            local a = rot + q / K * 6.283
            local rr = R * (0.85 + 0.3 * hash2(i * 7 + q, j, seed + 55))
            ring0[q] = { cx + math.cos(a) * rr, y0, cz + sin(a) * rr }
            local a2 = a + 0.45
            local r2 = rr * (0.72 + 0.15 * hash2(i, j * 7 + q, seed + 56))
            ring1[q] = { cx + math.cos(a2) * r2, y0 + Hh * (0.5 + 0.2 * hash2(i + q, j + q, seed + 57)), cz + sin(a2) * r2 }
          end
          local top = { cx + (hash2(i, j, seed + 58) - 0.5) * R * 0.4, y0 + Hh, cz + (hash2(j, i, seed + 58) - 0.5) * R * 0.4 }
          for q = 0, K - 1 do
            local q2 = (q + 1) % K
            tri(ring0[q], ring1[q], ring0[q2]); tri(ring0[q2], ring1[q], ring1[q2])
            tri(ring1[q], top, ring1[q2])
          end
          for dj = -1, 1 do for di = -1, 1 do taken[(j + dj) * 100000 + i + di] = true end end
        end
      end
    end
  end
  M.stats.boulders = #out
  return out
end

-- cpsalv6 (SALVAGE-6 item 1, USER: "Skyfall needs a lot more polish"): THE BEDS MADE VISIBLE. The sculpted surface is a
-- height field: a tall face is ONE triangle from its foot to its top (THE TRENCH: ~1000 tris spanning 20-90 u), so beds
-- sampled at its corners never showed (SALVAGE-5's b/a looked the same; SALVAGE-6 r2: a strata x5 run still unbanded, while
-- a magenta tint and sculpt = false proved the walls on screen ARE this surface). A face taller than 0.8 bed is cut by
-- level planes at each bed's foot and the end of its seam (the planes follow the bed line's wander at the face's centre);
-- every new corner takes the corners' shade (beds divided out) blended, times the beds at its own height. Build time only;
-- the low preset keeps the unsliced faces. M.SLICE6 = false: as before.
M.SLICE6 = true -- cpsalv6
local function lowGfx6() local ok, TFX = pcall(require, "src.colosseum.plus.town.TownFx"); return ok and TFX.lowGfx and TFX.lowGfx() or false end -- cpsalv6
function M.sliceTri(e, fu, fv, St, seed) -- cpsalv6: -> { piece = { { p, n, u, v, m }, ... }, ... } or nil (not tall)
  local per = St.period or 16
  local y1, y2, y3 = e[1][2], e[2][2], e[3][2]
  local lo, hi = min(y1, y2, y3), max(y1, y2, y3)
  if hi - lo <= per * (M.SLICE6_MIN or 1.5) then return nil end -- (shorter faces already carry the beds at their corners)
  local cx, cz = (e[1][1] + e[2][1] + e[3][1]) / 3, (e[1][3] + e[2][3] + e[3][3]) / 3
  local off = (St.wave or 4) * (2 * vnoise(cx / 45, cz / 45, seed + 41) - 1)
  local cuts = {}
  for k = floor((lo + off) / per), floor((hi + off) / per) + 1 do -- one cut at each bed's foot (each slab coloured as its own bed)
    local c = k * per - off
    if c > lo + 0.3 and c < hi - 0.3 then cuts[#cuts + 1] = c end
  end
  if #cuts == 0 then return nil end
  table.sort(cuts)
  local poly = {}
  for q = 1, 3 do
    local m = e.mul and e.mul[q]
    local mm
    if m then
      local sr, sg, sb = M.strataMul(St, e[q][1], e[q][2], e[q][3], m[6] or 0, seed)
      mm = { m[1] / max(1e-3, sr), m[2] / max(1e-3, sg), m[3] / max(1e-3, sb), m[4], m[5], m[6] }
    end
    poly[q] = { p = e[q], n = e[q + 3], u = fu[q], v = fv[q], m = mm, k = e[q + 6] }
  end
  local function lerp(a, b, t)
    local p = { a.p[1] + (b.p[1] - a.p[1]) * t, a.p[2] + (b.p[2] - a.p[2]) * t, a.p[3] + (b.p[3] - a.p[3]) * t }
    local n = { a.n[1] + (b.n[1] - a.n[1]) * t, a.n[2] + (b.n[2] - a.n[2]) * t, a.n[3] + (b.n[3] - a.n[3]) * t }
    local l = sqrt(n[1] * n[1] + n[2] * n[2] + n[3] * n[3]); if l > 1e-9 then n[1], n[2], n[3] = n[1] / l, n[2] / l, n[3] / l end
    local m
    if a.m and b.m then m = {}; for i = 1, 6 do m[i] = a.m[i] + (b.m[i] - a.m[i]) * t end end
    return { p = p, n = n, u = a.u + (b.u - a.u) * t, v = a.v + (b.v - a.v) * t, m = m, k = (a.k or 1) + ((b.k or 1) - (a.k or 1)) * t }
  end
  local function split(pl, c) -- -> below, above
    local bl, ab = {}, {}
    for i = 1, #pl do
      local a, b = pl[i], pl[i % #pl + 1]
      local ya, yb = a.p[2], b.p[2]
      if ya <= c then bl[#bl + 1] = a end
      if ya >= c then ab[#ab + 1] = a end
      if (ya < c and yb > c) or (ya > c and yb < c) then local q = lerp(a, b, (c - ya) / (yb - ya)); bl[#bl + 1] = q; ab[#ab + 1] = q end
    end
    return bl, ab
  end
  local out, rest = {}, poly
  for _, c in ipairs(cuts) do
    local bl, ab = split(rest, c)
    if #bl >= 3 then out[#out + 1] = bl end
    rest = ab
    if #rest < 3 then break end
  end
  if #rest >= 3 then out[#out + 1] = rest end
  local res = {}
  for _, pc in ipairs(out) do -- each slab its OWN bed (a hard line between beds: seam-dark foot .. lit lip), corners copied
    local ys = 0; for _, q in ipairs(pc) do ys = ys + q.p[2] end
    local bed = floor((ys / #pc + off) / per)
    local np = {}
    for i, q in ipairs(pc) do
      local c = { p = q.p, n = q.n, u = q.u, v = q.v, k = q.k }
      if q.m then
        local fr = max(0, min(1, (q.p[2] + off) / per - bed))
        local sr, sg, sb = M.bedMul(St, bed, fr, smooth((0.82 - (q.m[6] or 0)) / 0.3), seed)
        c.mb = { q.m[1] * sr, q.m[2] * sg, q.m[3] * sb, q.m[4], q.m[5], q.m[6] }
      end
      np[i] = c
    end
    res[#res + 1] = np
  end
  return res
end

-- the dressed rock as a part (HmGround.dressParts: one "-- polish12" line); S = the rock picture (hm/HmDress.resolve)
function M.part(def, S, tint)
  local t0 = os.clock()
  local list = M.tris(def)
  if #list == 0 or not S then return nil end
  for _, e in ipairs(M.boulders(def)) do list[#list + 1] = e end
  local r = S.rect
  local tu = S.tile
  local tv = S.tile / max(0.05, S.aspect or 1)
  local base0 = tint or { 214, 206, 198 }
  local base = { base0[1] * M.BRIGHT, base0[2] * M.BRIGHT, base0[3] * M.BRIGHT } -- (polish14: the lit rims / tops need headroom over the tint)
  local C = M.coverOf(def)
  local v, n = {}, 0
  local St6, seed6 = nil, nil -- cpsalv6: the beds sliced into the tall faces
  if M.SLICE6 and not lowGfx6() then St6, seed6 = M.strataOf(def) end
  local sliced = 0 -- cpsalv6
  local function putQ(q) -- cpsalv6: one sliced corner
    local p, nn = q.p, q.n
    v[n + 1], v[n + 2], v[n + 3] = p[1], p[2], p[3]
    v[n + 4], v[n + 5] = r[1] + (r[2] - r[1]) * q.u, r[4] - (r[4] - r[3]) * q.v
    if q.mb then v[n + 6], v[n + 7], v[n + 8] = colourOf(q.mb, base, C, 1, M.COVER_IN_ROCK)
    else local k = q.k or 1; v[n + 6], v[n + 7], v[n + 8] = min(255, floor(base[1] * k)), min(255, floor(base[2] * k)), min(255, floor(base[3] * k)) end
    v[n + 9] = 255
    v[n + 10], v[n + 11], v[n + 12] = nn[1], nn[2], nn[3]
    n = n + 12
  end
  for _, e in ipairs(list) do
    local fu, fv = triUV(e, tu, tv)
    local pieces = St6 and M.sliceTri(e, fu, fv, St6, seed6) -- cpsalv6
    if pieces then -- cpsalv6: fan each slab (corner order kept: the triangle's winding)
      sliced = sliced + 1
      for _, pc in ipairs(pieces) do for k = 2, #pc - 1 do putQ(pc[1]); putQ(pc[k]); putQ(pc[k + 1]) end end
    else -- cpsalv6 (the unsliced triangle, as before)
    for q = 1, 3 do
      local p, nn, k = e[q], e[q + 3], e[q + 6]
      v[n + 1], v[n + 2], v[n + 3] = p[1], p[2], p[3]
      v[n + 4], v[n + 5] = r[1] + (r[2] - r[1]) * fu[q], r[4] - (r[4] - r[3]) * fv[q]
      local m = e.mul and e.mul[q]
      if m then v[n + 6], v[n + 7], v[n + 8] = colourOf(m, base, C, 1, M.COVER_IN_ROCK)
      else v[n + 6], v[n + 7], v[n + 8] = min(255, floor(base[1] * k)), min(255, floor(base[2] * k)), min(255, floor(base[3] * k)) end
      v[n + 9] = 255
      v[n + 10], v[n + 11], v[n + 12] = nn[1], nn[2], nn[3]
      n = n + 12
    end
    end -- cpsalv6
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = #list
  M.stats.sliced6, M.stats.verts6 = sliced, n / 12 -- cpsalv6
  M.stats.ms = (os.clock() - t0) * 1000
  return { verts = v, tex = S.tex, surface = "polish_sculpt" }, list
end

-- polish14: THE COVER as a translucent overlay in the GROUND's own picture (a dark rock picture times a snow colour
-- stays dark: the tops and ledges take the room's floor surface - grass, sand, snow-dusted turf, regolith), its alpha
-- the vertex's cover share; lifted 0.15 u along the normal. CS = the cover picture (HmDress.resolve of the floor).
M.COVER_IN_ROCK = 0.35
M.BRIGHT = 1.18 -- (the cover's share mixed into the rock's own colour under the overlay)
function M.coverVerts(def, CS, list)
  local C = M.coverOf(def)
  if not (C and CS) then return {} end
  local r = CS.rect
  local tu = CS.tile or 64
  local tv = tu / max(0.05, CS.aspect or 1)
  local v, n = {}, 0
  local amax = opt(def, "coverA", M.COVER15 and 0.8 or 0.92)
  local seed = opt(def, "seed", 3)
  for _, e in ipairs(list) do
    local m1, m2, m3 = e.mul and e.mul[1], e.mul and e.mul[2], e.mul and e.mul[3]
    if m1 and (m1[4] > 0.03 or m2[4] > 0.03 or m3[4] > 0.03) then
      local ua, va = {}, {}
      for q = 1, 3 do ua[q], va[q] = e[q][1], e[q][3] end
      local lo1, lo2 = min(ua[1], ua[2], ua[3]), min(va[1], va[2], va[3])
      local o1, o2 = floor(lo1 / tu) * tu, floor(lo2 / tv) * tv
      if max(ua[1], ua[2], ua[3]) - o1 > tu then o1 = max(ua[1], ua[2], ua[3]) - tu end
      if max(va[1], va[2], va[3]) - o2 > tv then o2 = max(va[1], va[2], va[3]) - tv end
      for q = 1, 3 do
        local p, nn, m = e[q], e[q + 3], e.mul[q]
        v[n + 1], v[n + 2], v[n + 3] = p[1] + nn[1] * 0.15, p[2] + nn[2] * 0.15, p[3] + nn[3] * 0.15
        v[n + 4] = r[1] + (r[2] - r[1]) * max(0, min(1, (ua[q] - o1) / tu))
        v[n + 5] = r[4] - (r[4] - r[3]) * max(0, min(1, (va[q] - o2) / tv))
        local kk = min(1.25, m[5] * 1.05)
        local cr, cg, cb = coverCol(C, m)
        v[n + 6], v[n + 7], v[n + 8] = min(255, floor(cr * kk)), min(255, floor(cg * kk)), min(255, floor(cb * kk))
        if M.COVER15 then -- polish15: a soft ramp in, frayed per vertex (no paint sheet with a hard border)
          local fray = 0.62 + 0.38 * (0.5 + 0.5 * vnoise(p[1] / 3.3, p[3] / 3.3, seed + 35))
          v[n + 9] = floor(255 * amax * smooth((m[4] - 0.06) / 0.55) * fray)
        else
          v[n + 9] = floor(255 * amax * smooth((m[4] - 0.1) / 0.42)) -- (firmer patches: a soft share read as a smear)
        end
        v[n + 10], v[n + 11], v[n + 12] = nn[1], nn[2], nn[3]
        n = n + 12
      end
    end
  end
  if M.COVER15 and opt(def, "tufts", true) ~= false then n = M.tuftVerts(def, C, CS, v, n) end
  M.stats.coverTris = n / 36
  return v
end

-- polish15: SPARSE TUFTS where the cover settled - small clumps standing on the tops and treads (grass blades, dry
-- stalks on sand, snow / frost mounds), drawn in the cover's picture: the cover reads as growth / drift, not paint.
-- Kept by a hash on the field's corners (density M.TUFT_K, capped at M.TUFT_MAX per room); -> appended to v.
M.TUFT_K, M.TUFT_MAX = 0.26, 520
M.TUFT_KIND = { grass = "blades", sand = "stalks", snow = "mound", frost = "mound", dust = false, regolith = false, ash = false }
function M.tuftVerts(def, C, CS, v, n)
  local F = M.field(def)
  if not (F and F.MUL and C and CS) then return n end
  local kindName
  for k, rec in pairs(M.COVERS) do if rec == C then kindName = k end end
  local kind = kindName and M.TUFT_KIND[kindName]
  if type(def.sculpt) == "table" and def.sculpt.tuftKind ~= nil then kind = def.sculpt.tuftKind end
  if not kind then return n end
  local seed = opt(def, "seed", 3)
  local r = CS.rect
  local u0, u1, v0, v1 = r[1] + (r[2] - r[1]) * 0.2, r[1] + (r[2] - r[1]) * 0.8, r[3] + (r[4] - r[3]) * 0.2, r[3] + (r[4] - r[3]) * 0.8
  local K, cnt = opt(def, "tuftK", M.TUFT_K), 0
  local P, MUL = F.P, F.MUL
  local function vert(x, y, z, u, vv, cr, cg, cb, a, nx, ny, nz)
    v[n + 1], v[n + 2], v[n + 3] = x, y, z
    v[n + 4], v[n + 5] = u, vv
    v[n + 6], v[n + 7], v[n + 8], v[n + 9] = min(255, max(0, floor(cr))), min(255, max(0, floor(cg))), min(255, max(0, floor(cb))), a
    v[n + 10], v[n + 11], v[n + 12] = nx, ny, nz
    n = n + 12
  end
  for j = 1, F.nj - 1 do
    for i = 1, F.ni - 1 do
      local m = MUL[j][i]
      if m and m[4] > 0.3 and (m[6] or 0) > 0.86 and hash2(i, j, seed + 61) < K then
        local p = P[j][i]
        local h1, h2 = hash2(i, j, seed + 62), hash2(j, i, seed + 63)
        local x, y, z = p[1] + (h1 - 0.5) * F.C * 0.8, p[2], p[3] + (h2 - 0.5) * F.C * 0.8
        local kk = min(1.2, m[5]) * (0.78 + 0.3 * h1)
        local cr, cg, cb = coverCol(C, m)
        if kind == "blades" then
          -- 4 blades round a clump, leaning out; darker at the root, lit at the tip
          local Ht = 2.2 + 2.4 * h2
          for q = 0, 3 do
            local a = (q / 4 + h1) * 6.283
            local ca, sa = math.cos(a), sin(a)
            local w = 0.9
            local tx, tz = x + ca * Ht * 0.45, z + sa * Ht * 0.45
            local bu = u0 + (u1 - u0) * ((q + h1) % 1)
            vert(x - sa * w, y - 0.2, z + ca * w, bu, v1, cr * kk * 0.7, cg * kk * 0.7, cb * kk * 0.7, 235, 0, 1, 0)
            vert(x + sa * w, y - 0.2, z - ca * w, bu, v1, cr * kk * 0.7, cg * kk * 0.7, cb * kk * 0.7, 235, 0, 1, 0)
            vert(tx, y + Ht, tz, bu, v0, cr * kk * 1.3, cg * kk * 1.3, cb * kk * 1.2, 235, 0, 1, 0)
          end
        elseif kind == "stalks" then
          -- dry stalks on sand: thinner, straw-pale, a sparse fan
          local Ht = 2.0 + 2.2 * h2
          for q = 0, 2 do
            local a = (q / 3 + h1) * 6.283
            local ca, sa = math.cos(a), sin(a)
            local tx, tz = x + ca * Ht * 0.55, z + sa * Ht * 0.55
            local bu = u0 + (u1 - u0) * ((q + h2) % 1)
            vert(x - sa * 0.6, y - 0.2, z + ca * 0.6, bu, v1, 150 * kk, 128 * kk, 86 * kk, 230, 0, 1, 0)
            vert(x + sa * 0.6, y - 0.2, z - ca * 0.6, bu, v1, 150 * kk, 128 * kk, 86 * kk, 230, 0, 1, 0)
            vert(tx, y + Ht, tz, bu, v0, 214 * kk, 190 * kk, 138 * kk, 230, 0, 1, 0)
          end
        else
          -- a snow / frost mound: a low 5-sided cap, the lit side brighter
          local R, Ht = 1.8 + 2.2 * h1, 0.7 + 1.0 * h2
          local top = { x, y + Ht, z }
          for q = 0, 4 do
            local a, b2 = (q / 5) * 6.283 + h2, ((q + 1) / 5) * 6.283 + h2
            local ax, az, bx, bz = x + math.cos(a) * R, z + sin(a) * R, x + math.cos(b2) * R, z + sin(b2) * R
            local lit = 0.86 + 0.18 * (0.5 - 0.5 * math.cos(a + b2 - 4.2))
            local uu = u0 + (u1 - u0) * (q / 5)
            vert(ax, y - 0.15, az, uu, v1, cr * kk * lit, cg * kk * lit, cb * kk * lit, 240, 0, 1, 0)
            vert(bx, y - 0.15, bz, uu + (u1 - u0) * 0.2, v1, cr * kk * lit, cg * kk * lit, cb * kk * lit, 240, 0, 1, 0)
            vert(top[1], top[2], top[3], uu + (u1 - u0) * 0.1, v0, cr * kk * 1.08, cg * kk * 1.08, cb * kk * 1.08, 240, 0, 1, 0)
          end
        end
        cnt = cnt + 1
        if cnt >= M.TUFT_MAX then M.stats.tufts = cnt; return n end
      end
    end
  end
  M.stats.tufts = cnt
  return n
end

-- the undressed rock (HmGround.buildBuffer's colour buffer): vertex colours from the room's look
function M.toBuffer(def, W, look)
  local list = M.tris(def)
  for _, e in ipairs(M.boulders(def)) do list[#list + 1] = e end
  local c0 = (look and look.wall) or { 92, 72, 60 }
  local C = M.coverOf(def)
  for _, e in ipairs(list) do
    local fu, fv = triUV(e, 96, 96)
    for q = 1, 3 do
      local p, nn, k = e[q], e[q + 3], e[q + 6]
      local vv, o = W.v, W.n
      vv[o + 1], vv[o + 2], vv[o + 3] = p[1], p[2], p[3]
      if W.uv then vv[o + 4], vv[o + 5] = W.uv(p, nn[1], nn[2], nn[3]) else vv[o + 4], vv[o + 5] = fu[q], fv[q] end
      local m = e.mul and e.mul[q]
      if m then vv[o + 6], vv[o + 7], vv[o + 8] = colourOf(m, c0, C, 0.45)
      else vv[o + 6], vv[o + 7], vv[o + 8] = min(255, c0[1] * k), min(255, c0[2] * k), min(255, c0[3] * k) end
      vv[o + 9] = 255
      vv[o + 10], vv[o + 11], vv[o + 12] = nn[1], nn[2], nn[3]
      W.n = o + 12
    end
  end
  return #list
end

-- HmGround.dressParts hook: the sculpted rock added to the dressed parts
function M.extend(f, def, parts)
  if type(parts) ~= "table" or not M.active(def) then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local P = type(def.polish) == "table" and def.polish or {}
  local S
  local cands = { P.rock, def.dress and def.dress.wall, def.dress and def.dress.trim, def.dress and def.dress.floor }
  for k = 1, 4 do -- (the boxes are not drawn: always find a picture; polish13: a numeric loop - ipairs stopped at a nil
    local rec = cands[k] -- polish.rock, so a room without one drew NO sculpted rock; LEGENDS r13's find)
    if rec then S = D.resolve(f, rec); if S then break end end
  end
  if not S then M.stats.missing = (M.stats.missing or 0) + 1; return parts end
  local tint = (type(P.faces) == "table" and P.faces.tint) or nil
  local part, list = M.part(def, S, tint)
  if part then parts[#parts + 1] = part end
  -- polish14: the cover overlay in the floor's picture (ground.sculpt.coverTex = another surface record)
  local cov = M.coverOf(def)
  local crec = opt(def, "coverTex", nil) or (cov and cov.tex and M.COVER_TEX[cov.tex]) or (def.dress and def.dress.floor)
  local CS = part and crec and D.resolve(f, crec)
  if CS then
    local okC, cv = pcall(M.coverVerts, def, CS, list)
    if okC and #cv > 0 then parts[#parts + 1] = { verts = cv, tex = CS.tex, surface = "polish_sculpt_cover", translucent = true } end
  end
  -- polish14: the foot shadow (translucent, after the opaque parts)
  if opt(def, "shadow", true) ~= false then
    local okS, sv = pcall(M.shadowVerts, def, S)
    if okS and #sv > 0 then parts[#parts + 1] = { verts = sv, tex = S.tex, surface = "polish_sculpt_shadow", translucent = true } end
  end
  return parts
end

return M
