-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ KYOGRE round 1: ORGANIC ROOM SHAPES (user request 2026-12-18: "we need more rooms like the pyrite caves a lot
-- of the new rooms are just square boxes"; COLOSSEUM_PLUS.md, LQ05 as built). Pure on the room tables.
--
-- A + room (hm/HmGround) may carry
--   ocean.shape = {
--     cell = u?,                                  -- the raster (default 8 u)
--     areas = {                                   -- painted in order; later ones win (h = the floor tier, nil = rock)
--       { "poly", pts = { { x, z }, ... }, h = u },
--       { "path", pts = { { x, z }, ... }, w = u, h = u },       -- a winding passage (capsules along a polyline)
--       { "disc", x, z, r, h = u },                              -- a chamber / alcove / nook
--       { "cut", pts | x, z, r }                                 -- back to rock (pillars, teeth, narrows)
--     },
--     ramps = { { x0, z0, x1, z1, h0, h1, axis? } },             -- slopes / steps between tiers (walkable)
--     face = { h, over, amp, scale, low, tile, tex, crownTex, tint, drips, seed },   -- the sculpted rock (OceanRock)
--     ledge = { amp, tex, tint }?,                                -- the faces between tiers
--   }
-- build() turns it into what HmGround already understands - collision `ground.blocks` (the rock, merged rectangles),
-- `ground.levels` (each tier above 0, merged rectangles: a wall to anyone below, a drop nobody walks off) and
-- `ground.ramps` - plus the FACE RUNS the sculpted rock is drawn along (`ocean._faces`): the walk / rock boundary traced
-- on the raster, smoothed (Chaikin) into curves, split into runs by the side the camera sees: rock on the SOUTH of the
-- walk (between the fixed north camera and Wes) becomes a LOW lip (`face.low`), every other side a tall face with an
-- overhang; and the ledges between tiers. Everything is arithmetic on the data; the pictures are disc atlas rectangles
-- by reference (OceanRock / plus/light/LightCave's shell).

local M = {}
M.stats = { builds = 0, cells = 0, blocks = 0, levels = 0, faces = 0, ms = 0 }
local floor, ceil, min, max, abs, sqrt = math.floor, math.ceil, math.min, math.max, math.abs, math.sqrt

-- ---- geometry (pure) -------------------------------------------------------------------------------------------
function M.inPoly(pts, x, z)
  local inside = false
  local n = #pts
  local j = n
  for i = 1, n do
    local xi, zi, xj, zj = pts[i][1], pts[i][2], pts[j][1], pts[j][2]
    if ((zi > z) ~= (zj > z)) and (x < (xj - xi) * (z - zi) / ((zj - zi) ~= 0 and (zj - zi) or 1e-9) + xi) then inside = not inside end
    j = i
  end
  return inside
end
local function segDist(px, pz, ax, az, bx, bz)
  local dx, dz = bx - ax, bz - az
  local L2 = dx * dx + dz * dz
  local t = L2 > 0 and max(0, min(1, ((px - ax) * dx + (pz - az) * dz) / L2)) or 0
  local qx, qz = ax + dx * t - px, az + dz * t - pz
  return sqrt(qx * qx + qz * qz)
end
M.segDist = segDist
function M.inPath(pts, w, x, z)
  local r = (w or 40) / 2
  if #pts == 1 then return (x - pts[1][1]) ^ 2 + (z - pts[1][2]) ^ 2 <= r * r end
  for i = 1, #pts - 1 do
    if segDist(x, z, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]) <= r then return true end
  end
  return false
end
function M.inArea(a, x, z)
  local k = a[1] or a.kind
  if k == "poly" then return M.inPoly(a.pts, x, z) end
  if k == "path" then return M.inPath(a.pts, a.w, x, z) end
  if k == "disc" then local ax, az, r = a[2] or a.x, a[3] or a.z, a[4] or a.r; return (x - ax) ^ 2 + (z - az) ^ 2 <= r * r end
  if k == "cut" then
    if a.pts then return (a.w and M.inPath(a.pts, a.w, x, z)) or (not a.w and M.inPoly(a.pts, x, z)) end
    local ax, az, r = a[2] or a.x, a[3] or a.z, a[4] or a.r
    return (x - ax) ^ 2 + (z - az) ^ 2 <= r * r
  end
  return false
end

-- ---- the raster ----------------------------------------------------------------------------------------------------
-- grid.H[i][j]: nil = rock, number = the floor tier; grid.R[i][j] = true on a ramp. i = 1..nx along x, j = 1..nz along z;
-- cell (i, j) spans x0 + (i-1) c .. x0 + i c. Indices 0 and n+1 are rock (the border).
-- a ramp snapped INWARD to the raster's cell lines (KYOGRE r1, the user's "stuck on the underwater stairs"): its ends then
-- meet the tiers' cells exactly - no sliver of lower floor between a tier's edge and the ramp, and no tier cell overlapping
-- the ramp's high end (a 3 u wall a walker meets before the top). Its heights stay h0 / h1 at the snapped ends.
function M.snapRamp(r, c, x0, z0)
  local function up(v, o) return o + math.ceil((v - o) / c - 1e-9) * c end
  local function dn(v, o) return o + math.floor((v - o) / c + 1e-9) * c end
  local ax0, ax1 = min(r[1], r[3]), max(r[1], r[3])
  local az0, az1 = min(r[2], r[4]), max(r[2], r[4])
  return { up(ax0, x0), up(az0, z0), dn(ax1, x0), dn(az1, z0), r[5] or 0, r[6] or 30, axis = r.axis or "z", draw = r.draw } -- cpol4: draw = false (a stair model stands on the ramp: HmDress / HmGround leave its box steps out)
