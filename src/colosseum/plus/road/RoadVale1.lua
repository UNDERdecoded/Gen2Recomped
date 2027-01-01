-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROADS-KIT (tag "-- roadkit1"; user 2026-12-31): THE LAND of the filled roads: hidden valleys, plateaus and ramps on a road segment's height
-- function. PURE: the terrain worker thread runs it (Terrain.segment calls M.apply once, M.ramps after the falls). A segment def may carry (road units):
--   ramps = { { x0, z0, x1, z1, w } }   a straight ramp from the land's height at one end to the other's, w u wide (>= 110: a bike's way)
--   vales = { { id, x, z, r (the floor's radius), floor = y, wall = u over the highest land round it (150: always steeper than 60 degrees on
--     the 32 u grid), rim = width of the top (70), lobes = { { n, amp, phase } } (an uneven outline), kind = "green" | "sand" | "hardpan" | "forest",
--     river = "<river id>" (that river cuts through the wall: only its water is open),
--     clefts = { { a = degrees (0 = +z, 90 = +x), w = 84 } } (a gap in the wall at ground level: something must stand in it),
--     stair = { a = degrees, dir = 1 | -1, w = 90 } (the way OUT: a ramp along the inside of the wall up to its top; down the outside is free) } }
--   mesas = { { id, x, z, r, h = u over the highest land round it, lobes, kind, clefts, stair = { a, dir, w } (an OUTSIDE ramp) } }
-- A vale's own pools / rivers keep their beds (the pool's `vale = id`, a fixed `level`).

local M = {}
local sqrt, floor, abs, min, max, sin, cos, atan2 = math.sqrt, math.floor, math.abs, math.min, math.max, math.sin, math.cos, math.atan2
M.FACE = 24          -- u: a face's foot to its top (2 grid cells at most: 150 u over it is 67 degrees at the least)
M.WALL = 150
M.RIM = 70
M.STAIR = 36         -- degrees of a stair ramp

local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end
local function lin(e0, e1, x) local t = (x - e0) / (e1 - e0); return t < 0 and 0 or t > 1 and 1 or t end

-- the outline's factor at angle a (radians, atan2(dx, dz))
function M.outline(v, a)
  local k = 1
  for _, l in ipairs(v.lobes or {}) do k = k + (l[2] or 0) * sin((l[1] or 2) * a + (l[3] or 0)) end
  return max(0.5, k)
