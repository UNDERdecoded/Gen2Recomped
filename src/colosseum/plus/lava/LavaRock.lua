-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ GROUDON round 2: SCULPTED ROCK for the deep lava cavern (coordinator's critique of round 1: "the rock walls
-- read as STEPPED BLOCKS" - PolishShape / LavaShape emit greedy rectangles and every rectangle was drawn as a box).
-- The rock is drawn instead as ONE SMOOTH HEIGHTFIELD over the room's rock cells, rising from the walk's edge:
--   * a vector distance transform (8SSEDT) gives every rock cell its nearest walk / lava cell;
--   * the face profile: TALL rock (north / east / west of the walk: the cliff behind Wes) rises in a steep concave
--     curve to `tall`, with a STRATA SHELF part-way up (a lip with a dark band under it - the overhang read), bulges
--     (fbm) and a rugged crest; rock SOUTH of the walk (between the fixed north camera and Wes) stays a LOW lip of
--     rubble - never higher than 0.9 u per u of distance (the south-open rule, as LavaShape's own);
--   * rock against LAVA rises out of the lava (its foot at the lava's sunk level);
--   * vertex colours: the foot's crevice shadow, strata bands, darker crests, a cool cast (the lava light pass -
--     plus/lava/LavaGlow - adds the warm side);
--   * the picture: the room's own disc rock (hm/HmDress record, by reference), planar mapped.
-- The COLLISION stays boxes (the room's ground.blocks); the boxes are no longer drawn (LavaShape keeps them out of
-- ground.walls / ground.levels when the room's shape is sculpted). `M.heightAt` answers the camera clip
-- (plus/lava/LavaCam). Pure grid / profile code (the tests run it); `M.parts` builds the vertex list for the room's
-- dressed mesh (LegendLook.extend, wrapped once from LavaLook.install).
-- Original code, no disc data.

local M = {}
M.stats = { prepared = 0, cells = 0, rock = 0, verts = 0, ms = 0, built = 0 }
local sqrt, floor, min, max, abs, sin, cos = math.sqrt, math.floor, math.min, math.max, math.abs, math.sin, math.cos

local function hash(i, j, s) local n = sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end
local function smooth(t) t = max(0, min(1, t)); return t * t * (3 - 2 * t) end
local function vnoise(x, y, s)
  local i, j = floor(x), floor(y)
  local fx, fy = smooth(x - i), smooth(y - j)
  local a, b, c, d = hash(i, j, s), hash(i + 1, j, s), hash(i, j + 1, s), hash(i + 1, j + 1, s)
  return a + (b - a) * fx + (c - a) * fy + (a - b - c + d) * fx * fy
end
local function fbm(x, y, s) return vnoise(x, y, s) * 0.6 + vnoise(x * 2.1 + 5.3, y * 2.1 + 1.7, (s or 0) + 3) * 0.28 + vnoise(x * 4.2, y * 4.3 + 9.1, (s or 0) + 7) * 0.12 end
M.fbm, M.smooth = fbm, smooth
-- cpmap5: THE CAMERA'S SIDE. The rock south of a walk rose at 0.9 u per u: about the camera's own angle, so of its slope some
-- triangles looked at the camera and some away; polish/OneSide1 drops the second kind and black saw teeth and loose shards stood
-- along the edge (e4_flats, e13_flats). It rises at 0.5 now (every triangle is seen from above), and rock standing even a
-- little south of its walk counts as the camera's side (was from about 9 to 49 degrees on: half-high crests in the way)
M.CALM = true
M.LIP = { slope = 0.5, off = 2, w0 = 0.02, w1 = 0.32 } -- (before: 0.9, 4, 0.15, 0.6)
M.LIP0 = { slope = 0.9, off = 4, w0 = 0.15, w1 = 0.6 } -- shape.oldRim = true: the rock as it was (e4_flats: its thin crests by the lava turned into bright spikes)

-- ---- the floor height of the room's own levels / ramps (the rock's foot) ---------------------------------------------
local function rampH(r, x, z)
  local t
  if (r.axis or "z") == "x" then t = (x - r[1]) / max(1e-6, r[3] - r[1]) else t = (z - r[2]) / max(1e-6, r[4] - r[2]) end
  t = max(0, min(1, t))
  return (r[5] or 0) + ((r[6] or 30) - (r[5] or 0)) * t
end
function M.baseAt(g, x, z)
  local best = 0
  for _, l in ipairs(g.levels or {}) do
    if not l.lavaRock and x >= l[1] and x <= l[3] and z >= l[2] and z <= l[4] and (l[5] or 0) > best then best = l[5] or 0 end
  end
  for _, r in ipairs(g.ramps or {}) do
    if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then local h = rampH(r, x, z); if h > best then best = h end end
  end
  return best
end

-- ---- the grid ------------------------------------------------------------------------------------------------------
-- kinds: 0 = walk, 1 = lava, 2 = rock. classify(x, z) -> kind for a cell centre.
-- returns R = { x0, z0, C, ni, nj, kind[j][i], base[j][i], near[j][i] = { fi, fj } (nearest non-rock cell), H[j][i]
-- (corner heights, 0..nj x 0..ni), D[j][i] (corner distance to the walk / lava, u) }
function M.prepare(spec)
  local C = spec.cell or 8
  local x0, z0, x1, z1 = spec.x0, spec.z0, spec.x1, spec.z1
  local ni, nj = max(1, floor((x1 - x0) / C + 0.5)), max(1, floor((z1 - z0) / C + 0.5))
  local K, B = {}, {}
  local nRock = 0
  for j = 0, nj - 1 do
    K[j], B[j] = {}, {}
    for i = 0, ni - 1 do
      local x, z = x0 + (i + 0.5) * C, z0 + (j + 0.5) * C
      local k = spec.classify(x, z)
      K[j][i] = k
      B[j][i] = (k == 1) and (spec.lavaY or -9) or (spec.baseAt and spec.baseAt(x, z) or 0)
      if k == 2 then nRock = nRock + 1 end
    end
  end
  -- 8SSEDT: the nearest non-rock cell of every cell (two passes, vector propagation)
  local NX, NZ = {}, {}
  local BIG = 1e9
  for j = 0, nj - 1 do
    NX[j], NZ[j] = {}, {}
    for i = 0, ni - 1 do if K[j][i] ~= 2 then NX[j][i], NZ[j][i] = i, j else NX[j][i], NZ[j][i] = nil, nil end end
  end
  local function d2(i, j, fi, fj) if not fi then return BIG end; local a, b = i - fi, j - fj; return a * a + b * b end
  local function relax(i, j, ii, jj)
    if ii < 0 or jj < 0 or ii >= ni or jj >= nj then return end
    local fi, fj = NX[jj][ii], NZ[jj][ii]
    if fi and d2(i, j, fi, fj) < d2(i, j, NX[j][i], NZ[j][i]) then NX[j][i], NZ[j][i] = fi, fj end
  end
  for j = 0, nj - 1 do
    for i = 0, ni - 1 do relax(i, j, i - 1, j); relax(i, j, i, j - 1); relax(i, j, i - 1, j - 1); relax(i, j, i + 1, j - 1) end
    for i = ni - 1, 0, -1 do relax(i, j, i + 1, j) end
  end
  for j = nj - 1, 0, -1 do
    for i = ni - 1, 0, -1 do relax(i, j, i + 1, j); relax(i, j, i, j + 1); relax(i, j, i + 1, j + 1); relax(i, j, i - 1, j + 1) end
    for i = 0, ni - 1 do relax(i, j, i - 1, j) end
  end
  local R = { x0 = x0, z0 = z0, C = C, ni = ni, nj = nj, kind = K, base = B, nx = NX, nz = NZ, spec = spec }
  -- corner heights
  local tall, low = spec.tall or 64, spec.low or 14
  local seed = spec.seed or 11
  local H, D, W = {}, {}, {}
  for j = 0, nj do
    H[j], D[j], W[j] = {}, {}, {}
    for i = 0, ni do
      local x, z = x0 + i * C, z0 + j * C
      -- the corner's four cells: any walk / lava one = the corner sits on the rock's foot
      local foot, fb, allRock = nil, nil, true
      local bi, bj, bd = nil, nil, BIG
      for dj = -1, 0 do
        for di = -1, 0 do
          local ci, cj = i + di, j + dj
          if ci >= 0 and cj >= 0 and ci < ni and cj < nj then
            local k = K[cj][ci]
            if k ~= 2 then allRock = false; if fb == nil or B[cj][ci] > fb then fb = B[cj][ci]; foot = k end end
            local fi, fj = NX[cj][ci], NZ[cj][ci]
            if fi then
              local cx, cz = x0 + (fi + 0.5) * C, z0 + (fj + 0.5) * C
              local dd = (x - cx) ^ 2 + (z - cz) ^ 2
              if dd < bd then bd, bi, bj = dd, fi, fj end
            end
          end
        end
      end
      if not allRock then
        H[j][i], D[j][i], W[j][i] = fb - 0.6, 0, 0
      elseif not bi then
        H[j][i], D[j][i], W[j][i] = tall, 99, 0 -- (a room of solid rock: nothing to stand by)
      else
        local d = max(0, sqrt(bd) - C * 0.5)
        local cz = z0 + (bj + 0.5) * C
        local dirZ = (z - cz) / max(1e-6, sqrt(bd)) -- + = the rock lies SOUTH of the walk (toward the camera)
        local LIP = spec.oldRim and M.LIP0 or M.LIP
        local w = smooth((dirZ - LIP.w0) / LIP.w1)
        local base = B[bj][bi]
        local nz = fbm(x / 38, z / 38, seed)
        -- the TALL face: a steep concave rise, the strata shelf at ~55 %, bulges, a rugged crest
        local t = min(1, d / (spec.run or 30))
        local face = 1 - (1 - t) ^ 2.3
        local shelf = 0.07 * smooth((t - 0.45) / 0.1) - 0.07 * smooth((t - 0.62) / 0.2)
        local hT = tall * (face + shelf) * (0.82 + 0.36 * nz) + smooth((d - 40) / 60) * (fbm(x / 22, z / 22, seed + 5) - 0.5) * 26
        -- the LOW lip on the camera's side
        local hL = min((low + (nz - 0.5) * 8) * smooth(d / 14), max(2, LIP.slope * d - LIP.off))
        H[j][i] = base + hT * (1 - w) + hL * w
        D[j][i] = d
        W[j][i] = w
      end
    end
  end
  R.H, R.D, R.W = H, D, W
  if M.CALM and not spec.oldRim then -- cpmap5
    -- where tall rock (north / side) and the low rim (south) meet, neighbouring corners took turns: a row of spikes. A corner on or beside
    -- the rim stands at most 4 u over the mean of its four neighbours
    for _ = 1, 3 do
      for j = 1, nj - 1 do
        for i = 1, ni - 1 do
          if D[j][i] > 0 and (W[j][i] > 0 or W[j - 1][i] > 0 or W[j + 1][i] > 0 or W[j][i - 1] > 0 or W[j][i + 1] > 0) then
            local m = (H[j - 1][i] + H[j + 1][i] + H[j][i - 1] + H[j][i + 1]) / 4 + 4
            if H[j][i] > m then H[j][i] = m end
          end
        end
      end
    end
    -- the grid's south end was cut open: from the camera one looked in under the rock's skin. It comes down to the ground there
    for i = 0, ni do if D[nj][i] > 0 then H[nj][i] = min(H[nj][i], -1) end end
  end
  M.stats.prepared = M.stats.prepared + 1
  M.stats.cells = ni * nj
  M.stats.rock = nRock
  return R
end

-- the rock's height at (x, z) (bilinear over the corners); nil outside the grid. Walk / lava cells answer their foot.
function M.heightAt(R, x, z)
  if not R then return nil end
  local fi, fj = (x - R.x0) / R.C, (z - R.z0) / R.C
  if fi < 0 or fj < 0 or fi > R.ni or fj > R.nj then return nil end
  local i, j = min(R.ni - 1, floor(fi)), min(R.nj - 1, floor(fj))
  local u, v = fi - i, fj - j
  local H = R.H
  local a, b, c, d = H[j][i], H[j][i + 1], H[j + 1][i], H[j + 1][i + 1]
  return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v
end
-- is (x, z) a rock cell?
function M.isRock(R, x, z)
  if not R then return false end
  local i, j = floor((x - R.x0) / R.C), floor((z - R.z0) / R.C)
  if i < 0 or j < 0 or i >= R.ni or j >= R.nj then return false end
  return R.kind[j][i] == 2
end

-- the horizontal jitter of a corner (breaks the grid; 0 on the foot so the face meets the collision line)
local function jitter(R, i, j)
  local d = R.D[j][i] or 0
  if d <= 0 then return 0, 0 end
  local k = smooth(d / 10) * R.C * 0.42
  local s = R.spec.seed or 11
  return (hash(i, j, s + 1) - 0.5) * 2 * k, (hash(i, j, s + 2) - 0.5) * 2 * k
end

-- cpmap5: the foot of the rock ran along the grid's cells: a stair of 6 - 8 u teeth round every walk. Its corners slide along the line
-- they make until it runs round (at most half a cell: the collision's boxes stay what they were). Only where rock meets a WALK: a lava
-- shore keeps its cells (the lava's own sheets are cut to them). P = the corner positions, changed in place; pure
M.ROUND = true
function M.roundFoot(R, P)
  local K, ni, nj, C = R.kind, R.ni, R.nj, R.C
  local function kind(i, j) if i < 0 or j < 0 or i >= ni or j >= nj then return nil end; return K[j][i] end
  local function edge(a, b) return (a == 2 and b == 0) or (a == 0 and b == 2) end -- rock on one side, walk on the other
  local list = {}
  for j = 1, nj - 1 do
    for i = 1, ni - 1 do
      local nw, ne, sw, se = kind(i - 1, j - 1), kind(i, j - 1), kind(i - 1, j), kind(i, j)
      if nw ~= 1 and ne ~= 1 and sw ~= 1 and se ~= 1 then
        local n = {}
        if edge(nw, ne) then n[#n + 1] = { i, j - 1 } end
        if edge(sw, se) then n[#n + 1] = { i, j + 1 } end
        if edge(nw, sw) then n[#n + 1] = { i - 1, j } end
        if edge(ne, se) then n[#n + 1] = { i + 1, j } end
        if #n == 2 then list[#list + 1] = { P[j][i], P[n[1][2]][n[1][1]], P[n[2][2]][n[2][1]], P[j][i][1], P[j][i][3] } end
      end
    end
  end
  local lim = C * 0.5
  for _ = 1, 3 do
    for _, e in ipairs(list) do local a, b, c = e[1], e[2], e[3]; e[6], e[7] = a[1] * 0.4 + (b[1] + c[1]) * 0.3, a[3] * 0.4 + (b[3] + c[3]) * 0.3 end
    for _, e in ipairs(list) do
      local a = e[1]
      a[1], a[3] = max(e[4] - lim, min(e[4] + lim, e[6])), max(e[5] - lim, min(e[5] + lim, e[7]))
    end
  end
  return #list
end

-- ---- the vertex list (12 numbers per vertex: x y z u v r g b a nx ny nz, colours 0..255) ------------------------------
function M.verts(R, rect, tile, tint)
  local v = {}
  if not R then return v end
  tint = tint or { 196, 152, 136 }
  tile = tile or 56
  local C, H = R.C, R.H
  local seed = R.spec.seed or 11
  -- corner positions + normals
  local P, N, Col = {}, {}, {}
  for j = 0, R.nj do
    P[j], N[j], Col[j] = {}, {}, {}
    for i = 0, R.ni do
      local jx, jz = jitter(R, i, j)
      P[j][i] = { R.x0 + i * C + jx, H[j][i], R.z0 + j * C + jz }
    end
  end
  if M.ROUND and not R.spec.oldRim then M.roundFoot(R, P) end -- cpmap5
  for j = 0, R.nj do
    for i = 0, R.ni do
      local hl, hr = H[j][max(0, i - 1)], H[j][min(R.ni, i + 1)]
      local hu, hd = H[max(0, j - 1)][i], H[min(R.nj, j + 1)][i]
      local nx, ny, nz = (hl - hr) / (2 * C), 1, (hu - hd) / (2 * C)
      local l = sqrt(nx * nx + ny * ny + nz * nz)
      N[j][i] = { nx / l, ny / l, nz / l }
      -- colour: the foot's crevice, strata bands, darker crests, a cool cast away from the light
      local y = H[j][i]
      local d = R.D[j][i] or 0
      local rel = y - (y - (d > 0 and 0 or 0))
      local ao = 0.5 + 0.5 * smooth(d / 16)
      local band = 0.84 + 0.16 * sin(y * 0.42 + fbm(i * 0.2, j * 0.2, seed + 9) * 4)
      local shelfDark = (d > 0) and (1 - 0.22 * smooth(1 - abs((d / (R.spec.run or 30)) - 0.43) / 0.06)) or 1
      local crest = 1 - 0.22 * smooth((d - 36) / 50)
      local m = ao * band * shelfDark * crest
      Col[j][i] = { min(255, floor(tint[1] * m * 0.92)), min(255, floor(tint[2] * m * 0.94)), min(255, floor(tint[3] * m * 1.0)), 255 }
      local _ = rel
    end
  end
  local function uv(p) -- planar: runs with x and up the face (the faces mostly look south / east / west)
    local U = (p[1] + p[3] * 0.55) / tile
    local V = (p[2] * 1.15 - p[3] * 0.35) / tile
    local f1, f2 = U % 2, V % 2
    if f1 > 1 then f1 = 2 - f1 end
    if f2 > 1 then f2 = 2 - f2 end
    return rect[1] + (rect[2] - rect[1]) * f1, rect[4] - (rect[4] - rect[3]) * f2
  end
  local function put(i, j)
    local p, n, c = P[j][i], N[j][i], Col[j][i]
    local u, vv = uv(p)
    v[#v + 1] = p[1]; v[#v + 1] = p[2]; v[#v + 1] = p[3]; v[#v + 1] = u; v[#v + 1] = vv
    v[#v + 1] = c[1]; v[#v + 1] = c[2]; v[#v + 1] = c[3]; v[#v + 1] = c[4]
    v[#v + 1] = n[1]; v[#v + 1] = n[2]; v[#v + 1] = n[3]
  end
  local K = R.kind
  for j = 0, R.nj - 1 do
    for i = 0, R.ni - 1 do
      if K[j][i] == 2 then
        -- split along the shorter diagonal (smoother ridges)
        if abs(H[j][i] - H[j + 1][i + 1]) <= abs(H[j][i + 1] - H[j + 1][i]) then
          put(i, j); put(i + 1, j); put(i + 1, j + 1); put(i, j); put(i + 1, j + 1); put(i, j + 1)
        else
          put(i, j); put(i + 1, j); put(i, j + 1); put(i + 1, j); put(i + 1, j + 1); put(i, j + 1)
        end
      end
    end
  end
  M.stats.verts = #v / 12
  return v
end

-- ---- the room's spec ------------------------------------------------------------------------------------------------
-- room.shape (LavaShape) after LavaShape.apply: lava rooms classify from its grid; rock rooms from PolishShape.inside
function M.specOf(room)
  local sh, g = room and room.shape, room and room.ground
  if type(sh) ~= "table" or type(g) ~= "table" or sh.sculpt == false then return nil end
  local spec = { x0 = g.x0, z0 = g.z0, x1 = g.x1, z1 = g.z1, cell = sh.cell or 8, tall = sh.tall or 64, low = sh.low or 14, oldRim = sh.oldRim,
    seed = (sh.seed or 5) + 17, run = sh.run or 30, lavaY = -(g.terrain and g.terrain.sink or 9) }
  local lavaRects = {}
  for _, r in ipairs(room.fx and room.fx.lava or {}) do lavaRects[#lavaRects + 1] = r end
  local function inLava(x, z)
    for _, r in ipairs(lavaRects) do if x >= r[1] and x <= r[3] and z >= r[2] and z <= r[4] then return true end end
    return false
  end
  if room._lavaShapeSpec then
    local PS = require("src.colosseum.plus.polish.PolishShape")
    local ps = room._lavaShapeSpec
    spec.classify = function(x, z)
      if PS.inside(ps, x, z) then return inLava(x, z) and 1 or 0 end
      return inLava(x, z) and 1 or 2
    end
  elseif room._lavaGrid then
    local G = room._lavaGrid
    spec.classify = function(x, z)
      local i, j = floor((x - G.x0) / G.C), floor((z - G.z0) / G.C)
      local row = G.cells[j]
      local c = row and row[i]
      if i < 0 or j < 0 or i >= G.nx or j >= G.nz then return inLava(x, z) and 1 or 0 end -- (outside the shape's region: no rock drawn where nothing blocks)
      if c == "rockT" or c == "rockL" then return 2 end
      if c == "lava" or inLava(x, z) then return 1 end
      return 0
    end
  else
    return nil
  end
  spec.baseAt = function(x, z) return M.baseAt(g, x, z) end
  return spec
end

function M.attach(room)
  local spec = M.specOf(room)
  if not spec then return nil end
  local t0 = os.clock()
  local R = M.prepare(spec)
  room._lavaRock = R
  M.stats.ms = (os.clock() - t0) * 1000
  return R
end

-- LegendLook.extend's wrapper: the sculpted rock as a dressed part (the room's light set lights it)
function M.parts(f, def, parts)
  local pr = f and f.rec and f.rec.plusRoom
  local R = pr and pr._lavaRock
  if not (R and type(parts) == "table") then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local sh = pr.shape or {}
  local rec = sh.rockTex or (pr.look and pr.look.cave and pr.look.cave.tex) or (def.dress and def.dress.wall)
  local S = rec and D.resolve(f, rec)
  if not S then return parts end
  local tint = sh.rockTint or (pr.look and pr.look.cave and pr.look.cave.tint) or { 196, 152, 136 }
  local v = M.verts(R, S.rect, sh.rockTile or 64, tint)
  if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = "lava_rock" } end
  M.stats.built = M.stats.built + 1
  return parts
end

return M
