-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ PAINTED SHORES (user 2026-12-31: "Make the ground textures and paths in hollowmere look better please" - the same for the other
-- sea places). ground.paint = { kind = "shore", ... } (ground/GroundPaint.extend hands over): a sandy place's whole ground as ONE part with ONE
-- picture, painted by the GPU when the room loads. Where nothing lies on the sand a painted sand (128 x 128 u) repeats, its tone changed by
-- wide soft patches in the corners' colours; every 32 u block where there is something has its own place in the picture and runs into the
-- repeating sand without a seam (ground/ShoreGlsl). The picture is packed (ground/TexPack). Works on both kinds of room:
--   * a RELIEF room (Driftwood: polish.relief): the dress's own floor triangles, so every height stays;
--   * a TIER room (ocean.shape with smoothTops): the tiers' own outlines (`ocean._tops`), in far fewer pieces than before.
-- Never touched: collision, the shore's slopes (their picture follows the new sand, their shape and wet edge stay), the water.
-- Data, all optional, places in the room's x / z:
--   ways    = { { w, kind = "worn" | "shell" | "stone", pts } }      areas = { { kind, pts } } (the same grounds, filled)
--   walks   = { { w, pts } } boards laid across a way                decks = { { x0, z0, x1, z1 } } rows of long boards
--   grass   = { { x, z, r, tufts } }   rock = { { x, z, r } }   damp = { { x, z, r } }   shade = { { x, z, r } }
--   steps   = { { pts } } footprints   wrack = { { w, pts } } the weed line the tide left    keels = { { x, z, angle, length } }
--   nets    = { { x, z, angle, rx, rz } }   finds = { { x, z, r, n } } shells, starfish, sticks, pebbles in a group
--   soft    = { { x, z, rx, rz, angle, dark? } } a dune's lee or its bright back
--   tufts   = { { x, z, r, n } }   stones = { { x, z, r, n, size } }   sticks = { { x, z, angle, length } }   stakes = { { x, z, h } }
--   wood = true (the relief's plaza is a deck: its sides in timber)   turf = the height tiers are green from   plainOver = tiers above it stay plain, deckOver = tiers above it are a ship's boards
--   look = { colours }, mood = { ripples, grit, shells }, seed
local M = {}
M.ON = true
M.B, M.PAD, M.G = 32, 8, 4
M.stats = { bakes = 0, fails = 0 }
M.LOOK = { sand = { 0.89, 0.79, 0.60 }, sand2 = { 0.80, 0.69, 0.51 }, worn = { 0.78, 0.67, 0.50 }, damp = { 0.68, 0.63, 0.58 }, grass = { 0.47, 0.53, 0.27 }, grass2 = { 0.68, 0.66, 0.38 },
  rock = { 0.76, 0.69, 0.58 }, stone = { 0.88, 0.83, 0.74 }, stone2 = { 0.78, 0.72, 0.62 }, shell = { 1.0, 0.96, 0.89 }, wood = { 0.60, 0.56, 0.51 }, moss = { 0.45, 0.48, 0.24 }, weed = { 0.40, 0.36, 0.17 } }
local floor, ceil, min, max, abs, sqrt, sin, cos = math.floor, math.ceil, math.min, math.max, math.abs, math.sqrt, math.sin, math.cos
local function GP() return require("src.colosseum.plus.ground.GroundPaint") end

-- a room's own dice (the same ones every time, on every machine)
function M.dice(seed)
  local s = (seed or 1) * 7919 % 2147483647 + 1
  return function(a, b) s = s * 16807 % 2147483647; local r = s / 2147483647; return a and a + (b - a) * r or r end
end

-- ---- the fields (pure): signed distances to the ways, soft spots -------------------------------------------------------
local function segD(px, pz, a, b)
  local dx, dz = b[1] - a[1], b[2] - a[2]
  local l = dx * dx + dz * dz
  local t = l > 0 and max(0, min(1, ((px - a[1]) * dx + (pz - a[2]) * dz) / l)) or 0
  local x, z = px - a[1] - dx * t, pz - a[2] - dz * t
  return sqrt(x * x + z * z)
end
function M.fields(pt, box, tiers, grid)
  local G = M.G
  local nx, nz = ceil((box[3] - box[1]) / G) + 1, ceil((box[4] - box[2]) / G) + 1
  local F = { nx = nx, nz = nz, x0 = box[1], z0 = box[2], worn = {}, stone = {}, shell = {}, grass = {}, damp = {}, rock = {}, shade = {} }
  for i = 1, nx * nz do F.worn[i], F.stone[i], F.shell[i], F.grass[i], F.damp[i], F.rock[i], F.shade[i] = 14, 14, 14, 0, 0, 0, 0 end
  local function splat(a, b, r, fn)
    local i0, i1 = max(0, ceil((min(a[1], b[1]) - r - F.x0) / G)), min(nx - 1, floor((max(a[1], b[1]) + r - F.x0) / G))
    local j0, j1 = max(0, ceil((min(a[2], b[2]) - r - F.z0) / G)), min(nz - 1, floor((max(a[2], b[2]) + r - F.z0) / G))
    for j = j0, j1 do for i = i0, i1 do local d = segD(F.x0 + i * G, F.z0 + j * G, a, b); if d < r then fn(j * nx + i + 1, d) end end end
  end
  local function inside(loops, fn)
    for j = 0, nz - 1 do
      local xs = GP().crossings(loops, F.z0 + j * G + 0.01, 1)
      for k = 1, #xs - 1, 2 do for i = max(0, ceil((xs[k] - F.x0) / G)), min(nx - 1, floor((xs[k + 1] - F.x0) / G)) do fn(j * nx + i + 1) end end
    end
  end
  for _, p in ipairs(pt.ways or {}) do
    local to, w = F[p.kind or "worn"], (p.w or 16) / 2
    for k = 1, #p.pts - 1 do splat(p.pts[k], p.pts[k + 1], w + 14, function(q, d) d = max(-14, d - w); if d < to[q] then to[q] = d end end) end
  end
  for _, p in ipairs(pt.areas or {}) do
    local to, P = F[p.kind or "worn"], {}
    for k, q in ipairs(p.pts) do P[k] = q end; P[#P + 1] = P[1]
    local own = {}
    inside({ P }, function(q) own[q] = -14 end)
    for k = 1, #P - 1 do splat(P[k], P[k + 1], 14, function(q, d) local o = own[q]; if not o then own[q] = d elseif o < 0 then own[q] = max(o, -d) else own[q] = min(o, d) end end) end
    for q, d in pairs(own) do if d < to[q] then to[q] = d end end
  end
  for _, t in ipairs(tiers or {}) do -- (green tiers)
    local g = pt.turf and t.h >= pt.turf and t.h < (pt.plainOver or 1e9) and 1 or 0
    inside({ t.pts }, function(q) F.grass[q] = g end)
  end
  for _, t in ipairs(tiers or {}) do -- grasslip1: a turf cliff's green runs 3 u on under the lip (no pale flecks of sand on its rim)
    if pt.turf and t.h >= pt.turf and t.h < (pt.plainOver or 1e9) then for k = 1, #t.pts - 1 do splat(t.pts[k], t.pts[k + 1], 3, function(q) F.grass[q] = 1 end) end end
  end
  local function spots(list, to)
    for _, b in ipairs(list or {}) do
      local c, r = { b[1], b[2] }, (b[3] or 10) * 1.35
      splat(c, c, r, function(q, d) to[q] = max(to[q], min(1, (r - d) / (r * 0.55))) end)
    end
  end
  spots(pt.grass, F.grass); spots(pt.rock, F.rock); spots(pt.damp, F.damp); spots(pt.shade, F.shade)
  -- the sand gets damp towards the water, in the colour the shallows have there (the lake's shader): along every low edge with no land beyond it
  local wet = pt.wet or 15
  for _, t in ipairs(grid and tiers or {}) do
    if t.h < 7 and t.h > 1 then
      for k = 1, #t.pts - 1 do
        local a, b = t.pts[k], t.pts[k + 1]
        local dx, dz = b[1] - a[1], b[2] - a[2]; local l = sqrt(dx * dx + dz * dz)
        if l > 1e-3 then
          local land = false
          for e = 1, 2 do
            local i, j = floor(((a[1] + b[1]) / 2 + dz / l * 9 * e - grid.x0) / grid.c) + 1, floor(((a[2] + b[2]) / 2 - dx / l * 9 * e - grid.z0) / grid.c) + 1
            local h = grid.H[i] and grid.H[i][j]
            if h and h > 1 then land = true end
          end
          if not land then splat(a, b, wet, function(q, d) F.damp[q] = max(F.damp[q], 1 - d / wet) end) end
        end
      end
    end
  end
  return F
end
-- which 32 u blocks have something on them, and which are all grass
function M.blocks(F, bits, box)
  local on, B, G = {}, M.B, M.G
  local green = {}
  local function key(x, z) return floor(x / B) .. "," .. floor(z / B) end
  for j = 0, F.nz - 1 do for i = 0, F.nx - 1 do
    local q = j * F.nx + i + 1
    local g = F.grass[q]
    if F.worn[q] < 7.5 or F.stone[q] < 11 or F.shell[q] < 12 or (g > 0.003 and g < 0.997) or F.damp[q] > 0 or F.rock[q] > 0 or F.shade[q] > 0 then
      local x, z = F.x0 + i * G, F.z0 + j * G
      for a = -1, 1 do for b = -1, 1 do on[key(x + a * 6, z + b * 6)] = true end end -- (the borders wander by a few u)
    elseif g >= 0.997 then local k = key(F.x0 + i * G, F.z0 + j * G); green[k] = (green[k] or 0) + 1 end
  end end
  for _, d in ipairs(bits) do
    local ca, sa = abs(cos(d.a)), abs(sin(d.a))
    local rx, rz = d.w * ca + d.h * sa, d.w * sa + d.h * ca
    for a = floor((d.x - rx) / B), floor((d.x + rx) / B) do for b = floor((d.z - rz) / B), floor((d.z + rz) / B) do on[a .. "," .. b] = true end end
  end
  local full = (B / G) * (B / G)
  for k, n in pairs(green) do if n < full then on[k] = true; green[k] = nil end end
  return on, green
end

-- ---- the small things (pure) -------------------------------------------------------------------------------------------
-- { x, z, a = angle, w, h = half sizes, k = kind (ShoreGlsl.bits), s = seed, o = strength }
function M.bits(pt)
  local out = {}
  local rnd = M.dice((pt.seed or 0) + 17)
  local function add(k, x, z, a, w, h, o) out[#out + 1] = { k = k, x = x, z = z, a = a or 0, w = w, h = h, s = rnd(), o = o or 1 } end
  local function along(P, fn) -- fn(at, x, z, dx, dz, total); returns the way on to the next
    local total = 0
    for k = 1, #P - 1 do total = total + sqrt((P[k + 1][1] - P[k][1]) ^ 2 + (P[k + 1][2] - P[k][2]) ^ 2) end
    local s, nxt = 0, 0
    for k = 1, #P - 1 do
      local a, b = P[k], P[k + 1]
      local dx, dz = b[1] - a[1], b[2] - a[2]; local l = max(1e-6, sqrt(dx * dx + dz * dz))
      while nxt <= s + l do local t = (nxt - s) / l; nxt = nxt + fn(nxt, a[1] + dx * t, a[2] + dz * t, dx / l, dz / l, total) end
      s = s + l
    end
  end
  for _, k in ipairs(pt.keels or {}) do add(7, k[1], k[2], math.rad(k[3] or 0), (k[4] or 40) / 2, k[5] or 3.4) end
  for _, q in ipairs(pt.soft or {}) do add(8, q[1], q[2], math.rad(q[5] or 0), q[3] or 20, q[4] or 10); out[#out].s = q[6] and 0.2 or 0.8 end
  for _, d in ipairs(pt.decks or {}) do
    local z = d[2]
    while z < d[4] - 1 do
      local w = min(rnd(3.6, 4.4), d[4] - z)
      local x = d[1] - rnd(0, 24)
      while x < d[3] do
        local l = rnd(26, 46)
        local a, b = max(d[1], x), min(d[3], x + l)
        if b - a > 2 then add(0, (a + b) / 2, z + w / 2, rnd(-0.004, 0.004), (b - a) / 2 - 0.12, w / 2 - 0.10, 0.45) end
        x = x + l
      end
      z = z + w
    end
  end
  for _, p in ipairs(pt.walks or {}) do
    along(p.pts, function(at, x, z, dx, dz)
      local w = rnd(3.3, 4.7)
      if rnd() > (p.gone or 0.07) then
        local off = rnd(-1.0, 1.0)
        add(0, x - dz * off, z + dx * off, math.atan2(dx, -dz) + rnd(-0.05, 0.05), (p.w or 20) / 2 * rnd(0.90, 1.07), w / 2 - 0.22, p.sand or 1)
      end
      return w
    end)
  end
  for _, n in ipairs(pt.nets or {}) do add(5, n[1], n[2], math.rad(n[3] or 0), (n[4] or 14) * 1.15, (n[5] or 9) * 1.15) end
  for _, p in ipairs(pt.wrack or {}) do
    along(p.pts, function(at, x, z, dx, dz, total)
      local w = p.w or 5
      local off, r = rnd(-0.6, 0.6) * w, rnd(5, 11)
      if rnd() > 0.16 then add(4, x - dz * off, z + dx * off, math.atan2(dz, dx) + rnd(-0.25, 0.25), r, rnd(0.45, 0.9) * w) end
      if rnd() < 0.30 then add(6, x - dz * rnd(-w, w), z + dx * rnd(-w, w), rnd(0, 6.3), rnd(2.5, 6), rnd(0.7, 1.1)) end
      if rnd() < 0.45 then local r2 = rnd(0.8, 1.5); add(2, x - dz * rnd(-w, w) * 1.4, z + dx * rnd(-w, w) * 1.4, rnd(0, 6.3), r2, r2) end
      return r * rnd(0.9, 1.7)
    end)
  end
  for _, q in ipairs(pt.finds or {}) do
    for i = 1, q[4] or 6 do
      local a, r = rnd(0, 6.3), (q[3] or 10) * sqrt(rnd())
      local x, z, k = q[1] + cos(a) * r, q[2] + sin(a) * r, rnd()
      if i == 1 and k < 0.6 then add(3, x, z, rnd(0, 6.3), 2.7, 2.7)
      elseif k < 0.72 then local s = rnd(0.9, 1.9); add(2, x, z, rnd(0, 6.3), s, s)
      elseif k < 0.90 then add(6, x, z, rnd(0, 6.3), rnd(2.5, 5.5), rnd(0.7, 1.1))
      else add(4, x, z, rnd(0, 6.3), rnd(3, 5), rnd(1.2, 2)) end
    end
  end
  for n, P in ipairs(pt.steps or {}) do
    local side = 1
    along(P, function(at, x, z, dx, dz, total)
      local j = sin(at * 1.7 + n) * 0.35
      add(1, x - dz * (1.25 * side + j), z + dx * (1.25 * side + j), math.atan2(dz, dx) + 0.12 * side, 1.7, 1.2, min(1, min(at, total - at) / 14 + 0.15))
      side = -side
      return 4.6 + j
    end)
  end
  return out
end

-- ---- the mesh ----------------------------------------------------------------------------------------------------------
-- cells of the picture: { col, x0, z0, w, h } in units; a vertex keeps its cell and its place in it until the size is known
local REP = 128
function M.cells()
  local C = { list = { { 0, 0, 0, REP, REP }, { 0.4, 0, 0, REP, REP }, { 0.6, 0, 0, 64, 32 }, { 0.8, 0, 0, 32, 32 }, { 1, 0, 0, 32, 32 } }, at = {} }
  C.SAND, C.GRASS, C.WOOD, C.ROCK, C.BLADE, C.FIXED = 1, 2, 3, 4, 5, 5
  return C
end
-- where every cell lies; px = pixels a unit; the picture stays within `most`
function M.pack(C, px, most)
  local P = M.PAD
  local own = #C.list - C.FIXED
  local function try(p, cols)
    local c, rp = floor(M.B * p) + 2 * P, floor(REP * p) + 2 * P
    local W = max(cols * c, 2 * rp + 2 * c)
    cols = floor(W / c)
    local top = max(rp, 3 * c)
    return W, top + ceil(own / cols) * c, c, rp, cols, top
  end
  local W, H, c, rp, cols, top
  while true do
    local best
    for n = 4, 64 do
      local a = { try(px, n) }
      if a[1] <= most and a[2] <= most and (not best or a[1] * a[2] * (1 + 0.15 * max(a[1] / a[2], a[2] / a[1])) < best[1] * best[2] * (1 + 0.15 * max(best[1] / best[2], best[2] / best[1]))) then best = a end
    end
    if best then W, H, c, rp, cols, top = best[1], best[2], best[3], best[4], best[5], best[6]; break end
    px = px * 0.96
    if px < 0.5 then error("too many blocks") end
  end
  C.px, C.w, C.h = px, ceil(W / 8) * 8, ceil(H / 8) * 8
  local pos = { { 0, 0 }, { rp, 0 }, { 2 * rp, 0 }, { 2 * rp, c }, { 2 * rp + c, c } }
  for k, l in ipairs(C.list) do
    local q = pos[k]
    if not q then local n = k - C.FIXED - 1; q = { n % cols * c, top + floor(n / cols) * c } end
    l.px, l.pz = q[1], q[2]
    l.pw, l.ph = floor(l[4] * px) + 2 * P, floor(l[5] * px) + 2 * P
  end
end
function M.setUv(v, C)
  local uv, P, L = v.uv, M.PAD, C.list
  for i = 0, #v / 12 - 1 do
    local l = L[v[i * 12 + 4]]
    v[i * 12 + 4], v[i * 12 + 5] = (l.px + P + uv[i * 2 + 1] * C.px) / C.w, (l.pz + P + uv[i * 2 + 2] * C.px) / C.h
  end
  v.uv = nil
  return v
end
local function put(v, x, y, z, cell, u, w, r, g, b, nx, ny, nz)
  local n, m = #v, #v.uv
  v[n + 1], v[n + 2], v[n + 3], v[n + 4], v[n + 5], v[n + 6], v[n + 7], v[n + 8], v[n + 9], v[n + 10], v[n + 11], v[n + 12] = x, y, z, cell, 0, r, g, b, 255, nx, ny, nz
  v.uv[m + 1], v.uv[m + 2] = u, w
end
M.put = put

-- wide soft changes of tone, in the corners' colours (the repeat of the sand is not seen)
local function hash(i, j, s) local n = sin(i * 127.1 + j * 311.7 + s * 74.7) * 43758.5453; return n - floor(n) end
local function vn(x, z, u, s)
  x, z = x / u, z / u
  local i, j = floor(x), floor(z); local f, g = x - i, z - j
  f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
  return (hash(i, j, s) * (1 - f) + hash(i + 1, j, s) * f) * (1 - g) + (hash(i, j + 1, s) * (1 - f) + hash(i + 1, j + 1, s) * f) * g
end
function M.tone(x, z)
  local a, b = vn(x, z, 70, 1) - 0.5, vn(x, z, 190, 2) - 0.5
  local k, h = 0.955 + 0.10 * a + 0.09 * b, vn(x, z, 120, 3) - 0.5
  return min(1, k * (1 + 0.035 * h)), min(1, k), min(1, k * (1 - 0.06 * h))
end

-- a flat or sloping piece (its corners { x, y, z, r, g, b, nx, ny, nz }) cut to the picture's cells
local function clip(poly, ax, val, up)
  local out, n = {}, #poly
  for i = 1, n do
    local a, b = poly[i], poly[i % n + 1]
    local ia, ib = (up and a[ax] >= val) or (not up and a[ax] <= val), (up and b[ax] >= val) or (not up and b[ax] <= val)
    if ia then out[#out + 1] = a end
    if ia ~= ib then local t = (val - a[ax]) / (b[ax] - a[ax]); local q = {}; for c = 1, 9 do q[c] = a[c] + (b[c] - a[c]) * t end; out[#out + 1] = q end
  end
  return out
end
function M.lay(v, C, poly, mode) -- mode "sand" = only the repeating one (the shore's slopes, the bed), in pieces of 64 u
  local B = mode == "bed" and 64 or M.B
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  for _, q in ipairs(poly) do x0, z0, x1, z1 = min(x0, q[1]), min(z0, q[3]), max(x1, q[1]), max(z1, q[3]) end
  for bx = floor(x0 / B + 1e-6), max(floor(x0 / B + 1e-6), ceil(x1 / B - 1e-6) - 1) do
    local cx = (x0 >= bx * B and x1 <= (bx + 1) * B) and poly or clip(clip(poly, 1, bx * B, true), 1, (bx + 1) * B, false)
    if #cx >= 3 then for bz = floor(z0 / B + 1e-6), max(floor(z0 / B + 1e-6), ceil(z1 / B - 1e-6) - 1) do
      local c = (z0 >= bz * B and z1 <= (bz + 1) * B) and cx or clip(clip(cx, 3, bz * B, true), 3, (bz + 1) * B, false)
      if #c >= 3 then
        local cell, ox, oz
        local k = bx .. "," .. bz
        if B == M.B and C.on[k] then
          cell = C.at[k]
          if not cell then cell = #C.list + 1; C.list[cell] = { 0.2, bx * B, bz * B, B, B }; C.at[k] = cell end
          ox, oz = bx * B, bz * B
        else
          cell = B == M.B and C.green[k] and C.GRASS or C.SAND
          ox, oz = floor(bx * B / REP) * REP, floor(bz * B / REP) * REP
        end
        for i = 2, #c - 1 do for _, q in ipairs({ c[1], c[i], c[i + 1] }) do
          local r, g, b = M.tone(q[1], q[3])
          put(v, q[1], q[2], q[3], cell, q[1] - ox, q[3] - oz, floor(min(255, q[4] * r)), floor(min(255, q[5] * g)), floor(min(255, q[6] * b)), q[7], q[8], q[9])
        end end
      end
    end end
  end
end
-- a relief's own end (west, south, east): the land runs on past the room's straight side and down under the sea, now near, now far -
-- a beach with small bays, not a ruler's line. Outside the walk: nothing stands there
function M.rim(v, C, def, y)
  local L = {}
  local function add(x, z, nx, nz) L[#L + 1] = { x, z, nx, nz, y(x, z) or 0 } end
  local x0, z0, x1, z1 = def.x0, def.z0, def.x1, def.z1
  for z = z0, z1 - 8, 8 do add(x0, z, -1, 0) end
  for k = 0, 6 do local a = k / 6 * math.pi / 2; add(x0, z1, -cos(a), sin(a)) end
  for x = x0 + 10, x1 - 10, 8 do add(x, z1, 0, 1) end
  for k = 0, 6 do local a = k / 6 * math.pi / 2; add(x1, z1, sin(a), cos(a)) end
  for z = z1 - 8, z0, -8 do add(x1, z, 1, 0) end
  local N, R = 9, {}
  for i, p in ipairs(L) do
    local ex, ez = p[1] + p[3] * 30, p[2] + p[4] * 30
    local flat = 52 * max(0, min(1, (vn(ex, ez, 62, 5) - 0.22) / 0.56)) + 12 * vn(ex, ez, 19, 6) -- (how far the sand runs on before it falls: the bays)
    local w = flat + 16 + max(0, p[5]) * 1.4
    R[i] = {}
    for k = 0, N do
      local t = k / N
      local x, z = p[1] + p[3] * w * t, p[2] + p[4] * w * t
      local fall = max(0, (t * w - flat * 0.75) / (w - flat * 0.75)); fall = fall * fall * (3 - 2 * fall)
      local h = p[5] + (min(-5, p[5] - 5) - p[5]) * fall - min(1, t * 2) * (1 - fall) * 0.4 * max(0, p[5] - 3) + (k > 0 and k < N and 0.7 * (vn(x, z, 11, 7) - 0.5) or 0)
      local c = 246 - 78 * max(0, min(1, (2.6 - h) / 2))
      R[i][k] = { x, h, z, c, c * 0.985, c * 0.95, p[3] * 0.18, 0.96, p[4] * 0.18 }
    end
  end
  local function tri(a, b, c)
    if (b[1] - a[1]) * (c[3] - a[3]) - (b[3] - a[3]) * (c[1] - a[1]) > 0 then b, c = c, b end
    M.lay(v, C, { a, b, c })
  end
  for i = 1, #L - 1 do for k = 0, N - 1 do local a, b, c, d = R[i][k], R[i + 1][k], R[i + 1][k + 1], R[i][k + 1]; tri(a, b, c); tri(a, c, d) end end
end
-- a level piece in ship's boards along z (a hulk's deck: tiers from pt.deckOver on)
function M.boards(v, C, poly)
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  for _, q in ipairs(poly) do x0, z0, x1, z1 = min(x0, q[1]), min(z0, q[3]), max(x1, q[1]), max(z1, q[3]) end
  for bx = floor(x0 / 32), ceil(x1 / 32) - 1 do for bz = floor(z0 / 64), ceil(z1 / 64) - 1 do
    local c = clip(clip(clip(clip(poly, 1, bx * 32, true), 1, (bx + 1) * 32, false), 3, bz * 64, true), 3, (bz + 1) * 64, false)
    for i = 2, #c - 1 do for _, q in ipairs({ c[1], c[i], c[i + 1] }) do put(v, q[1], q[2], q[3], C.WOOD, q[3] - bz * 64, q[1] - bx * 32, 226, 222, 214, 0, 1, 0) end end
  end end
end
-- a ready part's triangles onto the picture. how = "ground" | "shore" (a slope too: seen from above) | "wood" | "rock"
function M.take(v, C, w, how, k, k2, k3)
  k = k or 1; k2, k3 = k2 or k, k3 or k
  for t = 1, #w, 36 do
    local P, up = {}, 0
    for i = 0, 2 do local o = t + i * 12; P[i + 1] = { w[o], w[o + 1], w[o + 2], min(255, w[o + 5] * k), min(255, w[o + 6] * k2), min(255, w[o + 7] * k3), w[o + 9], w[o + 10], w[o + 11] }; up = up + w[o + 10] end
    if how == "shore" or how == "ground" and up > 1.2 then
      M.lay(v, C, P)
    else
      local cell = how == "wood" and C.WOOD or C.ROCK
      local W, H = C.list[cell][4], C.list[cell][5]
      local ax = abs(P[1][7]) > abs(P[1][9]) and 3 or 1
      local u0, w0 = math.huge, math.huge
      local U = {}
      for i, q in ipairs(P) do local a, b = q[ax], up > 1.2 and q[ax == 1 and 3 or 1] or -q[2]; U[i] = { a, b }; u0, w0 = min(u0, a), min(w0, b) end
      u0, w0 = floor(u0 / 8) * 8, floor(w0 / 8) * 8
      local su = (u0 / 8 * 8) % (W / 2)
      for i, q in ipairs(P) do put(v, q[1], q[2], q[3], cell, min(W, U[i][1] - u0 + su), min(H, U[i][2] - w0), floor(q[4]), floor(q[5]), floor(q[6]), q[7], q[8], q[9]) end
    end
  end
end

-- ---- the standing little things: grass blades, stones, sticks, stakes (in the same part, no draw of their own) --------------------------------
function M.small(v, C, pt, y, low)
  local rnd = M.dice((pt.seed or 0) + 91)
  local function tri(cell, a, b, c, n, s) -- corners { x, y, z, u, w, shade }
    for _, q in ipairs({ a, b, c }) do local k = floor((q[6] or 1) * (s or 1) * 255); put(v, q[1], q[2], q[3], cell, q[4], q[5], k, k, k, n[1], n[2], n[3]) end
  end
  local U = { 0, 1, 0 }
  local function tuft(x, z, s)
    local h = y(x, z)
    if not h then return end
    for i = 1, low and 6 or 11 do
      local a, len, lean = rnd(0, 6.28), s * rnd(0.6, 1.15), rnd(0.15, 0.75)
      local bx, bz, w = x + cos(a) * rnd(0, 0.9), z + sin(a) * rnd(0, 0.9), s * rnd(0.055, 0.09)
      local tx, tz = bx + cos(a) * len * lean, bz + sin(a) * len * lean
      local sx, sz, u = -sin(a) * w, cos(a) * w, rnd(1, 31)
      local top = h + len * sqrt(1 - lean * lean * 0.8)
      local A, B2, T = { bx - sx, h - 0.3, bz - sz, u, 1, 0.80 }, { bx + sx, h - 0.3, bz + sz, u, 1, 0.80 }, { tx, top, tz, u, 31, 1 }
      local n = { cos(a) * -0.25, 0.94, sin(a) * -0.25 }
      tri(C.BLADE, A, B2, T, n); tri(C.BLADE, B2, A, T, n)
    end
  end
  M.tuftCount = 0
  local function group(q, n, fn)
    for _ = 1, n do local a, r = rnd(0, 6.28), (q[3] or 8) * sqrt(rnd()); fn(q[1] + cos(a) * r, q[2] + sin(a) * r, r / max(1, q[3] or 8)) end
  end
  for _, q in ipairs(pt.grass or {}) do group(q, floor((q[4] or 0) * (low and 0.5 or 1)), function(x, z, e) tuft(x, z, 4.6 - 1.6 * e); M.tuftCount = M.tuftCount + 1 end) end
  for _, q in ipairs(pt.tufts or {}) do group(q, floor((q[4] or 5) * (low and 0.6 or 1) + 0.5), function(x, z, e) tuft(x, z, (q[5] or 6) - 1.8 * e); M.tuftCount = M.tuftCount + 1 end) end
  -- a stone: a low ragged dome of two rings
  local function stone(x, z, s)
    local h = y(x, z)
    if not h then return end
    local n, a0, u0 = 6, rnd(0, 6.28), rnd(0, 12)
    local R1, R2 = {}, {}
    local flat, tone = rnd(0.45, 0.75), rnd(0.80, 1.0)
    for i = 0, n - 1 do
      local a = a0 + i / n * 6.2832
      local r = s * rnd(0.82, 1.15)
      R1[i] = { x + cos(a) * r, h - 0.4, z + sin(a) * r, 10 + cos(a) * 8 + u0, 16 + sin(a) * 9, 0.62 }
      R2[i] = { x + cos(a) * r * 0.66, h + s * flat * rnd(0.72, 1), z + sin(a) * r * 0.66, 10 + cos(a) * 4 + u0, 16 + sin(a) * 5, 0.95 }
    end
    local T = { x + rnd(-0.2, 0.2) * s, h + s * flat * 1.12, z + rnd(-0.2, 0.2) * s, 10 + u0, 16, 1 }
    for i = 0, n - 1 do
      local j = (i + 1) % n
      local a = a0 + (i + 0.5) / n * 6.2832
      local side, up = { cos(a) * 0.80, 0.6, sin(a) * 0.80 }, { cos(a) * 0.25, 0.97, sin(a) * 0.25 }
      tri(C.ROCK, R1[i], R2[j], R1[j], side, tone); tri(C.ROCK, R1[i], R2[i], R2[j], side, tone); tri(C.ROCK, R2[i], T, R2[j], up, tone)
    end
  end
  for _, q in ipairs(pt.stones or {}) do group(q, floor((q[4] or 4) * (low and 0.7 or 1) + 0.5), function(x, z) stone(x, z, (q[5] or 2) * rnd(0.55, 1.25)) end) end
  -- a bar of wood from a to b, r thick (six-sided would not show: four)
  local function bar(a, b, r, r2)
    local dx, dy, dz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
    local l = max(1e-6, sqrt(dx * dx + dy * dy + dz * dz)); dx, dy, dz = dx / l, dy / l, dz / l
    local px, py, pz = dz, 0, -dx -- across
    if abs(dy) > 0.7 then px, py, pz = 1, 0, 0 end
    local pl = sqrt(px * px + pz * pz); px, pz = px / pl, pz / pl
    local qx, qy, qz = py * dz - pz * dy, pz * dx - px * dz, px * dy - py * dx
    if qy < 0 then qx, qy, qz = -qx, -qy, -qz end
    local u0, w0 = rnd(0, max(0, 60 - l)), floor(rnd(0, 3.99)) * 8 + 1
    local K = { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }
    local function at(P, k, rr, u, w, s) return { P[1] + (px * k[1] + qx * k[2]) * rr, P[2] + (py * k[1] + qy * k[2]) * rr, P[3] + (pz * k[1] + qz * k[2]) * rr, u, w, s } end
    for i = 1, 4 do
      local k, m = K[i], K[i % 4 + 1]
      local nx, ny, nz = px * (k[1] + m[1]) / 2 + qx * (k[2] + m[2]) / 2, py * (k[1] + m[1]) / 2 + qy * (k[2] + m[2]) / 2, pz * (k[1] + m[1]) / 2 + qz * (k[2] + m[2]) / 2
      local s = 0.80 + 0.2 * max(0, ny)
      local A, B2, D, E = at(a, k, r, u0, w0, s), at(b, k, r2 or r, u0 + min(l, 58), w0, s), at(b, m, r2 or r, u0 + min(l, 58), w0 + 3, s), at(a, m, r, u0, w0 + 3, s)
      local n = { nx, ny, nz }
      local cr = (B2[2] - A[2]) * (D[3] - A[3]) - (B2[3] - A[3]) * (D[2] - A[2])
      local cr2 = (B2[3] - A[3]) * (D[1] - A[1]) - (B2[1] - A[1]) * (D[3] - A[3])
      local cr3 = (B2[1] - A[1]) * (D[2] - A[2]) - (B2[2] - A[2]) * (D[1] - A[1])
      if cr * nx + cr2 * ny + cr3 * nz > 0 then tri(C.WOOD, A, B2, D, n); tri(C.WOOD, A, D, E, n) else tri(C.WOOD, A, D, B2, n); tri(C.WOOD, A, E, D, n) end
    end
    local T = {}
    for i = 1, 4 do T[i] = at(b, K[i], r2 or r, 2 + (i % 2) * 2, w0 + (i > 2 and 2 or 0), 1.0) end
    tri(C.WOOD, T[1], T[2], T[3], { dx, dy, dz }); tri(C.WOOD, T[1], T[3], T[4], { dx, dy, dz }); tri(C.WOOD, T[1], T[3], T[2], { dx, dy, dz }); tri(C.WOOD, T[1], T[4], T[3], { dx, dy, dz })
  end
  for _, q in ipairs(pt.sticks or {}) do
    local a, l, r = math.rad(q[3] or 0), (q[4] or 14) / 2, q[5] or 0.9
    local x0, z0, x1, z1 = q[1] - cos(a) * l, q[2] - sin(a) * l, q[1] + cos(a) * l, q[2] + sin(a) * l
    local h0, h1 = y(x0, z0), y(x1, z1)
    if h0 and h1 then
      bar({ x0, h0 + r * 0.6, z0 }, { x1, h1 + r * 0.9, z1 }, r, r * 0.55)
      if l > 5 then local mx, mz = q[1] + cos(a) * l * 0.2, q[2] + sin(a) * l * 0.2; bar({ mx, (h0 + h1) / 2 + r * 0.6, mz }, { mx + cos(a + 0.8) * l * 0.55, (h0 + h1) / 2 + r * 2.6, mz + sin(a + 0.8) * l * 0.55 }, r * 0.5, r * 0.25) end
    end
  end
  for _, q in ipairs(pt.stakes or {}) do
    local h = y(q[1], q[2])
    if h then bar({ q[1], h - 1, q[2] }, { q[1] + rnd(-0.5, 0.5), h + (q[3] or 7) * rnd(0.85, 1.1), q[2] + rnd(-0.5, 0.5) }, 0.55, 0.48) end
  end
end

-- ---- the painter ------------------------------------------------------------------------------------------------------------
local function rgba(k) return max(0, min(1, k)) end
function M.bake(C, F, pt, bits)
  local g = love.graphics
  local SG = require("src.colosseum.plus.ground.ShoreGlsl")
  local trash = {}
  local function own(o) trash[#trash + 1] = o; return o end
  g.push("all"); g.reset()
  local T, clock = {}, love.timer.getTime
  local tt = clock()
  local function lap(k) local n = clock(); T[#T + 1] = k .. " " .. floor((n - tt) * 1000 + 0.5); tt = n end
  local ok, res, bytes, kind = pcall(function()
    if not M.shader then
      local vert = GP().VERT .. "\n"
      M.sandShader, M.grassShader, M.shader = g.newShader(vert, SG.sand()), g.newShader(vert, SG.grass()), g.newShader(vert, SG.ground())
      M.bitShader = g.newShader(SG.BITS_V .. "\n", SG.bits())
    end
    lap("shaders")
    local da, db = own(love.image.newImageData(F.nx, F.nz)), own(love.image.newImageData(F.nx, F.nz))
    for j = 0, F.nz - 1 do for i = 0, F.nx - 1 do
      local k = j * F.nx + i + 1
      da:setPixel(i, j, rgba((F.worn[k] + 14) / 28), rgba((F.stone[k] + 14) / 28), rgba((F.shell[k] + 14) / 28), rgba(F.grass[k]))
      db:setPixel(i, j, rgba(F.damp[k]), rgba(F.rock[k]), rgba(F.shade[k]), 1)
    end end
    local rd = own(love.image.newImageData(256, 256))
    local rng = love.math.newRandomGenerator(4711 + (pt.seed or 0))
    rd:mapPixel(function() return rng:random(0, 255) / 255, rng:random(0, 255) / 255, rng:random(0, 255) / 255, rng:random(0, 255) / 255 end)
    local ia, ib, ir = own(g.newImage(da)), own(g.newImage(db)), own(g.newImage(rd))
    ia:setFilter("linear", "linear"); ib:setFilter("linear", "linear"); ir:setFilter("nearest", "nearest"); ir:setWrap("repeat", "repeat")
    lap("fields")
    local look = {}
    for k, c in pairs(M.LOOK) do look["c" .. k:sub(1, 1):upper() .. k:sub(2)] = (pt.look and pt.look[k]) or c end
    local function colours(sh) for k, c in pairs(look) do if sh:hasUniform(k) then sh:send(k, c) end end; if sh:hasUniform("rnd") then sh:send("rnd", ir) end end
    local sh = M.shader
    local md = pt.mood or {}
    colours(sh); colours(M.sandShader); colours(M.grassShader); M.sandShader:send("mood", { md[1] or 1, md[2] or 1, md[3] or 1, 0 })
    -- the two tiles that repeat
    local n = floor(REP * C.px + 0.5)
    g.setBlendMode("replace", "premultiplied"); g.setColor(1, 1, 1, 1)
    local function tile(shader, kind)
      local t = own(g.newCanvas(n, n, { dpiscale = 1 }))
      local a, b = REP * 4, REP * 5
      local m = own(g.newMesh({ { 0, 0, a, a, kind, 0, 0, 1 }, { n, 0, b, a, kind, 0, 0, 1 }, { n, n, b, b, kind, 0, 0, 1 }, { 0, n, a, b, kind, 0, 0, 1 } }, "fan", "static"))
      g.setCanvas(t); g.setShader(shader); g.draw(m); g.setShader(); g.setCanvas()
      t:setFilter("linear", "linear"); t:setWrap("repeat", "repeat")
      return t
    end
    local sand, turf = tile(M.sandShader, 0), tile(M.grassShader, 0.4)
    sh:send("tSand", sand); sh:send("tGrass", turf)
    sh:send("fa", ia); sh:send("fb", ib); sh:send("box", { F.x0 - M.G / 2, F.z0 - M.G / 2, 1 / (F.nx * M.G), 1 / (F.nz * M.G) })
    local out = own(g.newCanvas(C.w, C.h, { dpiscale = 1 }))
    local q, e, fix = {}, M.PAD / C.px, {}
    for n, l in ipairs(C.list) do
      local x0, z0 = l[2] - e, l[3] - e
      if n <= C.FIXED then x0, z0 = x0 + REP * 4, z0 + (n == C.BLADE and 0 or REP * 4) end -- (repeating: away from 0, the rim comes round from the other side)
      local x1, z1 = x0 + l.pw / C.px, z0 + l.ph / C.px
      local a, b, c, d = { l.px, l.pz, x0, z0, l[1], 0, 0, 1 }, { l.px + l.pw, l.pz, x1, z0, l[1], 0, 0, 1 }, { l.px + l.pw, l.pz + l.ph, x1, z1, l[1], 0, 0, 1 }, { l.px, l.pz + l.ph, x0, z1, l[1], 0, 0, 1 }
      local to = q
      if n <= C.GRASS then to = nil elseif n <= C.FIXED then to = fix end
      if to then for _, w in ipairs({ a, b, c, a, c, d }) do to[#to + 1] = w end end
    end
    g.setCanvas(out); g.clear(0.8, 0.7, 0.55, 1); g.setShader(sh); g.setColor(1, 1, 1, 1); if #q > 0 then g.draw(own(g.newMesh(q, "triangles", "static"))) end
    g.setShader(M.grassShader); g.draw(own(g.newMesh(fix, "triangles", "static"))); g.setShader()
    for k, t in ipairs({ sand, turf }) do -- (with their rims, from the other side)
      local l = C.list[k]
      g.draw(t, own(g.newQuad(-M.PAD * n / (REP * C.px), -M.PAD * n / (REP * C.px), l.pw * n / (REP * C.px), l.ph * n / (REP * C.px), n, n)), l.px, l.pz, 0, REP * C.px / n, REP * C.px / n)
    end
    -- the small things, each cut to the blocks it lies on
    local b, P = {}, M.PAD
    for _, d in ipairs(bits) do
      local mg = 1.4
      local ca, sa, w, h = cos(d.a), sin(d.a), d.w + mg, d.h + mg
      local poly = {}
      for i, s in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do local x, z = s[1] * w, s[2] * h; poly[i] = { d.x + x * ca - z * sa, 0, d.z + x * sa + z * ca, 0, 0, 0, 0, 0, 0 } end
      local r = sqrt(w * w + h * h) + e
      for bx = floor((d.x - r) / M.B), floor((d.x + r) / M.B) do for bz = floor((d.z - r) / M.B), floor((d.z + r) / M.B) do
        local cell = C.at[bx .. "," .. bz]
        if cell then
          local l = C.list[cell]
          local c = clip(clip(clip(clip(poly, 1, l[2] - e, true), 1, l[2] + M.B + e, false), 3, l[3] - e, true), 3, l[3] + M.B + e, false)
          local V = {}
          for i, s in ipairs(c) do
            local x, z = s[1] - d.x, s[3] - d.z
            V[i] = { l.px + P + (s[1] - l[2]) * C.px, l.pz + P + (s[3] - l[3]) * C.px, 1, 1, 1, d.o, x * ca + z * sa, z * ca - x * sa, d.w, d.h, d.k, d.s, s[1], s[3] }
          end
          for i = 2, #V - 1 do b[#b + 1] = V[1]; b[#b + 1] = V[i]; b[#b + 1] = V[i + 1] end
        end
      end end
    end
    if #b > 0 then
      local m2 = own(g.newMesh({ { "VertexPosition", "float", 2 }, { "VertexColor", "float", 4 }, { "aL", "float", 4 }, { "aK", "float", 4 } }, b, "triangles", "static"))
      colours(M.bitShader); g.setShader(M.bitShader); g.setBlendMode("alpha"); g.draw(m2)
    end
    g.setShader(); g.setCanvas()
    lap("draw")
    local im, n, kind2 = require("src.colosseum.plus.ground.TexPack").pack(out)
    lap("pack")
    return im, n, kind2
  end)
  M.stats.laps = table.concat(T, ", ")
  g.pop()
  for i = #trash, 1, -1 do pcall(trash[i].release, trash[i]) end
  if not ok then error(res, 0) end
  return res, bytes, kind
end

-- ---- into the room ----------------------------------------------------------------------------------------------------------------
local function lowPreset() local ok, l = pcall(function() return require("src.colosseum.plus.road.RoadVista").low() end); return ok and l or false end
-- the ground's height under a small thing (nil: no land there)
function M.heightFn(def, oc)
  if def._relief then
    local PR = require("src.colosseum.plus.polish.PolishRelief")
    return function(x, z) if x < def.x0 or x > def.x1 or z < def.z0 or z > def.z1 then return nil end return PR.floorH(def._relief, x, z) end
  end
  local T = oc and oc._tops or {}
  return function(x, z)
    local h
    for _, t in ipairs(T) do if t.h > (h or 0) and require("src.colosseum.plus.ocean.OceanShape").inPoly(t.pts, x, z) then h = t.h end end
    return h
  end
end
-- pure but for the parts it reads: verts, cells, fields, bits, the parts left over
function M.build(f, def, oc, parts, low)
  local pt = def.paint
  local tops = not def._relief and oc and oc._tops or nil
  local pad = pt.rim and 80 or 32
  local box = { def.x0 - pad, def.z0 - 32, def.x1 + pad, def.z1 + pad }
  if tops then box = { 1e9, 1e9, -1e9, -1e9 }; for _, t in ipairs(tops) do for _, q in ipairs(t.pts) do box[1], box[2], box[3], box[4] = min(box[1], q[1] - 16), min(box[2], q[2] - 16), max(box[3], q[1] + 16), max(box[4], q[2] + 16) end end end
  local F = M.fields(pt, box, tops, tops and oc._grid)
  local bits = M.bits(pt)
  local C = M.cells()
  C.on, C.green = M.blocks(F, bits, box); C.none, C.turf = {}, setmetatable({}, { __index = function() return true end })
  local v = { uv = {} }
  local under = tops and { uv = {} } or v -- (what lies under a lake's water, bed and slopes: a part of its own, without the tops' depth rank)
  local rest = {}
  local FT; pcall(function() local S = f and require("src.colosseum.plus.hm.HmDress").resolve(f, def.dress.floor); FT = S and S.tex end)
  if tops then
    for i, t in ipairs(tops) do
      local y, on, green = t.h + 0.05 + i * 0.002, C.on, C.green
      if t.h >= (pt.plainOver or 1e9) then C.on, C.green = C.none, C.none end
      GP().strips({ t.pts }, 16, function(a0, b0, za, a1, b1, zb)
        local P = { { a0, y, za }, { b0, y, za }, { b1, y, zb }, { a1, y, zb } }
        for _, q in ipairs(P) do q[4], q[5], q[6], q[7], q[8], q[9] = 255, 255, 255, 0, 1, 0 end
        -- (counter-clockwise from above)
        if t.h >= (pt.deckOver or 1e9) then M.boards(v, C, { P[1], P[4], P[3], P[2] }) else M.lay(v, C, { P[1], P[4], P[3], P[2] }) end
      end)
      if pt.turf and t.h >= pt.turf and t.h < (pt.plainOver or 1e9) then C.on, C.green = C.none, C.turf end -- (the lip in plain turf: the picture turns to sand past the edge)
      for _, L in ipairs(oc._lips or {}) do if L.ti == i then -- grasslip1: the turf rolls over the cliff's edge onto the rock (ground/TurfLip)
        require("src.colosseum.plus.ground.TurfLip").lip(L.run, y, t.h, L.rec, function(a, b, c, d) local put3 = t.h >= (pt.deckOver or 1e9) and M.boards or M.lay; put3(v, C, { a, b, c }); put3(v, C, { a, c, d }) end)
      end end
      C.on, C.green = on, green
    end
  end
  for _, p in ipairs(parts) do
    local s = tostring(p.surface or "")
    local w = p.verts or {}
    if s == "floor" then
      if tops then M.lay(under, C, { { def.x0, 0, def.z0, 235, 235, 235, 0, 1, 0 }, { def.x0, 0, def.z1, 235, 235, 235, 0, 1, 0 }, { def.x1, 0, def.z1, 235, 235, 235, 0, 1, 0 }, { def.x1, 0, def.z0, 235, 235, 235, 0, 1, 0 } }, "bed")
      else M.take(v, C, w, "ground", 1.12) end
    elseif s == "ocean_tops" or s == "ocean_tops_rock" then if not tops then rest[#rest + 1] = p end
    elseif s == "ocean_shore" then M.take(under, C, w, "shore", 1.08)
    elseif s == "ocean_rock" and not p.tall and FT and p.tex == FT and #w > 0 then -- (an isle's low sandy steps: the new sand, their own light and wet foot)
      local t = oc and oc.shape and oc.shape.ledge and oc.shape.ledge.tint or { 226, 226, 226 }
      M.take(under, C, w, "shore", 250 / t[1], 250 / t[2], 250 / t[3])
    elseif s == "relief_plaza" then M.take(v, C, w, "ground", 1.1)
    elseif s == "relief_curb" then M.take(v, C, w, pt.wood and "wood" or "rock", 1.25)
    elseif s == "plate" then if tops then M.take(v, C, w, "ground", 1.15) end -- (a relief room's plates are its old boards: painted now)
    elseif s == "wall" and tops then M.take(v, C, w, "rock", 0.95)
    elseif (s == "wall" or s == "trim") and pt.rim then -- (the low rim wall round a relief: M.rim's beach instead)
    elseif s:find("^polish_") and (s == "polish_sand" or s == "polish_grass" or s == "polish_gravel") then -- the old soft patches
    else rest[#rest + 1] = p end
  end
  if pt.rim and def._relief then M.rim(v, C, def, M.heightFn(def, oc)) end
  M.small(v, C, pt, M.heightFn(def, oc), low)
  return v, C, F, bits, rest, tops and under or nil
end

function M.extend(f, def, parts)
  local pr = f and f.rec and f.rec.plusRoom
  local tc = f and f.texCache
  if not (M.ON and pr and tc and tc.images and def.paint) then return parts end
  local pt, oc = def.paint, pr.ocean
  local t0 = love.timer.getTime()
  local ok, err = pcall(function()
    local low = lowPreset()
    local v, C, F, bits, rest, under = M.build(f, def, oc, parts, low)
    local t1 = love.timer.getTime()
    local packed = require("src.colosseum.plus.ground.TexPack").kind() ~= "RGBA"
    local px = low and 2.5 or packed and (pt.px or 5) or 3.5
    M.pack(C, px, min(low and (packed and 2560 or 2048) or packed and 4096 or 2560, love.graphics.getSystemLimits().texturesize))
    M.setUv(v, C); if under then M.setUv(under, C) end
    local name = love.data.encode("string", "hex", love.data.hash("md5", ("shorepaint|%s|%dx%d|%d"):format(tostring(f.rec.name), C.w, C.h, #bits)))
    local im = tc.images[name]
    if not im or M.fresh then
      local bytes, kind
      im, bytes, kind = M.bake(C, F, pt, bits)
      im:setFilter("linear", "linear"); pcall(im.setMipmapFilter, im, "linear"); im:setWrap("clamp", "clamp")
      pcall(function() require("src.colosseum.render.gfx.Gfx").filterImage(im) end)
      tc.images[name] = im
      tc.bytes = (tc.bytes or 0) + bytes
      M.stats.bakes, M.stats.bytes, M.stats.kind = M.stats.bakes + 1, bytes, kind
    end
    rest = GP().merge(rest)
    -- (the tiers' old tops lay a few depth steps nearer than they are, zfight/ZBias: without that a lake a hand below the land shows over it far away)
    local rank
    for _, p in ipairs(parts) do if p.surface == "ocean_tops" and p.zRank and p.zRank > (rank or 0) then rank = p.zRank end end
    table.insert(rest, 1, { verts = v, tex = name, surface = "floor", painted = true, zRank = rank })
    if under then table.insert(rest, 1, { verts = under, tex = name, surface = "floor", painted = true }) end
    M.last = { w = C.w, h = C.h, own = #C.list - C.FIXED, tris = (#v + (under and #under or 0)) / 36, px = C.px, cpu = (t1 - t0) * 1000, ms = (love.timer.getTime() - t0) * 1000, bits = #bits, was = #parts, now = #rest }
    parts = rest
  end)
  if not ok then M.stats.fails = M.stats.fails + 1; M.lastError = tostring(err) end
  pcall(function() local l = M.last or {}; require("src.core.Logger").info("shorepaint: %s %s %dx%d %s %.1f MB own %d tris %d bits %d %.2f px/u cpu %.0f ms all %.0f ms parts %d > %d (%s) %s", tostring(f.rec.name), ok and "ok" or ("FAILED " .. tostring(err)),
    l.w or 0, l.h or 0, tostring(M.stats.kind), (M.stats.bytes or 0) / 1048576, l.own or 0, l.tris or 0, l.bits or 0, l.px or 0, l.cpu or 0, l.ms or 0, l.was or 0, l.now or 0, tostring(M.stats.laps), tostring(require("src.colosseum.plus.ground.TexPack").lastError)) end)
  return parts
end

return M