end
function M.raster(sh, x0, z0, x1, z1)
  local c = sh.cell or 8
  local nx, nz = ceil((x1 - x0) / c), ceil((z1 - z0) / c)
  local H, R = {}, {}
  for i = 0, nx + 1 do H[i] = {}; R[i] = {} end
  for i = 1, nx do
    local x = x0 + (i - 0.5) * c
    for j = 1, nz do
      local z = z0 + (j - 0.5) * c
      local h
      for _, a in ipairs(sh.areas or {}) do
        if M.inArea(a, x, z) then
          if (a[1] or a.kind) == "cut" then h = nil else h = a.h or 0 end
        end
      end
      -- a ramp cell = a cell WHOLLY inside the ramp: a cell it only partly covers keeps its tier (a level overlapping the
      -- ramp's end), so the walk is continuous - no sliver between the tier's edge and the ramp's (it held Wes at the
      -- slope's top: KYOGRE r1's play)
      for _, r0 in ipairs(sh.ramps or {}) do
        local r = M.snapRamp(r0, c, x0, z0)
        if x > r[1] and x < r[3] and z > r[2] and z < r[4] then R[i][j] = true; h = h or 0 end
      end
      H[i][j] = h
    end
  end
  -- kyogre2 (`fill = n`): close rock SLIVERS up to n cells wide between two walk tiers (areas that only touch along an edge
  -- leave a line of cells in neither: it drew as a long slab of rock cap across the floor) - filled with the higher tier
  if sh.fill and sh.fill > 0 then
    local n = sh.fill
    for _ = 1, 2 do
      local add = {}
      for i = 1, nx do
        for j = 1, nz do
          if H[i][j] == nil then
            local best
            for _, d in ipairs({ { 1, 0 }, { 0, 1 } }) do
              local a, b
              for k = 1, n + 1 do local h = H[i - d[1] * k] and H[i - d[1] * k][j - d[2] * k]; if h ~= nil then a = { h, k }; break end end
              for k = 1, n + 1 do local h = H[i + d[1] * k] and H[i + d[1] * k][j + d[2] * k]; if h ~= nil then b = { h, k }; break end end
              if a and b and a[2] + b[2] - 1 <= n then local h = math.max(a[1], b[1]); if best == nil or h > best then best = h end end
            end
            if best ~= nil then add[#add + 1] = { i, j, best } end
          end
        end
      end
      for _, q in ipairs(add) do H[q[1]][q[2]] = q[3] end
    end
  end
  return { H = H, R = R, nx = nx, nz = nz, c = c, x0 = x0, z0 = z0 }
end
function M.cellOf(grid, x, z)
  return floor((x - grid.x0) / grid.c) + 1, floor((z - grid.z0) / grid.c) + 1
end
-- the tier under (x, z) (nil = rock)
function M.tierAt(grid, x, z)
  local i, j = M.cellOf(grid, x, z)
  if i < 1 or j < 1 or i > grid.nx or j > grid.nz then return nil end
  return grid.H[i][j]
end
function M.walkable(grid, x, z) return M.tierAt(grid, x, z) ~= nil end

-- merge the cells where pred(i, j) holds into rectangles (greedy: row runs, then grown down while the run repeats)
function M.merge(grid, pred)
  local used = {}
  for i = 0, grid.nx + 1 do used[i] = {} end
  local out = {}
  local c, x0, z0 = grid.c, grid.x0, grid.z0
  for j = 1, grid.nz do
    local i = 1
    while i <= grid.nx do
      if pred(i, j) and not used[i][j] then
        local i1 = i
        while i1 + 1 <= grid.nx and pred(i1 + 1, j) and not used[i1 + 1][j] do i1 = i1 + 1 end
        local j1 = j
        while j1 + 1 <= grid.nz do
          local ok = true
          for k = i, i1 do if not pred(k, j1 + 1) or used[k][j1 + 1] then ok = false; break end end
          if not ok then break end
          j1 = j1 + 1
        end
        for k = i, i1 do for l = j, j1 do used[k][l] = true end end
        out[#out + 1] = { x0 + (i - 1) * c, z0 + (j - 1) * c, x0 + i1 * c, z0 + j1 * c }
        i = i1 + 1
      else
        i = i + 1
      end
    end
  end
  return out
end

-- ---- contours ------------------------------------------------------------------------------------------------------
-- boundary edges between cells where inside(i, j) and not inside(neighbour), oriented so that the LEFT normal
-- (dz, -dx) of travel points OUT of the inside set (LightCave's convention: the rock stands on the normal's side);
-- chained into loops of corner points { x, z }.
function M.loops(grid, inside)
  local c, x0, z0 = grid.c, grid.x0, grid.z0
  local function X(i) return x0 + i * c end
  local function Z(j) return z0 + j * c end
  local edges = {}   -- key "x,z" of the start corner -> list of { ex, ez (end corner indices) }
  local function key(a, b) return a .. "," .. b end
  -- cpsalv5: loops start in scan order (was the first non-empty key of pairs(edges): LuaJIT seeds its string hash per
  -- process, so the start corner - and with `simplify` the smoothed outline - changed run to run; colosseum_cpol2's
  -- "cove cliff's sea foot" check failed about 1 run in 40)
  local korder = {} -- cpsalv5
  local function add(ai, aj, bi, bj)
    local k = key(ai, aj)
    if not edges[k] then korder[#korder + 1] = k end -- cpsalv5
    edges[k] = edges[k] or {}
    edges[k][#edges[k] + 1] = { ai, aj, bi, bj }
  end
  for i = 1, grid.nx do
    for j = 1, grid.nz do
      if inside(i, j) then
        -- corners: (i-1, j-1) .. (i, j) in corner index space; n = toward the outside neighbour, d = (-nz, nx)
        if not inside(i + 1, j) then add(i, j - 1, i, j) end           -- n = +x -> d = +z
        if not inside(i - 1, j) then add(i - 1, j, i - 1, j - 1) end   -- n = -x -> d = -z
        if not inside(i, j + 1) then add(i, j, i - 1, j) end           -- n = +z -> d = -x
        if not inside(i, j - 1) then add(i - 1, j - 1, i, j - 1) end   -- n = -z -> d = +x
      end
    end
  end
  local loops = {}
  local kc = 1 -- cpsalv5: the scan-order cursor (lists only ever shrink: an emptied key never fills again)
  while true do
    local sk, list
    while kc <= #korder and #edges[korder[kc]] == 0 do kc = kc + 1 end -- cpsalv5 (was pairs(edges))
    if kc <= #korder then sk = korder[kc]; list = edges[sk] end -- cpsalv5
    if not sk then break end
    local e = table.remove(list, 1)
    local pts = { { X(e[1]), Z(e[2]) } }
    local si, sj = e[1], e[2]
    local guard = 0
    while guard < 100000 do
      guard = guard + 1
      pts[#pts + 1] = { X(e[3]), Z(e[4]) }
      if e[3] == si and e[4] == sj then break end
      local nl = edges[key(e[3], e[4])]
      if not nl or #nl == 0 then break end
      -- at a saddle prefer the right turn (keeps the inside set's diagonal cells apart)
      local pick = 1
      if #nl > 1 then
        local dx, dz = e[3] - e[1], e[4] - e[2]
        for q, cand in ipairs(nl) do
          local ex, ez = cand[3] - cand[1], cand[4] - cand[2]
          if dx * ez - dz * ex < 0 then pick = q end
        end
      end
      e = table.remove(nl, pick)
    end
    if #pts >= 4 then loops[#loops + 1] = pts end
  end
  return loops
end

-- collinear points dropped, then Chaikin corner cutting `n` times (closed loop: first == last)
function M.smooth(pts, n)
  local p = {}
  for i = 1, #pts - 1 do
    local a, b, cc = pts[i == 1 and #pts - 1 or i - 1], pts[i], pts[i + 1]
    local cr = (b[1] - a[1]) * (cc[2] - b[2]) - (b[2] - a[2]) * (cc[1] - b[1])
    if abs(cr) > 1e-6 then p[#p + 1] = { b[1], b[2] } end
  end
  if #p < 3 then return pts end
  for _ = 1, n or 3 do
    local q = {}
    for i = 1, #p do
      local a, b = p[i], p[i % #p + 1]
      q[#q + 1] = { a[1] * 0.75 + b[1] * 0.25, a[2] * 0.75 + b[2] * 0.25 }
      q[#q + 1] = { a[1] * 0.25 + b[1] * 0.75, a[2] * 0.25 + b[2] * 0.75 }
    end
    p = q
  end
  p[#p + 1] = { p[1][1], p[1][2] }
  return p
end

-- kyogre9 (coordinator: "the islet's edge is a stair-stepped square outline"): `simplify = u` - the raster's stair loop
-- straightened first (Douglas-Peucker, tolerance u: a diagonal shore is a line, not a staircase), then smoothed
local function dp(P, i0, i1, tol, keep)
  local a, b = P[i0], P[i1]
  local dx, dz = b[1] - a[1], b[2] - a[2]
  local L = sqrt(dx * dx + dz * dz)
  local best, bi = -1, nil
  for i = i0 + 1, i1 - 1 do
    local q = P[i]
    local d = L > 1e-9 and abs((q[1] - a[1]) * dz - (q[2] - a[2]) * dx) / L or sqrt((q[1] - a[1]) ^ 2 + (q[2] - a[2]) ^ 2)
    if d > best then best, bi = d, i end
  end
  if bi and best > tol then keep[bi] = true; dp(P, i0, bi, tol, keep); dp(P, bi, i1, tol, keep) end
end
function M.simplify(pts, tol)
  local n = #pts
  if n < 5 then return pts end
  -- split the closed loop at its farthest point from the first
  local far, fi = -1, 2
  for i = 2, n - 1 do local d = (pts[i][1] - pts[1][1]) ^ 2 + (pts[i][2] - pts[1][2]) ^ 2; if d > far then far, fi = d, i end end
  local keep = { [1] = true, [fi] = true, [n] = true }
  dp(pts, 1, fi, tol, keep); dp(pts, fi, n, tol, keep)
  local out = {}
  for i = 1, n do if keep[i] then out[#out + 1] = pts[i] end end
  if #out < 4 then return pts end
  return out
end
-- grasslip1 (user: "one of the stairs at the grass island now don't meet up to the top of the hill"): the smoothing cut the raster's
-- corners at a stair's head, by up to 15 u on one side. `pins` = corner points that stay where they are ("x,z" -> true): the outline
-- runs straight from pin to pin along the stair's head and is smoothed only between them
function M.pinsOf(ramps, h)
  local pins, heads = {}, {}
  local function pin(x, z) pins[("%.2f,%.2f"):format(x, z)] = true end
  for _, r in ipairs(ramps or {}) do
    local x0, z0, x1, z1 = min(r[1], r[3]), min(r[2], r[4]), max(r[1], r[3]), max(r[2], r[4])
    for e = 0, 1 do -- (e = 0: the low x / z end)
      local y = e == 0 and r[5] or r[6]
      if y and abs(y - h) < 1 then
        local A = r.axis == "x" and { e == 0 and x0 or x1, z0, 0, 1 } or { x0, e == 0 and z0 or z1, 1, 0 }
        local w = r.axis == "x" and z1 - z0 or x1 - x0
        for _, d in ipairs({ 0, w }) do pin(A[1] + A[3] * d, A[2] + A[4] * d) end
        if y >= max(r[5], r[6]) then heads[#heads + 1] = { A[1], A[2], A[1] + A[3] * w, A[2] + A[4] * w } end
      end
    end
  end
  return pins, heads
end
-- where a round hill does not reach the whole width of its stair, the DRAWN top is filled out to the stair's head (the cells between
-- the head and the hill, and one more on either side; the walk's own cells stay as they are): -> { [i * 100000 + j] = true }
function M.landing(grid, ramps, h)
  local out, H, R, c = {}, grid.H, grid.R, grid.c
  for _, r in ipairs(ramps or {}) do
    local hi = max(r[5] or 0, r[6] or 0)
    if abs(hi - h) < 1 and (r[5] or 0) ~= (r[6] or 0) then
      local low = (r[5] or 0) >= (r[6] or 0) -- (the head lies at the low x / z end)
      local i0, j0 = floor((min(r[1], r[3]) - grid.x0) / c + 0.5) + 1, floor((min(r[2], r[4]) - grid.z0) / c + 0.5) + 1
      local i1, j1 = floor((max(r[1], r[3]) - grid.x0) / c + 0.5), floor((max(r[2], r[4]) - grid.z0) / c + 0.5)
      local ax = r.axis == "x"
      for k = (ax and j0 or i0) - 1, (ax and j1 or i1) + 1 do
        local cells = {}
        for d = 1, 4 do
          local i, j = k, low and j0 - d or j1 + d
          if ax then i, j = low and i0 - d or i1 + d, k end
          local v = H[i] and H[i][j]
          if v == nil or R[i][j] then break end
          if v >= h then for _, q in ipairs(cells) do out[q] = true end; break end
          cells[#cells + 1] = i * 100000 + j
        end
      end
    end
  end
  return out
end
function M.smoothPinned(lp, sh, at)
  local out, n = {}, #lp - 1
  for k = 1, #at do
    local i0, i1 = at[k], at[k % #at + 1]
    local S = {}
    local i = i0
    repeat S[#S + 1] = lp[i]; i = i % n + 1 until i == i1
    S[#S + 1] = lp[i1]
    local keep, p = { [1] = true, [#S] = true }, {}
    if #S > 2 then -- (one section may be the whole loop: split at its farthest point)
      local far, fi = -1, 2
      for q = 2, #S - 1 do local d = (S[q][1] - S[1][1]) ^ 2 + (S[q][2] - S[1][2]) ^ 2; if d > far then far, fi = d, q end end
      if #at == 1 then keep[fi] = true; dp(S, 1, fi, sh.simplify or 0.01, keep); dp(S, fi, #S, sh.simplify or 0.01, keep) else dp(S, 1, #S, sh.simplify or 0.01, keep) end
    end
    for q = 1, #S do if keep[q] then p[#p + 1] = { S[q][1], S[q][2] } end end
    for _ = 1, sh.smooth or 3 do
      if #p < 3 then break end
      local q = { p[1] }
      for m = 1, #p - 1 do
        local a, b = p[m], p[m + 1]
        if m > 1 then q[#q + 1] = { a[1] * 0.75 + b[1] * 0.25, a[2] * 0.75 + b[2] * 0.25 } end
        if m < #p - 1 then q[#q + 1] = { a[1] * 0.25 + b[1] * 0.75, a[2] * 0.25 + b[2] * 0.75 } end
      end
      q[#q + 1] = p[#p]
      p = q
    end
    for q = 1, #p - 1 do out[#out + 1] = p[q] end
  end
  out[#out + 1] = { out[1][1], out[1][2] }
  return out
end
function M.smoothLoop(lp, sh, pins)
  if pins and next(pins) then
    local at = {}
    for i = 1, #lp - 1 do if pins[("%.2f,%.2f"):format(lp[i][1], lp[i][2])] then at[#at + 1] = i end end
    if #at > 0 then return M.smoothPinned(lp, sh, at) end
  end
  if sh.simplify and sh.simplify > 0 then lp = M.simplify(lp, sh.simplify) end
  return M.smooth(lp, sh.smooth or 3)
end
function M.loopArea(P)
  local a = 0
  for i = 1, #P - 1 do a = a + P[i][1] * P[i + 1][2] - P[i + 1][1] * P[i][2] end
  return a / 2
end
-- ear clipping (a simple polygon, either winding) -> triangles as index triples
function M.triangulate(P)
  local n = #P
  if n >= 2 and P[1][1] == P[n][1] and P[1][2] == P[n][2] then n = n - 1 end
  local idx = {}
  for i = 1, n do idx[i] = i end
  local sgn = 0
  for i = 1, n do local a, b = P[i], P[i % n + 1]; sgn = sgn + a[1] * b[2] - b[1] * a[2] end
  sgn = sgn >= 0 and 1 or -1
  local tris = {}
  local function cross(a, b, c) return ((b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])) * sgn end
  local function inside(p, a, b, c) return cross(a, b, p) > 0 and cross(b, c, p) > 0 and cross(c, a, p) > 0 end
  local guard = 0
  while #idx > 3 and guard < 200000 do
    guard = guard + 1
    local m = #idx
    local found = false
    for k = 1, m do
      local ia, ib, ic = idx[(k - 2) % m + 1], idx[k], idx[k % m + 1]
      local a, b, c = P[ia], P[ib], P[ic]
      if cross(a, b, c) > 1e-9 then
        local ok = true
        for q = 1, m do
          local iq = idx[q]
          if iq ~= ia and iq ~= ib and iq ~= ic and inside(P[iq], a, b, c) then ok = false; break end
        end
        if ok then tris[#tris + 1] = { ia, ib, ic }; table.remove(idx, k); found = true; break end
      end
    end
    if not found then
      -- degenerate leftovers: drop a collinear vertex
      local dropped = false
      for k = 1, #idx do
        local m2 = #idx
        local a, b, c = P[idx[(k - 2) % m2 + 1]], P[idx[k]], P[idx[k % m2 + 1]]
        if abs(cross(a, b, c)) <= 1e-9 then table.remove(idx, k); dropped = true; break end
      end
      if not dropped then break end
    end
  end
  if #idx == 3 then tris[#tris + 1] = { idx[1], idx[2], idx[3] } end
  return tris
end

-- a loop split into runs by the camera's side: rock SOUTH of the walk (normal toward +z) = "low", else "tall".
-- Each run keeps one point of overlap with the next so the shell has no slit.
function M.runs(loop, southK, lowIn) -- league4: lowIn
  southK = southK or 0.42
  local n = #loop
  local cls, nzs = {}, {}
  local m = n - 1
  for i = 1, m do
    local a, b = loop[i], loop[i + 1]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local l = sqrt(dx * dx + dz * dz)
    nzs[i] = l > 0 and (-dx / l) or 0            -- normal = (dz, -dx) / l -> its z
  end
  -- the side by a smoothed normal (5 segments), then short runs absorbed by their neighbours (no flicker of shells)
  for i = 1, m do
    local acc = 0
    for d = -2, 2 do acc = acc + nzs[(i - 1 + d) % m + 1] end
    cls[i] = (acc / 5) > southK and "low" or "tall"
  end
  for _ = 1, 3 do
    for i = 1, m do
      local len = 1
      while len < m and cls[(i - 1 + len) % m + 1] == cls[i] do len = len + 1 end
      local prev = cls[(i - 2) % m + 1]
      if len < 6 and prev ~= cls[i] then for d = 0, len - 1 do cls[(i - 1 + d) % m + 1] = prev end end
    end
  end
  -- league4 (`lowIn = { { x0, z0, x1, z1 } }`): a narrow passage's flanks are drawn LOW inside these boxes - the tall
  -- 110 u faces either side of a 120 u throat stood between the camera and the walk as dark wedges (vr_lake's jet)
  for _, b in ipairs(lowIn or {}) do
    for i = 1, m do
      local a, c = loop[i], loop[i + 1]
      local mx, mz = (a[1] + c[1]) / 2, (a[2] + c[2]) / 2
      if mx >= b[1] and mx <= b[3] and mz >= b[2] and mz <= b[4] then cls[i] = "low" end
    end
  end
  -- start at a class change so a run never wraps
  local s = 1
  for i = 2, n - 1 do if cls[i] ~= cls[i - 1] then s = i; break end end
  local out = {}
  local cur
  for k = 0, n - 2 do
    local i = (s - 1 + k) % (n - 1) + 1
    if not cur or cur.kind ~= cls[i] then
      if cur then cur.pts[#cur.pts + 1] = { loop[i][1], loop[i][2] } end
      cur = { kind = cls[i], pts = { { loop[i][1], loop[i][2] } } }
      out[#out + 1] = cur
    end
    cur.pts[#cur.pts + 1] = { loop[i + 1][1], loop[i + 1][2] }
  end
  return out
end

-- ---- build ---------------------------------------------------------------------------------------------------------
-- the shape -> collision + levels + ramps + face runs, written into the room record (idempotent: a second call
-- replaces what the first wrote, keeps the data's own blocks / levels / ramps).
function M.build(room)
  local oc = room and room.ocean
  local sh = oc and oc.shape
  local gd = room and room.ground
  if type(sh) ~= "table" or type(gd) ~= "table" then return nil end
  local t0 = os.clock()
  -- kyogre9: a drawn SHIP (ocean.hull, ocean/OceanHull): its outline from `ship`, and the walk under its listing deck -
  -- bands across x `rise` apart, the outline pulled in `inset` - added to the areas (once), the outline cut out of the sea
  local hull = oc.hull
  if type(hull) == "table" and hull.walk and not sh._hullBands then
    local OH = require("src.colosseum.plus.ocean.OceanHull")
    if hull.ship and not hull.pts then local sp = hull.ship; hull.pts = OH.outline(sp[1], sp[2], sp[3], sp[4], sp[5]) end
    local walkPts = OH.inset(hull.pts, hull.walk.inset or 8)
    if hull.at then for _, q in ipairs(walkPts) do q[1], q[2] = q[1] + hull.at[1], q[2] + hull.at[2] end end -- (a ship moved by `at`)
    hull._walk = walkPts
    sh.areas = sh.areas or {}
    for _, a in ipairs(OH.bands(walkPts, hull.list, hull.walk.rise or 2)) do sh.areas[#sh.areas + 1] = a end
    for _, o in ipairs(room.obstacles or {}) do
      if o.id == hull.walk.hole then o.holes = o.holes or {}; o.holes[#o.holes + 1] = walkPts end
    end
    sh._hullBands = true
  end
  local grid = M.raster(sh, gd.x0, gd.z0, gd.x1, gd.z1)
  local H, R = grid.H, grid.R
  -- the data's own collision first (kept), then ours
  gd._ownBlocks = gd._ownBlocks or gd.blocks or {}
  gd._ownLevels = gd._ownLevels or gd.levels or {}
  gd._ownRamps = gd._ownRamps or gd.ramps or {}
  local blocks, levels, ramps = {}, {}, {}
  for _, b in ipairs(gd._ownBlocks) do blocks[#blocks + 1] = b end
  for _, b in ipairs(gd._ownLevels) do levels[#levels + 1] = b end
  for _, b in ipairs(gd._ownRamps) do ramps[#ramps + 1] = b end
  local rock = M.merge(grid, function(i, j) return H[i][j] == nil end)
  for _, b in ipairs(rock) do blocks[#blocks + 1] = b end
  local tiers = {}
  for i = 1, grid.nx do for j = 1, grid.nz do local h = H[i][j]; if h and h > 0 and not R[i][j] then tiers[h] = true end end end
  local tierList = {}
  for h in pairs(tiers) do tierList[#tierList + 1] = h end
  table.sort(tierList)
  for _, h in ipairs(tierList) do
    for _, r in ipairs(M.merge(grid, function(i, j) return H[i][j] == h and not R[i][j] end)) do levels[#levels + 1] = { r[1], r[2], r[3], r[4], h } end
  end
  for _, r in ipairs(sh.ramps or {}) do ramps[#ramps + 1] = M.snapRamp(r, grid.c, gd.x0, gd.z0) end
  gd.blocks, gd.levels, gd.ramps = blocks, levels, ramps
  -- the faces
  local faces = {}
  local walk = function(i, j) return H[i] ~= nil and H[i][j] ~= nil end
  -- kyogre9 (`openEdge = true`, coordinator: "a sea-to-horizon edge"): a room whose water fills the raster to its bounds
  -- draws no rock wall round its square edge - a loop lying wholly on the raster's border is collision only (the rim
  -- cap's flat sea and the sea plane carry the view out to the horizon)
  local function onBorder(lp)
    local x1, z1 = grid.x0 + grid.nx * grid.c, grid.z0 + grid.nz * grid.c
    for _, q in ipairs(lp) do
      if not (q[1] <= grid.x0 + grid.c * 1.5 or q[1] >= x1 - grid.c * 1.5 or q[2] <= grid.z0 + grid.c * 1.5 or q[2] >= z1 - grid.c * 1.5) then return false end
    end
    return true
  end
  for _, lp in ipairs(M.loops(grid, walk)) do
    if sh.openEdge and onBorder(lp) then goto nextLoop end
    do
    local sm = M.smoothLoop(lp, sh)
    for _, run in ipairs(M.runs(sm, sh.southK, sh.lowIn)) do faces[#faces + 1] = { kind = run.kind, pts = run.pts } end -- league4: lowIn
    end
    ::nextLoop::
  end
  -- the ledges: for each tier, the boundary of "this tier or higher" against lower WALK cells (ramps excluded both
  -- sides); a face rises from the lower floor to the tier
  for ti, h in ipairs(tierList) do
    local land
    local up = function(i, j) local v = H[i] and H[i][j]; return v ~= nil and (v >= h or land[i * 100000 + j] == true) and not R[i][j] end
    local below = tierList[ti - 1] or 0
    local pins = sh.smoothTops and M.pinsOf(ramps, h) or nil -- grasslip1
    land = sh.smoothTops and M.landing(grid, ramps, h) or {}
    for _, lp in ipairs(M.loops(grid, up)) do
      local sm = M.smoothLoop(lp, sh, pins)
      -- keep only the stretches whose outside is a lower walk cell (not rock, not a ramp)
      local run, out = nil, {}
      local base
      for k = 1, #sm - 1 do
        local a, b = sm[k], sm[k + 1]
        local mx, mz = (a[1] + b[1]) / 2, (a[2] + b[2]) / 2
        local dx, dz = b[1] - a[1], b[2] - a[2]
        local l = sqrt(dx * dx + dz * dz)
        local ok = false
        if l > 0 then
          -- the outside is on the normal's side, the tier inside: the ledge face looks out of the tier (-normal);
          -- note LightCave's shell stands on the NORMAL side, so the ledge's run is traced reversed (below)
          local px, pz = mx + dz / l * grid.c * 0.9, mz - dx / l * grid.c * 0.9
          local i, j = M.cellOf(grid, px, pz)
          local hv = H[i] and H[i][j]
          ok = hv ~= nil and hv < h and not (R[i] and R[i][j])
          local qi, qj = M.cellOf(grid, mx - dz / l * grid.c * 0.9, mz + dx / l * grid.c * 0.9)
          if R[qi] and R[qi][qj] then ok = false end
          -- only this tier's own edge (a higher tier inside belongs to its own loop), from the actual floor below
          local hin = H[qi] and H[qi][qj]
          if hin ~= nil and hin ~= h and not land[qi * 100000 + qj] then ok = false end
          if ok and run and run.base ~= hv then run = nil end
          base = hv
        end
        if ok then
          if not run then run = { kind = "ledge", h = h, base = base or below, pts = { { a[1], a[2] } } }; out[#out + 1] = run end
          run.pts[#run.pts + 1] = { b[1], b[2] }
        else
          run = nil
        end
      end
      for _, r in ipairs(out) do
        if #r.pts >= 3 then
          local rev = {}
          for k = #r.pts, 1, -1 do rev[#rev + 1] = r.pts[k] end
          r.pts = rev
          faces[#faces + 1] = r
        end
      end
    end
  end
  -- kyogre9: `smoothTops` - each tier's top as its smoothed outline (OceanRock fills it with the floor's picture); the
  -- level boxes' stair-stepped slabs are not drawn (`ground.noLevelDraw`; their collision stays)
  if sh.smoothTops then
    local tops = {}
    -- cpol2 (coordinator: "the cove cliff's base sand strip"): a lower tier's top ran on under every higher tier (its loop is
    -- "this tier or higher"), so along a cliff's sea side each lower tier's smoothed outline poked out past the cliff's foot -
    -- a stack of sand plates (1.6 / 3 / 3.5 / 4 ... u) round the cove's arms. A lower top now keeps 3 cells in from a higher
    -- tier's edge where that edge falls below it (it still runs under the higher tier where the two meet: no seam there).
    -- `topsUnder = true` keeps the old rule.
    local minN = {} -- the lowest walk height within 3 cells (once)
    local function nearLow(i, j, h)
      local row = minN[i]
      if not row then row = {}; minN[i] = row end
      local m = row[j]
      if m == nil then
        m = math.huge
        for di = -3, 3 do local Hc = H[i + di]; if Hc then for dj = -3, 3 do local v = Hc[j + dj]; if v ~= nil and v < m then m = v end end end end
        row[j] = m
      end
      return m < h
    end
    for _, h in ipairs(tierList) do
      local land = M.landing(grid, ramps, h) -- grasslip1
      local up = function(i, j)
        local v = H[i] and H[i][j]
        if v ~= nil and land[i * 100000 + j] and not R[i][j] then return true end -- grasslip1
        if v == nil or v < h or R[i][j] then return false end
        -- (only under a CLIFF tier - 20 u or more, `topsTrimMin`: the low steps' tops keep nesting as before, else their
        --  near-equal heights met coplanar - the zfight guard)
        return v == h or sh.topsUnder == true or v < (sh.topsTrimMin or 20) or not nearLow(i, j, h)
      end
      local pins, heads = M.pinsOf(ramps, h) -- grasslip1
      for _, lp in ipairs(M.loops(grid, up)) do
        local sm = M.smoothLoop(lp, sh, pins)
        if M.loopArea(sm) > 0 then tops[#tops + 1] = { h = h, pts = sm, heads = heads } end
      end
    end
    oc._tops = tops
    gd.noLevelDraw = true
  end
  oc._faces = faces
  oc._grid = grid
  M.stats.builds = M.stats.builds + 1
  M.stats.cells = grid.nx * grid.nz
  M.stats.blocks = #blocks
  M.stats.levels = #levels
  M.stats.faces = #faces
  M.stats.ms = (os.clock() - t0) * 1000
  return grid, faces
end

-- ---- reachability (tests / audits): 8-neighbour BFS over the walk cells; a step between tiers only on a ramp or
-- between ramp cells and their neighbours (heights checked by the caller's tolerance through `stepOk`)
-- kyogre3: `free(x, z)` (optional) = a cell's centre may be stood on (locks / solid pieces in a test's reach)
function M.reach(grid, sx, sz, stepOk, free)
  local H, R = grid.H, grid.R
  local si, sj = M.cellOf(grid, sx, sz)
  if not (H[si] and H[si][sj] ~= nil) then return nil end
  stepOk = stepOk or function(a, b, ra, rb) return a == b or ra or rb end
  local seen = { [si * 100000 + sj] = true }
  local q, head = { { si, sj } }, 1
  while head <= #q do
    local i, j = q[head][1], q[head][2]
    head = head + 1
    for di = -1, 1 do
      for dj = -1, 1 do
        if di ~= 0 or dj ~= 0 then
          local a, b = i + di, j + dj
          local k = a * 100000 + b
          if not seen[k] and H[a] and H[a][b] ~= nil and (di == 0 or dj == 0 or (H[i + di][j] ~= nil and H[i][j + dj] ~= nil)) then
            if stepOk(H[i][j], H[a][b], R[i][j], R[a][b]) and (not free or free(grid.x0 + (a - 0.5) * grid.c, grid.z0 + (b - 0.5) * grid.c)) then seen[k] = true; q[#q + 1] = { a, b } end
          end
        end
      end
    end
  end
  return function(x, z) local i, j = M.cellOf(grid, x, z); return seen[i * 100000 + j] == true end, #q
end

return M
