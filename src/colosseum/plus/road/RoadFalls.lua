-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 7: WATERFALLS (user 2026-12-16: "add more WATER and WATERFALLS to the roads - less in
-- the desert areas but more in the GRASSY areas: LAKES, RIVERS, WATERFALLS").
--
-- A segment's `falls` (road units: x across, z along the road from end a):
--   { id, x, z (the LIP's centre), f (degrees: the way the water falls out, 0 = +z, 90 = +x), w (sheet width, u),
--     h (the drop, u), level (the plunge pool's water height; needed when an `out` stream leaves it), top (u of the
--     stream running to the lip over the cliff top), pool = { r, depth, flat, wild, rate } (the plunge pool: a road/RoadRiver
--     pool, SURF-able when it has a table), out = { pts, width, level, depth, fords, rapids, surf } (the stream leaving the
--     pool: a road/RoadRiver river, its first point is the pool's centre), cliff = { w, back } (the escarpment's half
--     width and depth), trickle = true (a thin dry-wash seep: no mist, a quiet sound), foot = { { s, len } } (footbridges
--     of the disc's own log bridge over the out stream at s u downstream) }
-- What it makes:
--   * TERRAIN (pure: the worker thread runs it): `expand` adds the plunge pool and the out stream to the segment's water
--     before road/RoadRiver prepares it; `apply` raises a HORSESHOE ESCARPMENT behind the lip (a plateau at the pool level +
--     h, a sheer face over the pool, the sides coming forward around it, easing down behind and beside), a notch the top
--     stream runs in, ROCK on the face (whatever biome); kept off the road, the plunge pool and the stops;
--   * the FALLING SHEET: a curved ribbon leaving the lip and dropping in a parabola into the pool, wearing the disc's own
--     stream water (Agate's material 12 by reference, plus/water/DiscWater: its two layers and .cman tracks, played faster,
--     the texture turned so the tracks' drift runs DOWN the sheet), the top stream as a flat ribbon of it to the lip;
--   * FX (original): white falling STREAKS over the sheet (a scrolling noise, brighter at the foot), a FOAM ring on the pool
--     where the water lands, SPRAY droplets thrown out of the impact, MIST puffs rising and drifting, all lit by the clock;
--   * SOUND: the disc's fountain ambient loop (Phenac's 105 0x2C, ColosseumAudio by id) by distance to the nearest fall;
--   * DECOR: library rocks / ferns at the lip and the pool rim, the disc's log bridge (agate.bridge_rail) as footbridges.
-- LOW / phones: fewer particles, no mist beyond 1,400 u.

local M = {}
M.OFF = false
M.stats = { falls = 0, sheets = 0, puffs = 0, spray = 0, sound = 0, soundVol = 0, decor = 0, bridges = 0, drawMs = 0, built = 0 }
local sqrt, sin, cos, floor, min, max, abs = math.sqrt, math.sin, math.cos, math.floor, math.min, math.max, math.abs

M.FACE = 24            -- u from the lip to the foot of the face (sheer)
M.SIDE_K = 0.55        -- the horseshoe: the face comes forward b^2 / cw * SIDE_K at the sides
M.PLANK = 7.6           -- roadkit1: the log bridge's walking surface over its foot (u at scale 1)
M.OUT_K = 2.0          -- the sheet's outward throw: a = 6 + OUT_K * sqrt(drop)
M.ROAD_KEEP = 520      -- no escarpment closer than this to the road centre (eased from ROAD_KEEP - 360)
M.SOUND_ID = 0x2C      -- the disc's fountain ambient loop (Phenac, native 105: FieldSound15 / PROGRESS round 15)
M.SOUND_NEAR = 1600    -- heard within (u)
M.FX_NEAR = 3200       -- particles stepped / drawn within (LOW: 1,800)
M.GORGE_LEN = 900      -- u the gorge runs out of the plunge pool (toward the road)
-- falls1 (user 2026-12-24: "at the top of waterfalls ensure there's a pool of water there and that it blends seamlessly
-- with the waterfalls"): every fall gets a SOURCE POOL on its plateau (a lobed road/RoadRiver pool, `srcOf`, so the
-- water rules / cover / placement exclusions treat it as water), its shore a few u behind the lip, a short neck (the old
-- notch) running out of it over the lip. The pool + neck are ONE flat mesh of the top stream's disc water at the sheet's
-- own start height (no step), and across the last FADE u before the brink the pool fades out while the sheet fades in
-- over the same two rows (complementary weights, both translucent without depth writes: no seam, no z-fight); a broken
-- white band of foam on the sheet's first tenth. FALLS1OFF=1 = the round-8 falls exactly.
M.SRC = os.getenv("FALLS1OFF") ~= "1" -- falls1
M.SRC_GAP = 30         -- falls1: u from the source pool's front shore to the lip (the neck)
M.SRC_FADE = 22        -- falls1: u before the lip over which the pool water hands over to the sheet
M.SRC_BAND = 28        -- falls1: u of bank from the shore up to the plateau
M.SRC_RIM = 5          -- falls1: the low natural mound round the pool (u above the plateau; not across the neck)
M.SRC3 = os.getenv("FALLS3OFF") ~= "1" -- falls3: a fall's `srcLevel` (no `level`) gives it the source pool; FALLS3OFF = as before

local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end

-- ---- pure: a fall record prepared ------------------------------------------------------------------------------
function M.prep(d)
  local a = math.rad(tonumber(d.f) or 0)
  local fx, fz = sin(a), cos(a)
  local w = tonumber(d.w) or 80
  local h = tonumber(d.h) or 150
  local pool = type(d.pool) == "table" and d.pool or {}
  local pr = tonumber(pool.r) or max(70, w * 0.75 + 34)
  local cl = type(d.cliff) == "table" and d.cliff or {}
  local cw = tonumber(cl.w) or max(pr * 1.7, w + 170)
  local s3 = M.SRC3 and tonumber(d.srcLevel) or nil -- falls3: a fall with no `level` (sea_s1's Hollowmere fall) given its pool's level -> its source pool; cliff.src3 = the plateau's depth then
  local F = { def = d, id = d.id or "fall", x = tonumber(d.x) or 0, z = tonumber(d.z) or 0, fx = fx, fz = fz, rx = fz, rz = -fx,
    w = w, h = h, pr = pr, cw = cw, back = (s3 and tonumber(cl.src3)) or tonumber(cl.back) or 380, top = tonumber(d.top) or 240, trickle = d.trickle and true or false } -- falls3: cliff.src3
  -- the pool's centre along `out`: the sheet's foot inside it, its near edge at the lip at the earliest
  F.face = d.ledge and 6 or F.trickle and 12 or M.FACE
  F.outK = M.OUT_K
  local ledge = tonumber(d.ledge) -- roadkit1: u of dry ground BEHIND the sheet (a way in: road/RoadMore1 mouths `fall = <id>`): the water leaps out over it, the pool begins past it
  if ledge then F.ledge = ledge; F.outK = max(F.outK, (F.face + ledge + 4) / sqrt(h) / (F.trickle and 0.55 or 1)) end
  local footA = 6 + F.outK * sqrt(h) * (F.trickle and 0.55 or 1)
  local c = max(footA + pr * 0.3, pr + F.face * 0.5)
  if ledge then c = max(c, pr + F.face + ledge) end -- roadkit1
  F.pc = { F.x + fx * c, F.z + fz * c }
  F.level = tonumber(d.level) or s3 -- falls3
  if M.SRC and F.level then F.src = M.srcPool(F); F.top = M.SRC_GAP + 24 end -- falls1: the source pool; the notch now runs from it to the lip
  return F
end

-- falls1: the source pool on the plateau (road units): a lobed shore from the fall's id (stable), its front shore
-- SRC_GAP u behind the lip, the water at the sheet's start height S (the pool's RoadRiver level 0.4 under it)
function M.srcPool(F)
  local hsh = 0
  for i = 1, #F.id do hsh = (hsh * 31 + F.id:byte(i)) % 1000003 end
  local function rnd(k) return ((hsh * (k * 7919 + 13)) % 997) / 997 end
  local r = F.trickle and max(40, F.w * 0.9 + 16) or max(64, F.w * 0.62 + 34)
  local lobes = { { 2, 0.07 + 0.05 * rnd(1), rnd(2) * 6.283 }, { 3, 0.05 + 0.04 * rnd(3), rnd(4) * 6.283 }, { 5, 0.025 + 0.02 * rnd(5), rnd(6) * 6.283 } }
  local p = { r = r, lobes = lobes }
  local RR = require("src.colosseum.plus.road.RoadRiver")
  local kF = RR.shoreK(p, F.fx, F.fz)
  local kmax = 1
  for i = 0, 35 do local th = i / 36 * 6.2832; kmax = max(kmax, RR.shoreK(p, sin(th), cos(th))) end
  local cA = -(M.SRC_GAP + r * kF)
  local x, z = M.toRoad(F, cA, 0)
  local topY = F.level + F.h
  local S = topY - 2.5
  return { x = x, z = z, r = r, lobes = lobes, cA = cA, kmax = kmax, S = S, level = S - 0.4, depth = F.trickle and 6 or 12,
    band = F.trickle and 18 or M.SRC_BAND, rim = F.trickle and 2 or M.SRC_RIM }
end
-- falls1: the land target near the source pool (nil: not near it): the basin, the bank up to `base` (the plateau or the
-- notch), a low mound round it except across the neck
function M.srcTarget(F, x, z, base, ab, a)
  local p = F.src
  local RR = require("src.colosseum.plus.road.RoadRiver")
  local dp = RR.poolD(p, x, z)
  local band = p.band
  if dp >= p.r + band * 3 then return nil end
  local neck = sstep(F.w * 0.5 + 34, F.w * 0.5 + 10, ab) * sstep(p.cA, p.cA + 30, a)
  local T
  if dp < p.r then T = p.level - p.depth * (1 - (dp / p.r) ^ 2)
  else
    local mound = p.rim * sstep(p.r, p.r + band, dp) * sstep(p.r + band * 3, p.r + band * 1.3, dp) * (1 - neck)
    T = p.level + (base + mound - p.level) * sstep(p.r, p.r + band, dp)
  end
  -- toward the outlet the pool's floor runs on into the notch's floor (no shallow sill at the shore)
  if neck > 0 and base < T then T = T + (base - T) * neck end
  return T, dp < p.r and 1 or sstep(p.r + band * 3, p.r + band, dp)
end

-- a road point in the fall's own frame: a (out from the lip), b (across)
function M.loc(F, x, z)
  local dx, dz = x - F.x, z - F.z
  return dx * F.fx + dz * F.fz, dx * F.rx + dz * F.rz
end
function M.toRoad(F, a, b) return F.x + F.fx * a + F.rx * b, F.z + F.fz * a + F.rz * b end

-- the segment def with each fall's plunge pool and out stream added (a copy; the worker gets it already expanded)
function M.expand(def)
  local c = {}
  for k, v in pairs(def) do c[k] = v end
  c.falls7Expanded = true -- (no leading _: RoadWorker.serialize keeps it, the worker does not expand again)
  local pools, rivers = {}, {}
  for _, p in ipairs(def.pools or {}) do pools[#pools + 1] = p end
  for _, r in ipairs(def.rivers or {}) do rivers[#rivers + 1] = r end
  for _, d in ipairs(def.falls or {}) do
    local F = M.prep(d)
    local pool = type(d.pool) == "table" and d.pool or {}
    pools[#pools + 1] = { id = F.id .. "_pool", x = F.pc[1], z = F.pc[2], r = F.pr, depth = tonumber(pool.depth) or 14,
      flat = tonumber(pool.flat) or 110, green = pool.green or 60, level = F.level, wild = pool.wild, rate = pool.rate, fall = F.id }
    if F.src then local q = F.src; pools[#pools + 1] = { id = F.id .. "_src", x = q.x, z = q.z, r = q.r, depth = q.depth, flat = 0, green = F.trickle and 6 or 26, level = q.level, lobes = q.lobes, fall = F.id, srcOf = F.id } end -- falls1: the source pool (water rules; drawn by this module, not RoadRiver)
    local o = d.out
    if type(o) == "table" and type(o.pts) == "table" and #o.pts > 0 and F.level then
      local pts = { { F.pc[1], F.pc[2] } }
      for _, p in ipairs(o.pts) do pts[#pts + 1] = p end
      local levels -- (per control point: the pool's level, then the stream's own, following the land down)
      if type(o.levels) == "table" and #o.levels == #o.pts then levels = { F.level }; for _, l in ipairs(o.levels) do levels[#levels + 1] = l end end
      local endL = levels and levels[#levels] or tonumber(o.level) or (F.level - 30)
      rivers[#rivers + 1] = { id = F.id .. "_run", water = "river", width = tonumber(o.width) or 56, bank = tonumber(o.bank) or 40,
        valley = tonumber(o.valley) or 200, depth = tonumber(o.depth) or 14, level = { F.level, endL }, levels = levels,
        pts = pts, fords = o.fords, rapids = o.rapids, surf = o.surf, foot = o.foot, fall = F.id }
      -- a pond where the stream ends (it sinks into a reedy pond)
      if type(o.sink) == "table" then
        local last = o.pts[#o.pts]
        pools[#pools + 1] = { id = F.id .. "_sink", x = last[1], z = last[2], r = tonumber(o.sink.r) or 90, depth = tonumber(o.sink.depth) or 12,
          flat = tonumber(o.sink.flat) or 130, level = endL, wild = o.sink.wild, rate = o.sink.rate, fall = F.id }
      end
    end
  end
  c.pools, c.rivers = pools, rivers
  return c
end

-- ---- pure: the escarpment on the segment's height / kind functions ----------------------------------------------
function M.apply(s, def, T)
  local W = s.water
  local list = {}
  for _, d in ipairs(def.falls or {}) do
    local F = M.prep(d)
    for _, pl in ipairs(W and W.pools or {}) do if pl.id == F.id .. "_pool" then F.pool = pl; F.level = pl.level end end
    F.level = F.level or 0
    F.topY = F.level + F.h
    list[#list + 1] = F
  end
  s.falls = list
  if #list == 0 then return s end
  local stops = def.stops or {}
  local baseH, baseK = s.heightL, s.kindL
  -- the escarpment's weight at a road point (0 none .. 1 full), its face coordinate aa and across b
  local function weight(F, x, z)
    local a, b = M.loc(F, x, z)
    local ab = abs(b)
    if ab > F.cw + 320 or a > F.cw + 60 or a < -(F.back + 420) then return 0 end
    local aa = a - M.SIDE_K * b * b / F.cw
    local m = sstep(F.face, 0, aa) * sstep(F.cw + 300, F.cw, ab) * sstep(-(F.back + 400), -F.back, a)
    if m <= 0 then return 0 end
    m = m * sstep(M.ROAD_KEEP - 360, M.ROAD_KEEP, abs(x - s.roadX(z)))
    if F.pool then
      local dp = sqrt((x - F.pool.x) ^ 2 + (z - F.pool.z) ^ 2)
      m = m * sstep(F.pr - 6, F.pr + 8, dp)
    end
    for _, st in ipairs(stops) do
      local d = sqrt((x - st.x) ^ 2 + (z - st.z) ^ 2)
      local r = st.r or 200
      if d < r + 300 then m = m * sstep(r, r + 300, d) end
    end
    return m, aa, ab, a, b
  end
  local function cliff(F, x, z, h)
    local m, aa, ab, a = weight(F, x, z)
    if m <= 0 then return h, 0 end
    local target = F.topY
    -- the top stream's notch (the lip channel)
    local half = F.w * 0.5
    if ab < half + 18 and a < 8 and a > -(F.top + 40) then target = target - 7 * sstep(half + 18, half, ab) * sstep(-(F.top + 40), -F.top, a) end
    if F.src then local T, lw = M.srcTarget(F, x, z, target, ab, a); if T then local dh = T - h; if dh < 0 then dh = dh * lw end; return h + dh * m, m, aa, ab, a end end -- falls1: the source pool's basin / bank / rim
    return h + max(0, target - h) * m, m, aa, ab, a
  end
  -- the GORGE: the water has cut a valley out of the pool toward its `out` side, widening and climbing gently - the fall
  -- is seen from the road, no hill in front of it (lowers the land only; never on / beside the road, in the stops)
  local function gorge(F, x, z, h)
    local a, b = M.loc(F, x, z)
    local cA = (F.pc[1] - F.x) * F.fx + (F.pc[2] - F.z) * F.fz
    local va = a - cA
    if va < 0 or va > M.GORGE_LEN then return h end
    local half = F.pr + 50 + va * 0.32
    local ab = abs(b)
    if ab > half + 160 then return h end
    local w = sstep(half + 160, half, ab) * sstep(M.GORGE_LEN, M.GORGE_LEN * 0.55, va)
    if w <= 0 then return h end
    w = w * sstep((s.roadHalf or 56) + 120, (s.roadHalf or 56) + 420, abs(x - s.roadX(z)))
    for _, st in ipairs(stops) do
      local d = sqrt((x - st.x) ^ 2 + (z - st.z) ^ 2)
      local r = st.r or 200
      if d < r + 300 then w = w * sstep(r, r + 300, d) end
    end
    if w <= 0 then return h end
    local target = F.level + 4 + va * 0.05
    if target >= h then return h end
    return h + (target - h) * w
  end
  function s.heightL(x, z)
    local h = baseH(x, z)
    for _, F in ipairs(list) do h = gorge(F, x, z, cliff(F, x, z, h)) end
    return h
  end
  function s.kindL(x, z, noRoad)
    local k = baseK(x, z, noRoad)
    if k == T.KIND.road or k == T.KIND.water then return k end
    for _, F in ipairs(list) do
      local _, m, aa, ab, a = cliff(F, x, z, 0)
      if m and m > 0.08 then
        if ab < F.w * 0.5 + 6 and a and a < 4 and a > -F.top then return T.KIND.shallow end -- the wet lip channel
        if aa and aa > -8 and aa < F.face + 8 then return T.KIND.rock end                  -- the face
        if m < 0.9 and m > 0.15 then return T.KIND.rock end                                  -- the escarpment's flanks
      end
    end
    return k
  end
  s.fallAt = function(x, z) -- (tests) the fall whose escarpment covers a road point, its weight
    for _, F in ipairs(list) do local m = weight(F, x, z); if m > 0 then return F, m end end
    return nil
  end
  return s
end

-- ---- pure: the sheet's geometry (road units + heights) -----------------------------------------------------------
M.SHEET_ROWS, M.SHEET_COLS = 18, 8
-- rows of { a, y } from the lip (t = 0) to the pool (t = 1): a parabola thrown out and down
function M.sheetProfile(F)
  local rows = {}
  local drop = F.topY - 2.5 - (F.level + 0.6)
  local face = F.face or M.FACE
  for i = 0, M.SHEET_ROWS do
    local t = i / M.SHEET_ROWS
    local tt = t * t * 0.35 + t * 0.65 -- slower at the lip, faster below
    local y = F.topY - 2.5 - drop * tt
    local a = 6 + (F.outK or M.OUT_K) * sqrt(max(0, tt * drop)) * (F.trickle and 0.55 or 1)
    -- never into the face: where the rock stands at this height (the escarpment's smoothstep, inverted) + a margin
    local q = (y - F.level) / max(1, F.topY - F.level)
    if q > 0 and q < 1 then
      local lo, hi = 0, face
      for _ = 1, 14 do local mid = (lo + hi) / 2; if sstep(face, 0, mid) > q then lo = mid else hi = mid end end
      a = max(a, lo + 5)
    end
    rows[#rows + 1] = { a = a, y = y, t = t }
  end
  -- a short flat run over the lip so the sheet leaves the channel
  if F.src then -- falls1: the sheet fades in (0 -> 1) over the pool's last SRC_FADE u, at the pool's own height
    table.insert(rows, 1, { a = 0, y = F.topY - 2.5, t = -0.02, fade = 1 })
    table.insert(rows, 1, { a = -M.SRC_FADE, y = F.topY - 2.5, t = -0.1, fade = 0 })
    return rows, drop
  end
  table.insert(rows, 1, { a = -10, y = F.topY - 2.5, t = -0.05 })
  return rows, drop
end

-- ---- meshes (main thread) -----------------------------------------------------------------------------------------
local function putV(v, x, y, z, u, w, c)
  local i = #v
  v[i + 1], v[i + 2], v[i + 3] = x, y, z
  v[i + 4], v[i + 5] = u, w
  v[i + 6], v[i + 7], v[i + 8], v[i + 9] = c[1], c[2], c[3], c[4] or 255
  v[i + 10], v[i + 11], v[i + 12] = 0, 1, 0
end
-- the disc stream's tracks drift the texture by (-3, -4) a loop (Agate M3_out material 12): the pattern moves along
-- (+0.6, +0.8) in UV space - a sheet's "down" is mapped onto that diagonal so its flow runs down the fall
M.FLOW_U, M.FLOW_V = 0.6, 0.8
function M.sheetVerts(seg, F, tile)
  local fr = seg.frame
  local rows = M.sheetProfile(F)
  local v, body = {}, {}
  local half = F.w * 0.5
  local cols = M.SHEET_COLS
  -- arc length down the sheet (u) per row
  local arc = { 0 }
  for i = 2, #rows do arc[i] = arc[i - 1] + sqrt((rows[i].a - rows[i - 1].a) ^ 2 + (rows[i].y - rows[i - 1].y) ^ 2) end
  local function P(i, j)
    local r = rows[i]
    local bt = (j / cols) * 2 - 1
    -- the sheet narrows a touch and bows out in the middle as it falls
    local b = bt * half * (1 - 0.12 * max(0, r.t))
    local a = r.a + (1 - bt * bt) * 3 * max(0, r.t)
    local lx, lz = M.toRoad(F, a, b)
    local wx, wz = fr:toWorld(lx, lz)
    local pd, pa = arc[i], b
    local u = (M.FLOW_U * pd + M.FLOW_V * pa) / tile
    local w = (M.FLOW_V * pd - M.FLOW_U * pa) / tile
    return wx, r.y, wz, u, w, r.t
  end
  local white = { 255, 255, 255, 255 }
  local function fadeC(i) local k = rows[i].fade; if not k or k >= 1 then return white, 1 end; local q = floor(255 * k + 0.5); return { q, q, q, q }, k end -- falls1: the sheet's fade-in rows
  for i = 1, #rows - 1 do
    local wA, kA = fadeC(i); local wC, kC = fadeC(i + 1) -- falls1
    for j = 0, cols - 1 do
      local ax, ay, az, au, aw, at = P(i, j)
      local bx, by, bz, bu, bw = P(i, j + 1)
      local cx, cy, cz, cu, cw2, ct = P(i + 1, j)
      local dx, dy, dz, du, dw = P(i + 1, j + 1)
      putV(v, ax, ay, az, au, aw, wA); putV(v, cx, cy, cz, cu, cw2, wC); putV(v, bx, by, bz, bu, bw, wA)
      putV(v, bx, by, bz, bu, bw, wA); putV(v, cx, cy, cz, cu, cw2, wC); putV(v, dx, dy, dz, du, dw, wC)
      -- the body under the disc water: pale blue-white, more opaque toward the foot (the water thickens with air)
      local ka = floor((70 + 90 * max(0, at)) * kA); local kc = floor((70 + 90 * max(0, ct)) * kC)
      local c1, c2 = { 196, 222, 232, ka }, { 214, 232, 240, kc }
      putV(body, ax, ay, az, 0, 0, c1); putV(body, cx, cy, cz, 0, 0, c2); putV(body, bx, by, bz, 0, 0, c1)
      putV(body, bx, by, bz, 0, 0, c1); putV(body, cx, cy, cz, 0, 0, c2); putV(body, dx, dy, dz, 0, 0, c2)
    end
  end
  return v, body, rows
end
-- the top stream: a flat ribbon in the notch from `top` u back to the lip
function M.channelVerts(seg, F, tile)
  local fr = seg.frame
  local v = {}
  local white = { 255, 255, 255, 255 }
  local half = F.w * 0.5 + 4
  local y = F.topY - 3
  local n = max(2, math.ceil(F.top / 40))
  for i = 0, n - 1 do
    local a0 = -F.top + F.top * i / n
    local a1 = -F.top + F.top * (i + 1) / n
    if i == n - 1 then a1 = -4 end
    local p = {}
    for k, ab in ipairs({ { a0, -half }, { a0, half }, { a1, -half }, { a1, half } }) do
      local lx, lz = M.toRoad(F, ab[1], ab[2])
      local wx, wz = fr:toWorld(lx, lz)
      p[k] = { wx, wz, (M.FLOW_U * ab[1] + M.FLOW_V * ab[2]) / tile, (M.FLOW_V * ab[1] - M.FLOW_U * ab[2]) / tile }
    end
    putV(v, p[1][1], y, p[1][2], p[1][3], p[1][4], white); putV(v, p[3][1], y, p[3][2], p[3][3], p[3][4], white); putV(v, p[2][1], y, p[2][2], p[2][3], p[2][4], white)
    putV(v, p[2][1], y, p[2][2], p[2][3], p[2][4], white); putV(v, p[3][1], y, p[3][2], p[3][3], p[3][4], white); putV(v, p[4][1], y, p[4][2], p[4][3], p[4][4], white)
  end
  return v
end

-- falls1: the source pool + its neck to the lip as ONE flat mesh (the top stream's water, UVs in the fall's frame as the
-- old channel: the drift runs toward the lip), at the sheet's start height; it reaches past the lobed shore under the bank
-- and fades out (vertex colour, the additive water scales with it) across the last SRC_FADE u while the sheet fades in
function M.srcVerts(seg, F, tile)
  local fr = seg.frame
  local p = F.src
  local v = {}
  local Rm = p.r * p.kmax + 10
  local chHalf = F.w * 0.5 + 14
  local y = p.S
  local aBack = p.cA - Rm + 0.5
  local list = {}
  local nb = max(4, math.ceil((-M.SRC_FADE - aBack) / 12))
  for i = 0, nb do list[#list + 1] = aBack + (-M.SRC_FADE - aBack) * i / nb end
  list[#list + 1] = 0
  local function hw(a)
    local c = sqrt(max(0, Rm * Rm - (a - p.cA) ^ 2))
    if a >= p.cA then c = max(c, chHalf) end
    return c
  end
  local cols = 14
  local function row(a)
    local k = a >= 0 and 0 or (a <= -M.SRC_FADE and 1 or -a / M.SRC_FADE)
    local q = floor(255 * k + 0.5)
    local c = { q, q, q, q }
    local h = hw(a)
    local out = {}
    for j = 0, cols do
      local b = (j / cols * 2 - 1) * h
      local lx, lz = M.toRoad(F, a, b)
      local wx, wz = fr:toWorld(lx, lz)
      out[j] = { wx, wz, (M.FLOW_U * a + M.FLOW_V * b) / tile, (M.FLOW_V * a - M.FLOW_U * b) / tile, c }
    end
    return out
  end
  local prev = row(list[1])
  for i = 2, #list do
    local cur = row(list[i])
    for j = 0, cols - 1 do
      local A, B, C, D = prev[j], prev[j + 1], cur[j], cur[j + 1]
      putV(v, A[1], y, A[2], A[3], A[4], A[5]); putV(v, C[1], y, C[2], C[3], C[4], C[5]); putV(v, B[1], y, B[2], B[3], B[4], B[5])
      putV(v, B[1], y, B[2], B[3], B[4], B[5]); putV(v, C[1], y, C[2], C[3], C[4], C[5]); putV(v, D[1], y, D[2], D[3], D[4], D[5])
    end
    prev = cur
  end
  return v
end

-- the falls' water meshes into RoadRiver.meshes' `out.waters` (released with the road's other water)
M.SHEET_SPEC = { room = "M3_out", mat = 12, tile = 34, rate = 4.2 }  -- Agate's stream, by reference, played faster
M.TOP_SPEC = { room = "M3_out", mat = 12, tile = 48, rate = 2.2 }
function M.meshes(f, seg, out)
  if M.OFF or not seg.falls or #seg.falls == 0 then return 0 end
  local DW = require("src.colosseum.plus.water.DiscWater")
  local n = 0
  local sheets, bodies, tops = {}, {}, {}
  for _, F in ipairs(seg.falls) do
    local v, body = M.sheetVerts(seg, F, M.SHEET_SPEC.tile)
    for _, x in ipairs(v) do sheets[#sheets + 1] = x end
    for _, x in ipairs(body) do bodies[#bodies + 1] = x end
    for _, x in ipairs(F.src and M.srcVerts(seg, F, M.TOP_SPEC.tile) or M.channelVerts(seg, F, M.TOP_SPEC.tile)) do tops[#tops + 1] = x end -- falls1: the source pool + neck
  end
  out.waters = out.waters or {}
  -- the sheets: the pale body (alpha), the disc's water over it (additive, its own clock); one build for all falls
  local cm, why = DW.build(f, { { verts = bodies, translucent = true }, { verts = sheets, water = M.SHEET_SPEC } })
  if cm then out.waters[#out.waters + 1] = cm; out.falls = cm; n = n + 1 else out.fallsWhy = why end
  local cm2 = #tops > 0 and DW.build(f, { { verts = tops, water = M.TOP_SPEC } }) or nil
  if cm2 then out.waters[#out.waters + 1] = cm2; n = n + 1 end
  M.stats.sheets = n
  return n
end

-- ---- decor + fx state (main thread) -------------------------------------------------------------------------------
-- library pieces by reference: rocks at the lip and around the pool, ferns / reeds in green legs
M.ROCKS = { "desert.boulder_b", "desert.boulder_c", "desert.boulder_d", "desert.boulder_e" }
M.GREEN = { "mt_battle.fern_cluster_a", "mt_battle.fern_cluster_b", "mt_battle.bush_a", "original.reeds" }
function M.decorSpots(seg, F)
  local out = {}
  local green = not F.trickle
  local half = F.w * 0.5
  -- the lip: a rock either side of the notch
  out[#out + 1] = { M.ROCKS[1 + (#F.id % 4)], -14, -(half + 26), 1.0 + F.h / 400 }
  out[#out + 1] = { M.ROCKS[1 + ((#F.id + 2) % 4)], -18, half + 28, 0.9 + F.h / 450 }
  -- the pool rim: boulders and greens round the far side (not in front: the view from the road stays open)
  local k = 0
  for _, ang in ipairs({ -100, -70, 70, 100, -125, 125 }) do
    k = k + 1
    local ra = math.rad(ang)
    local pcA = (F.pc[1] - F.x) * F.fx + (F.pc[2] - F.z) * F.fz
    local a = pcA + cos(ra) * (F.pr + 16)
    local b = sin(ra) * (F.pr + 16)
    local piece = (green and k > 2) and M.GREEN[1 + (k % #M.GREEN)] or M.ROCKS[1 + (k % #M.ROCKS)]
    out[#out + 1] = { piece, a, b, (green and k > 2) and 1.2 or 0.9 }
  end
  if F.src then -- falls1: the source pool's rim - boulders and greens round it, the front (the neck to the lip) left open
    local p = F.src
    local RR = require("src.colosseum.plus.road.RoadRiver")
    local n = 0
    for _, deg in ipairs({ 66, 104, 146, 182, 218, 258, 296 }) do
      n = n + 1
      local ph = math.rad(deg)
      local ca, sb = cos(ph), sin(ph)
      local k = RR.shoreK(p, F.fx * ca + F.rx * sb, F.fz * ca + F.rz * sb)
      local d = p.r * k + ((n % 2 == 0) and 20 or 26)
      local rock = (not green) or n % 2 == 1
      local piece = rock and M.ROCKS[1 + ((n + #F.id) % #M.ROCKS)] or M.GREEN[1 + (n % #M.GREEN)]
      out[#out + 1] = { piece, p.cA + ca * d, sb * d, rock and (0.7 + 0.08 * (n % 4) + p.r / 600) or 1.1 }
    end
  end
  return out
end

function M.build(st, f, session)
  if M.OFF then return end
  local seg = st.seg
  if not (seg and seg.falls and #seg.falls > 0) then
    st.falls = nil
    -- (a road with a lake / streams but no fall still gets its water dressed)
    local content = session and session.watcher and session.watcher.content
    if seg and content and not (seg.sea or seg.seabed) then
      local Decor = require("src.colosseum.plus.road.RoadDecor")
      for _, sp in ipairs(M.waterDecor(seg)) do if Decor.place(st, f, content, sp[1], sp[2], sp[3], sp[4], sp[5], false) then M.stats.decor = M.stats.decor + 1 end end
    end
    return
  end
  local fx = { t = 0, low = require("src.colosseum.plus.road.RoadBiomeFx").lowGfx(), list = {}, puffs = {}, spray = {} }
  st.falls = fx
  M.stats.falls = #seg.falls
  M.stats.built = M.stats.built + 1
  local Decor = require("src.colosseum.plus.road.RoadDecor")
  local content = session and session.watcher and session.watcher.content
  if content then
    for _, sp in ipairs(M.waterDecor(seg)) do
      if Decor.place(st, f, content, sp[1], sp[2], sp[3], sp[4], sp[5], false) then M.stats.decor = M.stats.decor + 1 end
    end
  end
  for _, F in ipairs(seg.falls) do
    local rows = M.sheetProfile(F)
    local foot = rows[#rows]
    local lx, lz = M.toRoad(F, foot.a, 0)
    local wx, wz = seg.frame:toWorld(lx, lz)
    local tx, tz = seg.frame:toWorld(F.x, F.z)
    local fwx, fwz = seg.frame:toWorld(F.x + F.fx, F.z + F.fz)
    fx.list[#fx.list + 1] = { F = F, foot = { wx, F.level + 0.6, wz }, lip = { tx, F.topY, tz }, out = { fwx - tx, fwz - tz },
      across = { seg.frame:toWorld(F.x + F.rx, F.z + F.rz) }, spawnP = 0, spawnS = 0 }
    fx.list[#fx.list].across[1], fx.list[#fx.list].across[2] = fx.list[#fx.list].across[1] - tx, fx.list[#fx.list].across[2] - tz
    if content then
      for _, sp in ipairs(M.decorSpots(seg, F)) do
        local rx, rz = M.toRoad(F, sp[2], sp[3])
        if Decor.place(st, f, content, sp[1], rx, rz, (F.def.f or 0) + 180 + (#st.decor % 5) * 9, sp[4], false) then M.stats.decor = M.stats.decor + 1 end
      end
      -- footbridges: the disc's log bridge across the out stream
      for _, fb in ipairs((seg.water and seg.water.walks) or {}) do
        if fb.fall == F.id and not fb.placed then
          fb.placed = true
          local a = Decor.place(st, f, content, "agate.bridge_rail", fb.x, fb.z, fb.yawDeg, fb.scale, false)
          if a then a.y = fb.y - M.PLANK * fb.scale; --[[ roadkit1: the log bridge's planks lie 7.6 u over its foot at scale 1: it hung 8 u over the bank and he walked waist deep in it ]] M.stats.bridges = M.stats.bridges + 1 end
        end
      end
    end
  end
end

-- road7: the LAKES (pools with islands / lobes) and the falls' STREAMS dressed with library pieces (by reference):
-- island trees, shore reeds and lily pads, bank reeds / rocks along the streams (never on the road or in the water)
function M.waterDecor(seg)
  local out = {}
  local W = seg.water
  if not W then return out end
  local RR = require("src.colosseum.plus.road.RoadRiver")
  local function offRoad(x, z, pad) return abs(x - seg.roadX(z)) > (seg.roadHalf or 56) + (pad or 220) end
  for _, p in ipairs(W.pools) do
    if (p.lobes or p.islands) and not p.def.srcOf then -- falls1: a fall's source pool is dressed by decorSpots
      for i, il in ipairs(p.islands or {}) do
        local r = il[3] or 60
        out[#out + 1] = { "original3.orre_oak", il[1], il[2], 20 * i, 1.0 + r / 160 }
        if r > 60 then
          out[#out + 1] = { "original3.orre_pine", il[1] + r * 0.45, il[2] - r * 0.25, 0, 1.1 }
          out[#out + 1] = { "mt_battle.bush_a", il[1] - r * 0.45, il[2] + r * 0.2, 0, 1.4 }
          out[#out + 1] = { "desert.boulder_e", il[1] - r * 0.15, il[2] - r * 0.6, 40, 1.1 }
        end
        out[#out + 1] = { "original.reeds", il[1] + r * 0.9, il[2] + r * 0.3, 0, 1 }
      end
      local n = math.floor(p.r / 26)
      for k = 0, n - 1 do
        local a = (k + 0.37) / n * 2 * math.pi
        local ux, uz = sin(a), cos(a)
        local d = p.r * RR.shoreK(p, ux, uz)
        if k % 3 ~= 2 then
          local x, z = p.x + ux * (d + 10), p.z + uz * (d + 10)
          if offRoad(x, z) then out[#out + 1] = { (k % 5 == 0) and "mt_battle.fern_cluster_a" or "original.reeds", x, z, k * 37 % 360, 1.0 + (k % 3) * 0.15 } end
        elseif k % 6 == 2 then
          local x, z = p.x + ux * (d - 40), p.z + uz * (d - 40)
          out[#out + 1] = { "original.lily_pads", x, z, k * 53 % 360, 1.2 }
        end
      end
    end
  end
  for _, rv in ipairs(W.rivers) do
    if rv.def.fall and rv.length > 0 then
      local k = 0
      for sAt = 160, rv.length - 120, 230 do
        k = k + 1
        local a, b = rv.pts[1], rv.pts[2]
        for i = 1, #rv.pts - 1 do if rv.pts[i + 1][3] >= sAt then a, b = rv.pts[i], rv.pts[i + 1]; break end end
        local tx, tz = b[1] - a[1], b[2] - a[2]
        local tl = sqrt(tx * tx + tz * tz)
        if tl > 1e-6 then
          local nx, nz = -tz / tl, tx / tl
          local side = (k % 2 == 0) and 1 or -1
          local x, z = a[1] + nx * side * (rv.hw + 16), a[2] + nz * side * (rv.hw + 16)
          local inPool = false
          for _, p in ipairs(W.pools) do if RR.poolD(p, x, z) < p.r + 30 then inPool = true end end
          local deck = RR.deckAt(W, x, z, seg.roadX, seg.roadHalf)
          if offRoad(x, z, 300) and not inPool and not deck then
            local piece = (k % 3 == 0) and M.ROCKS[1 + (k % #M.ROCKS)] or "original.reeds"
            out[#out + 1] = { piece, x, z, (k * 47) % 360, piece == "original.reeds" and 1.1 or 0.8 }
          end
        end
      end
    end
  end
  return out
end

function M.release(st)
  if st and st.falls then
    for _, k in ipairs({ "streamS", "streamF", "streamP" }) do local m = st.falls[k]; if m then pcall(m.release, m) end end
    st.falls = nil
  end
  if M.soundOn then pcall(function() require("src.colosseum.ColosseumAudio").stop(M.SOUND_ID) end); M.soundOn = false end
end

-- per frame: particles near the camera, the sound by distance
function M.update(st, f, dt)
  local fx = st and st.falls
  if M.OFF or not fx then return end
  fx.t = fx.t + dt
  local cam = f.camTarget or { 0, 0, 0 }
  local near = fx.low and 1800 or M.FX_NEAR
  local nearest = math.huge
  for _, e in ipairs(fx.list) do
    local d = sqrt((e.foot[1] - cam[1]) ^ 2 + (e.foot[3] - cam[3]) ^ 2)
    if d < nearest then nearest = d end
    e.near = d < near
    if e.near then
      local F = e.F
      local scale = F.trickle and 0.25 or (0.6 + F.w / 200)
      -- mist: big soft puffs rising from the foot
      if not (fx.low and d > 1400) then
        e.spawnP = e.spawnP + dt * (fx.low and 2.5 or 6) * scale
        while e.spawnP >= 1 do
          e.spawnP = e.spawnP - 1
          local b = (math.random() - 0.5) * F.w
          fx.puffs[#fx.puffs + 1] = { x = e.foot[1] + e.across[1] * b + e.out[1] * 20, y = e.foot[2] + 4, z = e.foot[3] + e.across[2] * b + e.out[2] * 20,
            vx = e.out[1] * (10 + math.random() * 16), vy = 14 + math.random() * 14, vz = e.out[2] * (10 + math.random() * 16),
            age = 0, life = 3.2 + math.random() * 1.6, s = 18 + F.w * 0.18 + math.random() * 14 }
        end
      end
      -- spray: droplets thrown out of the impact
      e.spawnS = e.spawnS + dt * (fx.low and 14 or 40) * scale
      while e.spawnS >= 1 do
        e.spawnS = e.spawnS - 1
        local b = (math.random() - 0.5) * F.w * 0.9
        local sp = 30 + math.random() * 50
        local side = (math.random() - 0.5) * 0.9
        fx.spray[#fx.spray + 1] = { x = e.foot[1] + e.across[1] * b, y = e.foot[2] + 2, z = e.foot[3] + e.across[2] * b,
          vx = (e.out[1] + e.across[1] * side) * sp, vy = 34 + math.random() * 44, vz = (e.out[2] + e.across[2] * side) * sp,
          age = 0, life = 0.9 + math.random() * 0.6, s = 2.2 + math.random() * 2.6 }
      end
    end
  end
  local cap = fx.low and 220 or 700
  for i = #fx.puffs, 1, -1 do
    local p = fx.puffs[i]
    p.age = p.age + dt
    p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
    p.vy = p.vy * (1 - 0.3 * dt)
    if p.age > p.life then table.remove(fx.puffs, i) end
  end
  for i = #fx.spray, 1, -1 do
    local p = fx.spray[i]
    p.age = p.age + dt
    p.vy = p.vy - 160 * dt
    p.x, p.y, p.z = p.x + p.vx * dt, p.y + p.vy * dt, p.z + p.vz * dt
    if p.age > p.life then table.remove(fx.spray, i) end
  end
  while #fx.spray > cap do table.remove(fx.spray, 1) end
  while #fx.puffs > cap / 3 do table.remove(fx.puffs, 1) end
  M.stats.puffs, M.stats.spray = #fx.puffs, #fx.spray
  fx.nearest = nearest
  -- the disc's fountain loop by distance (the nearest fall)
  pcall(function()
    local A = require("src.colosseum.ColosseumAudio")
    local vol = nearest < M.SOUND_NEAR and (1 - nearest / M.SOUND_NEAR) ^ 1.6 or 0
    if vol > 0.01 then
      if not M.soundOn or not A.isPlaying(M.SOUND_ID) then
        local ok = A.play(M.SOUND_ID, f.cache)
        M.soundOn = ok and true or false
        if ok then M.stats.sound = M.stats.sound + 1 end
      end
      if M.soundOn then A.setVolume(M.SOUND_ID, vol * 0.9) end
      M.stats.soundVol = vol
    elseif M.soundOn then
      A.stop(M.SOUND_ID); M.soundOn = false; M.stats.soundVol = 0
    end
  end)
end

-- ---- draw (in the scene, after the land and the water) ------------------------------------------------------------
local SH_STREAK = [[
varying vec3 vWorld;
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform float t;
uniform Image noiseTex;
uniform vec3 tint;
uniform vec3 eye;
uniform float fadeFar;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    // uv.x across the sheet (0..1) + the LAYER (road8: 0 the main streaks, 1 the outer veil, 2 the sheet's back), uv.y
    // down it (u / 100), color.g = how far down the sheet (0 lip .. 1 foot): vertical streaks falling fast, two speeds
    float layer = floor(uv.x + 0.0001);
    float x = uv.x - layer;
    float sp = 1.0 + layer * 0.35;
    float ph = layer * 0.29;
    float n1 = Texel(noiseTex, vec2(x * (3.1 + layer * 1.3) + ph, uv.y * 0.22 - t * 1.15 * sp)).r;
    float n2 = Texel(noiseTex, vec2(x * (5.3 + layer) + 0.37 + ph, uv.y * 0.35 - t * 1.7 * sp)).r;
    float s = smoothstep(0.46, 0.78, n1 * 0.6 + n2 * 0.4);
    float edge = smoothstep(0.0, 0.10, x) * smoothstep(1.0, 0.90, x);
    float down = color.g;
    // road8: the veil breaks into ragged strands, the back sheet is a darker steady body
    float a = layer > 1.5 ? (0.30 + 0.25 * s) : (layer > 0.5 ? (0.05 + 0.75 * smoothstep(0.55, 0.85, n1 * 0.7 + n2 * 0.3)) : (0.22 + 0.62 * s));
    a *= edge * color.a;
    // road8: the FOAM at the foot - the water churns white where it meets the pool (a band of noisy foam)
    float n3 = Texel(noiseTex, vec2(x * 7.0 + t * 0.21, uv.y * 0.9 - t * 0.6)).r;
    float foam = smoothstep(0.72, 0.97, down) * (0.55 + 0.45 * n3);
    a = max(a, foam * edge * (layer > 1.5 ? 0.6 : 0.9));
    // falls1: the LIP - the water breaks white where it tips over the brink (1 - color.r: 0 off the lip / FALLS1OFF; main layer only)
    float n4 = Texel(noiseTex, vec2(x * 8.0 + 0.61, uv.y * 1.4 - t * 1.3)).r;
    float lipF = (1.0 - color.r) * (1.0 - step(0.5, layer)) * smoothstep(0.42, 0.80, n4 * 0.7 + n1 * 0.3) * 0.5;
    a = max(a, lipF * edge);
    foam = max(foam, lipF);
    float d = distance(vWorld / 1024.0, eye / 1024.0) * 1024.0; // and2: GLES mediump (fp16): the squared distance overflowed past 256 u
    a *= clamp((fadeFar - d) / (fadeFar * 0.25), 0.0, 1.0);
    if (a < 0.004) discard;
    vec3 c = tint * (0.86 + 0.2 * s);
    if (layer > 1.5) c *= 0.72;
    c = mix(c, tint * 1.08, foam);
    return vec4(c, a);
}
#endif
]]
local SH_FOAM = [[
varying vec3 vWorld;
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
uniform float t;
uniform Image noiseTex;
uniform vec3 tint;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    // uv = (-1..1) across the foam patch; rings spreading out from the impact, churned by noise
    float r = length(uv);
    float n = Texel(noiseTex, uv * 0.9 + vec2(t * 0.05, -t * 0.07)).r;
    float n2 = Texel(noiseTex, uv * 2.1 - vec2(t * 0.11, t * 0.04)).r;
    float rings = 0.5 + 0.5 * sin(r * 16.0 - t * 4.2 + n * 5.0);
    float a = smoothstep(1.0, 0.35, r) * (0.35 + 0.65 * rings * smoothstep(0.35, 0.7, n2 + n * 0.3)) * color.a;
    if (a < 0.004) discard;
    return vec4(tint * vec3(0.95, 0.98, 1.0), a);
}
#endif
]]
local shaders = {}
local function shader(name, src)
  if shaders[name] == nil then
    local ok, sh = pcall(love.graphics.newShader, src)
    shaders[name] = ok and sh or false
    if not ok then M.lastShaderError = tostring(sh) end
  end
  return shaders[name] or nil
end
local FMT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "byte", 4 } }

-- road8: the streak layers of a fall (k = the shader's layer; off / bow / flare in u out from the sheet, wide = across)
function M.layers(F)
  if F.trickle then return { { k = 0, off = 0.8, bow = 3, flare = 0, wide = 1.02, alpha = 1 } } end
  return {
    { k = 2, off = -1.6, bow = 2, flare = 0, wide = 0.96, alpha = 0.8 },
    { k = 0, off = 0.8, bow = 3, flare = 0, wide = 1.02, alpha = 1 },
    { k = 1, off = 3.5, bow = 7, flare = 6 + F.w * 0.04, wide = 1.1, alpha = 0.85 },
  }
end

-- the streak overlay + foam patches as one stream of vertices each (rebuilt per frame: a few hundred)
local function overlay(st, fx)
  local seg = st.seg
  local sv, fv = {}, {}
  for _, e in ipairs(fx.list) do
    if e.near then
      local F = e.F
      local rows, drop = M.sheetProfile(F)
      local half = F.w * 0.5
      local cols = 6
      local arc = 0
      local prevA, prevY
      -- road8: LAYERED sheets (depth, not one flat ribbon): 0 = the streaks on the water (as round 7), 1 = an outer VEIL
      -- of ragged strands bowing farther out as it falls, 2 = the sheet's BACK, a darker body nearer the rock
      for _, Ly in ipairs(M.layers(F)) do
        local arc, prevA, prevY = 0, nil, nil
        local P = {}
        for i, r in ipairs(rows) do
          if prevA then arc = arc + sqrt((r.a - prevA) ^ 2 + (r.y - prevY) ^ 2) end
          prevA, prevY = r.a, r.y
          P[i] = {}
          for j = 0, cols do
            local bt = j / cols * 2 - 1
            local tt = max(0, r.t)
            local b = bt * half * (1 - 0.12 * tt) * Ly.wide
            local a = r.a + (1 - bt * bt) * Ly.bow * tt + Ly.off + Ly.flare * tt * tt
            local lx, lz = M.toRoad(F, a, b)
            local wx, wz = seg.frame:toWorld(lx, lz)
            local al = (F.trickle and 0.55 or (0.55 + 0.45 * tt)) * Ly.alpha
            local lipW = 0
            if F.src then al = al * (r.fade or 1); lipW = (r.fade or 1) * (1 - sstep(0.02, 0.12, tt)) end -- falls1: streaks fade in with the sheet; the lip's foam band (1 - colour.r)
            P[i][j] = { wx, r.y, wz, Ly.k + j / cols, arc / 100, 1 - lipW, tt, 1, al }
          end
        end
        for i = 1, #rows - 1 do
          for j = 0, cols - 1 do
            local a, b, c, d = P[i][j], P[i][j + 1], P[i + 1][j], P[i + 1][j + 1]
            sv[#sv + 1] = a; sv[#sv + 1] = c; sv[#sv + 1] = b
            sv[#sv + 1] = b; sv[#sv + 1] = c; sv[#sv + 1] = d
          end
        end
      end
      -- the foam patch: a disc on the pool around the impact (wider across the sheet)
      local fr2 = F.trickle and 0.6 or 1
      local rx, rz = e.across[1] * (half + 26) * fr2, e.across[2] * (half + 26) * fr2
      local ox, oz = e.out[1] * (36 + F.w * 0.25) * fr2, e.out[2] * (36 + F.w * 0.25) * fr2
      local cx, cy, cz = e.foot[1] + e.out[1] * 6, e.foot[2] + 0.5, e.foot[3] + e.out[2] * 6
      local q1 = { cx - rx - ox, cy, cz - rz - oz, -1, -1, 1, 1, 1, 0.9 }
      local q2 = { cx + rx - ox, cy, cz + rz - oz, 1, -1, 1, 1, 1, 0.9 }
      local q3 = { cx + rx + ox, cy, cz + rz + oz, 1, 1, 1, 1, 1, 0.9 }
      local q4 = { cx - rx + ox, cy, cz - rz + oz, -1, 1, 1, 1, 1, 0.9 }
      fv[#fv + 1] = q1; fv[#fv + 1] = q2; fv[#fv + 1] = q3; fv[#fv + 1] = q1; fv[#fv + 1] = q3; fv[#fv + 1] = q4
    end
  end
  return sv, fv
end

local function stream(fx, key, verts)
  local need = #verts
  if need == 0 then return nil end
  local g = love.graphics
  local m = fx[key]
  if not m or fx[key .. "N"] < need then
    if m then pcall(m.release, m) end
    fx[key .. "N"] = max(need, 768)
    m = g.newMesh(FMT, fx[key .. "N"], "triangles", "stream")
    fx[key] = m
  end
  m:setVertices(verts, 1, need)
  m:setDrawRange(1, need)
  return m
end

function M.draw3d(st, f, vp, view)
  local fx = st and st.falls
  if M.OFF or not fx then return 0 end
  local any = false
  for _, e in ipairs(fx.list) do if e.near then any = true end end
  if not any then return 0 end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local BF = require("src.colosseum.plus.road.RoadBiomeFx")
  local kit = BF.fxKit and BF.fxKit()
  if not kit then return 0 end
  local ex, ey, ez = BF.eyeOf(f)
  local light = st.light or {}
  local Ls = light.lights or { amb = { 0.5, 0.5, 0.5 }, inf = { { 0.3, 0.86, 0.42, 0.6, 0.6, 0.55 } } }
  local sun = Ls.inf[1]
  local lt = { min(1.1, Ls.amb[1] + sun[4] * 0.8), min(1.1, Ls.amb[2] + sun[5] * 0.8), min(1.1, Ls.amb[3] + sun[6] * 0.8) }
  local calls = 0
  g.push("all")
  g.setMeshCullMode("none")
  g.setDepthMode("lequal", false)
  g.setColor(1, 1, 1, 1)
  local sv, fv = overlay(st, fx)
  local sh = shader("streak", SH_STREAK)
  if sh and #sv > 0 then
    g.setShader(sh)
    kit.sendVP(sh, vp, -1)
    sh:send("t", fx.t); sh:send("noiseTex", kit.noise()); sh:send("tint", lt); sh:send("eye", { ex, ey, ez }); sh:send("fadeFar", fx.low and 2200 or 3600)
    g.setBlendMode("alpha")
    local m = stream(fx, "streamS", sv)
    if m then g.draw(m); calls = calls + 1 end
  end
  local shf = shader("foam", SH_FOAM)
  if shf and #fv > 0 then
    g.setShader(shf)
    kit.sendVP(shf, vp, -1)
    shf:send("t", fx.t); shf:send("noiseTex", kit.noise()); shf:send("tint", lt)
    g.setBlendMode("alpha")
    local m = stream(fx, "streamF", fv)
    if m then g.draw(m); calls = calls + 1 end
  end
  -- spray + mist: camera-facing billboards of the soft puff
  local tex = kit.shader("tex", kit.SH_TEX)
  if tex and (#fx.spray + #fx.puffs) > 0 then
    local rx, ry, rz = view[1], view[2], view[3]
    local ux, uy, uz = view[5], view[6], view[7]
    local v = {}
    for _, p in ipairs(fx.puffs) do
      local k = p.age / p.life
      kit.bill(v, p.x, p.y, p.z, rx, ry, rz, ux, uy, uz, p.s * (1 + k * 1.4), 0, 0, 1, 1, 0.94, 0.97, 1, min(1, p.age * 1.6) * (1 - k) * 0.34)
    end
    for _, p in ipairs(fx.spray) do
      local k = p.age / p.life
      kit.bill(v, p.x, p.y, p.z, rx, ry, rz, ux, uy, uz, p.s, 0, 0, 1, 1, 0.97, 0.99, 1, (1 - k) * 0.85)
    end
    g.setShader(tex)
    kit.sendVP(tex, vp, -1)
    tex:send("eye", { ex, ey, ez })
    tex:send("fadeFar", fx.low and 1800 or 3200)
    tex:send("tint", lt)
    g.setBlendMode("alpha")
    local m = stream(fx, "streamP", v)
    if m then m:setTexture(kit.puff()); g.draw(m); calls = calls + 1 end
  end
  g.setShader()
  g.pop()
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
  M.stats.calls = calls
  return calls
end

return M