end
-- a point's distance from the middle on the round shape (the floor's edge is at v.r whatever the outline), its angle
function M.dist(v, x, z)
  local dx, dz = x - v.x, z - v.z
  local d, a = sqrt(dx * dx + dz * dz), atan2(dx, dz)
  local k = M.outline(v, a)
  -- (past the floor's edge plain units: a face stays as steep as it is on the round shape)
  local e = v.r * k
  return d <= e and d / k or v.r + (d - e), a, d
end
-- road point at angle a (degrees), u units past the floor's edge
function M.at(v, deg, u)
  local a = math.rad(deg)
  local d = v.r * M.outline(v, a) + (u or 0)
  return v.x + sin(a) * d, v.z + cos(a) * d
end

-- the stair's share of the way up at a point (nil off it): it runs round the wall from angle a on
local function stair(st, r, rise, inner, d, a)
  if not st then return nil end
  local w = st.w or 90
  if inner then if d > r + M.FACE or d < r - w then return nil end elseif d < r - M.FACE * 0.5 or d > r + w then return nil end
  local rr = inner and (r - w / 2) or (r + w / 2)
  local len = rise / math.tan(math.rad(st.deg or M.STAIR))
  local s = ((a - math.rad(st.a or 0)) * (st.dir or 1)) % (2 * math.pi) * rr
  if s < 0 or s > len + (st.top or 90) then return nil end
  return min(1, s / len)
end
M.stairAt = stair

function M.apply(s, def, T)
  local RR = require("src.colosseum.plus.road.RoadRiver")
  local W = s.water
  local vales, mesas = {}, {}
  -- each works on the land as the ones before it left it
  local function wrap(fn)
    local baseH = s.heightL
    s.heightL = function(x, z) return fn(baseH, x, z) end
  end
  local function kindWrap(fn)
    local baseK = s.kindL
    s.kindL = function(x, z, noRoad) return fn(baseK, x, z, noRoad) end
  end
  local function ringMax(baseH, v, u0, u1)
    local hi, lo = -1e9, 1e9
    for i = 0, 47 do for _, u in ipairs({ u0, (u0 + u1) / 2, u1 }) do local x, z = M.at(v, i * 7.5, u); local h = baseH(x, z); if h > hi then hi = h end; if h < lo then lo = h end end end
    return hi, lo
  end
  for _, v in ipairs(type(def.vales) == "table" and def.vales or {}) do
    local baseH = s.heightL
    local rim = v.rim or M.RIM
    local F = M.FACE
    local q = { def = v, reach = (v.r or 300) * 1.6 + rim + 2 * F + 60, box = nil }
    local FL = tonumber(v.floor) or baseH(v.x, v.z)
    q.floor = FL
    local rivers, pools = {}, {}
    for _, rv in ipairs(W and W.rivers or {}) do if v.river and (rv.id == v.river or (type(v.river) == "table" and (v.river[1] == rv.id or v.river[2] == rv.id))) then rivers[#rivers + 1] = rv end end
    for _, pl in ipairs(W and W.pools or {}) do if pl.def.vale == v.id then if not tonumber(pl.def.level) then pl.level = FL - 4 end; pools[#pools + 1] = pl end end
    local TOP
    local function top() if not TOP then local hi = ringMax(baseH, v, F, F + rim + F + 40); TOP = max(hi, FL) + (v.wall or M.WALL) end return TOP end -- (asked once, on the first point near it)
    q.top = top
    local N = RR.sstep and require("src.colosseum.plus.road.RoadBiome").vnoise
    -- the floor with its waters
    local function floorAt(x, z)
      local h = FL + (N(x, z, 210, 5 + (s.seed or 1)) - 0.5) * (v.rough or 14)
      for _, rv in ipairs(rivers) do
        local d, sa = RR.nearest(rv, x, z)
        if d then
          if d <= rv.hw then return (RR.carve(rv, d, sa, h, false)) end
          local L = RR.level(rv, sa)
          h = (L + 5) + (h - (L + 5)) * sstep(rv.hw, rv.hw + 80, d)
        end
      end
      for _, pl in ipairs(pools) do
        local d = RR.poolD(pl, x, z)
        local L = pl.level or FL
        if d <= pl.r then return L - pl.depth * (1 - (d / pl.r) ^ 2) end
        h = (L + 4) + (h - (L + 4)) * sstep(pl.r, pl.r + 70, d)
      end
      return h
    end
    wrap(function(base, x, z)
      if abs(x - v.x) > q.reach or abs(z - v.z) > q.reach then return base(x, z) end
      local d, a = M.dist(v, x, z)
      if d > v.r + F + rim + F then return base(x, z) end
      -- a river's own way through the wall
      for _, rv in ipairs(rivers) do local dr = RR.nearest(rv, x, z); if dr and dr <= rv.hw - 4 then return base(x, z) end end
      local t = top()
      local rise = t - FL
      local su = stair(v.stair, v.r, rise, true, d, a)
      if su then
        local hs = FL + rise * su
        return hs
      end
      if d < v.r then return floorAt(x, z) end
      -- a cleft: the ground runs on through the wall
      for _, cl in ipairs(v.clefts or {}) do
        local ca = math.rad(cl.a or 0)
        local ux, uz = sin(ca), cos(ca)
        local al, ac = (x - v.x) * ux + (z - v.z) * uz, abs((x - v.x) * uz - (z - v.z) * ux)
        if al > 0 and ac < (cl.w or 84) / 2 then
          local ox, oz = M.at(v, cl.a or 0, 2 * F + rim + 30)
          local k = lin(v.r * 0.96, v.r + 2 * F + rim, d)
          return FL + (base(ox, oz) - FL) * k
        end
      end
      local crest = t + N(x, z, 90, 17) * 16
      if d < v.r + F then local fl = FL; return fl + (crest - fl) * sstep(v.r, v.r + F, d) end
      if d < v.r + F + rim then return crest end
      local h = base(x, z)
      return crest + (h - crest) * sstep(v.r + F + rim, v.r + F + rim + F, d)
    end)
    local K = v.kind and T.KIND[v.kind]
    kindWrap(function(base, x, z, noRoad)
      local k = base(x, z, noRoad)
      if abs(x - v.x) > q.reach or abs(z - v.z) > q.reach then return k end
      local d = M.dist(v, x, z)
      if d > v.r + 2 * F + rim then return k end
      local inWater = false
      for _, rv in ipairs(rivers) do local dr = RR.nearest(rv, x, z); if dr and dr <= rv.hw + 4 then inWater = true end end
      for _, pl in ipairs(pools) do if RR.poolD(pl, x, z) <= pl.r + 6 then inWater = true end end
      if inWater then return k end
      if d >= v.r - 4 then return T.KIND.rock end
      if K then local q2 = N(x, z, 240, 31); return q2 > (v.bare or 0.68) and T.KIND.hardpan or K end
      if k == T.KIND.water or k == T.KIND.shallow then return T.KIND.sand end
      return k
    end)
    vales[#vales + 1] = q
  end
  for _, v in ipairs(type(def.mesas) == "table" and def.mesas or {}) do
    local baseH = s.heightL
    local F = M.FACE
    local TOP
    local w = v.stair and (v.stair.w or 90) or 0
    local reach = v.r * 1.6 + F + w + 80
    local q = { def = v, reach = reach }
    local LOW
    local function top() if not TOP then local hi, lo = ringMax(baseH, v, F, F + 60); TOP = hi + (v.h or M.WALL); LOW = lo end return TOP end
    q.top = top
    local N = require("src.colosseum.plus.road.RoadBiome").vnoise
    wrap(function(base, x, z)
      if abs(x - v.x) > reach or abs(z - v.z) > reach then return base(x, z) end
      local d, a = M.dist(v, x, z)
      if d > v.r + F + w then return base(x, z) end
      local t = top()
      if d <= v.r then return t + (N(x, z, 160, 23) - 0.5) * (v.rough or 8) end
      local su = stair(v.stair, v.r, t - LOW, false, d, a)
      local h = base(x, z)
      if su then local hs = LOW + (t - LOW) * su; return max(h, hs) end
      if d >= v.r + F then return h end
      return t + (h - t) * sstep(v.r, v.r + F, d)
    end)
    local K = v.kind and T.KIND[v.kind]
    kindWrap(function(base, x, z, noRoad)
      local k = base(x, z, noRoad)
      if abs(x - v.x) > reach or abs(z - v.z) > reach then return k end
      local d = M.dist(v, x, z)
      if d <= v.r - 10 then return K or T.KIND.hardpan end
      if d <= v.r + F then return T.KIND.rock end
      return k
    end)
    mesas[#mesas + 1] = q
  end
  s.vales1, s.mesas1 = vales, mesas
  return s
end

-- THE BRIDGE RULE (user 2026-12-31: "Make sure placed bridges and new bridges don't float and both ends touch the ground"): the land under
-- both ends of every road deck and footbridge is made level with the deck. The drawn ground is a 32 u grid: beside a skew channel its last
-- cell ran down into the water under the deck's corner (a gap of up to 12 u). tests/colosseum_roadreach_test.lua holds it at 2 u.
M.SEAT = 46          -- u the level ground reaches in under the deck and out from it (a grid cell's diagonal)
function M.seats(s)
  local W = s.water
  local L = {}
  for _, c in ipairs(W and W.crossings or {}) do
    if c.deck then
      for _, e in ipairs({ { c.deck.z0, -1 }, { c.deck.z1, 1 } }) do
        L[#L + 1] = { road = true, z = e[1], x = s.roadX(e[1]), out = e[2], y = c.deck.y - 1.2, half = (s.roadHalf or 56) + 6 + M.SEAT, r = 220 }
      end
    end
  end
  for _, w in ipairs(W and W.walks or {}) do
    for _, sg in ipairs({ -1, 1 }) do
      L[#L + 1] = { x = w.x + w.ax * w.len * sg, z = w.z + w.az * w.len * sg, ax = w.ax * sg, az = w.az * sg, y = w.y - 0.8, half = w.half + 30, r = 150 }
    end
  end
  if #L == 0 then return s end
  local baseH = s.heightL
  s.heightL = function(x, z)
    local h = baseH(x, z)
    for i = 1, #L do
      local e = L[i]
      local dx, dz = x - e.x, z - e.z
      if dx < e.r and dx > -e.r and dz < e.r and dz > -e.r then
        local al, ac
        if e.road then al, ac = dz * e.out, abs(x - s.roadX(z)) else al, ac = dx * e.ax + dz * e.az, abs(dx * e.az - dz * e.ax) end
        local inn = e.road and M.SEAT or 14
        if al > -inn - 1 and al < 110 and ac < e.half + 60 then
          local k = sstep(110, 40, al) * sstep(e.half + 60, e.half, ac)
          if e.road then if h < e.y then h = h + (e.y - h) * k end -- (up only: the road itself is level there already)
          else h = h + (e.y - h) * k end
        end
      end
    end
    return h
  end
  return s
end

-- THE WAY INTO THE ROUND CAVERNS AND TUNNELS (user 2026-12-31: "Make sure with the 60 degree limit our areas that are circular caverns that have
-- resources in them are still accessible"): where the land before a mouth (road/RoadBore11, RoadBoreHill16) stood far over or under the cave's
-- floor the last step was a face of up to 64 degrees. A lane as wide as the mouth now runs from the floor to the land at 26 degrees.
M.LANE = 26
function M.lanes(s, def)
  local B = require("src.colosseum.plus.road.RoadBore11")
  local tan = math.tan(math.rad(M.LANE))
  local baseH = s.heightL
  local L = {}
  for _, b in ipairs(type(def.bores11) == "table" and def.bores11 or {}) do
    local rx = s.roadX(b.z)
    local ends = { { 0, -1 } }
    if b.kind == "tunnel" then ends[2] = { B.endS(b), 1 } end
    for _, e in ipairs(ends) do L[#L + 1] = { b = b, rx = rx, s0 = e[1], out = e[2], hw = (b.hw or 56) } end
  end
  if #L == 0 then return s end
  local function ready(l)
    local function H(d, u) local x, z = B.at(l.b, l.rx, l.s0 + l.out * d, u); return baseH(x, z), x, z end
    l.F = {}
    for _, u in ipairs({ -1, 0, 1 }) do l.F[u] = H(-130, u * l.hw * 0.5) end -- (well inside: a canyon cave's first 100 u hung down to the land before it)
    local n = 40
    for d = 40, 640, 20 do
      local _, x, z = H(d, 0)
      if abs(x - s.roadX(z)) < (s.roadHalf or 56) + 50 then break end
      n = d
      local good = true
      for _, u in ipairs({ -1, 0, 1 }) do if abs(H(d, u * l.hw * 0.7) - l.F[0]) > tan * (d - 6) then good = false end end
      if good then break end
    end
    do -- a cut at the road's own shoulder further out: the lane runs on to the road
      local edge, worst = n, 0
      for d = n + 20, 700, 10 do local h2, x, z = H(d, 0); if abs(x - s.roadX(z)) < (s.roadHalf or 56) + 50 then break end; edge = d; worst = max(worst, abs(h2 - H(d - 20, 0)) / 20) end
      if worst > 0.75 and edge < 690 and abs(H(edge, 0) - l.F[0]) < tan * edge then n = edge end
    end
    l.n = n
    l.E = H(n, 0)
    l.flat = abs(l.E - l.F[0]) < 6
    if l.flat then -- (level ends: only what stands between them)
      local worst = 0
      for d = -120, n, 10 do worst = max(worst, abs(H(d, 0) - l.F[0])) end
      if worst < 10 then l.off = true end
    end
  end
  s.lanes1 = L
  s.heightL = function(x, z)
    local h = baseH(x, z)
    for i = 1, #L do
      local l = L[i]
      local dz = z - l.b.z
      if dz < l.hw + 80 and dz > -l.hw - 80 then
        local sv = B.su(l.b, l.rx, x, z)
        local d = (sv - l.s0) * l.out
        if d > -150 and d < 730 then
          if not l.F then l.F = {}; ready(l) end
          if not l.off and d < l.n + 30 then
            local t = lin(-6, l.n, d)
            local y = l.F[0] + (l.E - l.F[0]) * t
            local ac = abs(dz)
            local side = d < 6 and 24 or 24 + 50 * lin(6, 60, d)
            local k = sstep(l.hw + side, l.hw, ac) * sstep(-150, -118, d) * sstep(l.n + 30, l.n, d)
            h = h + (y - h) * k
          end
        end
      end
    end
    return h
  end
  return s
end

-- the ramps come last (after road/RoadFalls' cliffs too)
function M.ramps(s, def)
  local ramps = {}
  for _, r in ipairs(type(def.ramps) == "table" and def.ramps or {}) do
    local baseH = s.heightL
    local x0, z0, x1, z1, w = r[1], r[2], r[3], r[4], r[5] or 120
    local dx, dz = x1 - x0, z1 - z0
    local len = sqrt(dx * dx + dz * dz)
    if len > 1 then
      local ux, uz = dx / len, dz / len
      local ha, hb
      local side = r[6] or 70
      local bx0, bx1, bz0, bz1 = min(x0, x1) - w - side, max(x0, x1) + w + side, min(z0, z1) - w - side, max(z0, z1) + w + side
      s.heightL = (function(base, fn) return function(x, z) return fn(base, x, z) end end)(baseH, function(base, x, z)
        if x < bx0 or x > bx1 or z < bz0 or z > bz1 then return base(x, z) end
        local al = (x - x0) * ux + (z - z0) * uz
        local ac = abs((x - x0) * uz - (z - z0) * ux)
        if al < -40 or al > len + 40 or ac > w / 2 + side then return base(x, z) end
        if not ha then ha, hb = baseH(x0, z0), baseH(x1, z1) end
        local h = base(x, z)
        local hr = ha + (hb - ha) * lin(0, len, al)
        local k = sstep(w / 2 + side, w / 2, ac) * sstep(-40, 0, al) * sstep(len + 40, len, al)
        return h + (hr - h) * k
      end)
      ramps[#ramps + 1] = r
    end
  end
  s.ramps1 = ramps
  return s
end

return M
