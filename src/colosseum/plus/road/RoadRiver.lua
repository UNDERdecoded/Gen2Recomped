-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 1: RIVERS, DRY WASHES and POOLS in the generated terrain
-- (user request 2026-12-16: "drive between all towns ... RIVERS"; COLOSSEUM_PLUS.md 15.3 / 15.13).
--
-- A segment's `rivers` (road units: x across, z along the road from end a):
--   { id, pts = { { x, z }, ... } (upstream -> downstream, smoothed Catmull-Rom), width (water, u),
--     bank (u), valley (u the land eases down to the river), depth (bed below the water), level = { top, end }
--     (the water height at the first and last point; the bed is carved below it), dry (a DRY WASH: carved,
--     a sandy bed, no water), water = "river" (hm DiscWater look), fords = { { s0, s1 } } (shallow, ridable:
--     the road crossing there dips into the water), rapids = { { s0, s1 } } (the disc's stream tracks played
--     faster + a rougher bed), surf = { { s0, s1, wild, rate } } (SURF-able off the bike, HmSurf's rules) }
-- A segment's `pools` (oases off the road): { id, x, z, r, depth, flat, wild, rate }.
--
-- Where a river meets the road the crossing is found here: a FORD inside a `fords` range (the road dips
-- to the water: shallow, speed x0.5, splash), else a BRIDGE (the road rises to clear the water by
-- R.CLEAR; a deck of planks, rails and piers spans the carved channel; the deck is the floor there for
-- the bike and for Wes). A DRY wash crossing is a dip. Deep water BLOCKS walking and riding (a soft push
-- to the near bank) except inside a SURF section / pool while surfing, where hm/HmSurf's colliders rule.
-- Everything here is pure (no love.*: the terrain worker thread builds grids with it) except the mesh
-- builders at the end.

local R = {}
R.CELL = 256          -- spatial hash cell (u)
R.STEP = 32           -- river sample spacing (u)
R.CLEAR = 20          -- a bridge deck clears the water by this much (u)
R.FORD_DIP = 1.5      -- a ford's road sits this far above the water
R.BANK_RISE = 6       -- the bank top above the water
R.SHALLOW = 12        -- u of shallow water along each edge of a deep channel
R.DECK_PAD = 30       -- a deck runs this far beyond the channel + bank on each side

local floor, sqrt, abs, min, max = math.floor, math.sqrt, math.abs, math.min, math.max

local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end
R.sstep = sstep

-- Catmull-Rom through points (2D), sampled every `step` u -> list of { x, z, s }
function R.densify(pts, step)
  step = step or R.STEP
  local out = {}
  local n = #pts
  if n < 2 then return out end
  local function P(i) return pts[max(1, min(n, i))] end
  local s = 0
  local lx, lz
  local ctrl = {} -- road7: the s of each control point (a river's per-point `levels`)
  for i = 1, n - 1 do
    local p0, p1, p2, p3 = P(i - 1), P(i), P(i + 1), P(i + 2)
    local segLen = sqrt((p2[1] - p1[1]) ^ 2 + (p2[2] - p1[2]) ^ 2)
    local k = max(1, math.ceil(segLen / step))
    for j = 0, k - 1 do
      local t = j / k
      local t2, t3 = t * t, t * t * t
      local x = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * t3)
      local z = 0.5 * ((2 * p1[2]) + (-p0[2] + p2[2]) * t + (2 * p0[2] - 5 * p1[2] + 4 * p2[2] - p3[2]) * t2 + (-p0[2] + 3 * p1[2] - 3 * p2[2] + p3[2]) * t3)
      if lx then s = s + sqrt((x - lx) ^ 2 + (z - lz) ^ 2) end
      if j == 0 then ctrl[i] = s end
      out[#out + 1] = { x, z, s }
      lx, lz = x, z
    end
  end
  local last = pts[n]
  s = s + sqrt((last[1] - lx) ^ 2 + (last[2] - lz) ^ 2)
  out[#out + 1] = { last[1], last[2], s }
  ctrl[n] = s
  return out, ctrl
end

local function inRanges(list, s)
  for _, r in ipairs(list or {}) do if s >= r[1] and s <= r[2] then return r end end
  return nil
end
R.inRanges = inRanges

-- one river record -> its prepared form (samples, hash, level profile)
function R.prepRiver(d)
  local rv = { def = d, id = d.id or "river", dry = d.dry and true or false, water = d.water or "river",
    hw = (d.width or 90) / 2, bank = d.bank or 60, valley = d.valley or 260, depth = d.depth or 22,
    fords = d.fords or {}, rapids = d.rapids or {}, surf = d.surf or {} }
  local ctrl
  rv.pts, ctrl = R.densify(d.pts or {}, R.STEP)
  rv.length = #rv.pts > 0 and rv.pts[#rv.pts][3] or 0
  local lv = d.level or { 0, -30 }
  rv.l0, rv.l1 = lv[1] or 0, lv[2] or lv[1] or 0
  -- road7: `levels` = the water height at each control point (a stream following the land down), else level's two ends
  if type(d.levels) == "table" and #d.levels == #(d.pts or {}) and ctrl and #d.levels >= 2 then
    rv.lv, rv.lvS = d.levels, ctrl
    rv.l0, rv.l1 = d.levels[1], d.levels[#d.levels]
  end
  rv.reach = rv.hw + rv.bank + rv.valley
  -- the spatial hash of segment indices (i -> i + 1), with the reach as margin
  local hash = {}
  local C = R.CELL
  local x0, z0, x1, z1 = math.huge, math.huge, -math.huge, -math.huge
  for i = 1, #rv.pts - 1 do
    local a, b = rv.pts[i], rv.pts[i + 1]
    local ax0, ax1 = min(a[1], b[1]) - rv.reach, max(a[1], b[1]) + rv.reach
    local az0, az1 = min(a[2], b[2]) - rv.reach, max(a[2], b[2]) + rv.reach
    x0, z0, x1, z1 = min(x0, ax0), min(z0, az0), max(x1, ax1), max(z1, az1)
    for cz = floor(az0 / C), floor(az1 / C) do
      for cx = floor(ax0 / C), floor(ax1 / C) do
        local k = cx * 65536 + cz
        local l = hash[k]
        if not l then l = {}; hash[k] = l end
        l[#l + 1] = i
      end
    end
  end
  rv.hash, rv.box = hash, { x0, z0, x1, z1 }
  return rv
end

function R.level(rv, s)
  if rv.length <= 0 then return rv.l0 end
  if rv.lv then -- road7: per control point
    local S, L = rv.lvS, rv.lv
    if s <= (S[1] or 0) then return L[1] end
    for i = 2, #L do
      local s0, s1 = S[i - 1] or 0, S[i] or rv.length
      if s <= s1 then return L[i - 1] + (L[i] - L[i - 1]) * (s1 > s0 and (s - s0) / (s1 - s0) or 0) end
    end
    return L[#L]
  end
  return rv.l0 + (rv.l1 - rv.l0) * max(0, min(1, s / rv.length))
end

-- the nearest point of a river to (x, z) (road units): d (distance), s (along), side unit (ux, uz) from the
-- centre line toward the point; nil when farther than the river's reach
function R.nearest(rv, x, z)
  local b = rv.box
  if x < b[1] or x > b[3] or z < b[2] or z > b[4] then return nil end
  local l = rv.hash[floor(x / R.CELL) * 65536 + floor(z / R.CELL)]
  if not l then return nil end
  local bd, bs, bux, buz
  local pts = rv.pts
  for _, i in ipairs(l) do
    local a, c = pts[i], pts[i + 1]
    local ex, ez = c[1] - a[1], c[2] - a[2]
    local len2 = ex * ex + ez * ez
    local t = len2 > 0 and ((x - a[1]) * ex + (z - a[2]) * ez) / len2 or 0
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    local px, pz = a[1] + ex * t, a[2] + ez * t
    local dx, dz = x - px, z - pz
    local d = sqrt(dx * dx + dz * dz)
    if not bd or d < bd then
      bd, bs = d, a[3] + (c[3] - a[3]) * t
      if d > 1e-6 then bux, buz = dx / d, dz / d else
        local el = sqrt(len2); bux, buz = el > 0 and -ez / el or 1, el > 0 and ex / el or 0
      end
    end
  end
  if not bd or bd > rv.reach then return nil end
  return bd, bs, bux, buz
end

-- the depth class of a river point: "deep" | "shallow" | "bank" | nil (outside the channel); fords /
-- dry washes never deep
function R.classify(rv, d, s)
  if d > rv.hw + rv.bank then return nil end
  if d > rv.hw then return "bank" end
  if rv.dry then return "bed" end
  if inRanges(rv.fords, s) then return "shallow" end
  if d > rv.hw - R.SHALLOW then return "shallow" end
  return "deep"
end

-- the terrain height inside a river's reach, blended with the land height `h` (nil = untouched)
function R.carve(rv, d, s, h, onRoad)
  local L = R.level(rv, s)
  local ford = inRanges(rv.fords, s)
  local depth = rv.dry and math.min(rv.depth, 14) or (ford and 5 or rv.depth)
  if inRanges(rv.rapids, s) then depth = depth * 0.6 end
  local hw, bank = rv.hw, rv.bank
  if d <= hw then return L - depth * (1 - (d / hw) ^ 2) end
  local top = L + R.BANK_RISE
  if d <= hw + bank then
    local t = sstep(hw, hw + bank, d)
    return L + R.BANK_RISE * t + max(0, (h or top) - top) * t * 0.25
  end
  if onRoad then return nil end
  local t = sstep(hw + bank, rv.reach, d)
  return top + ((h or top) - top) * t
end

-- the crossings of the river with the road centre (roadX(z)): { s, z, kind = "bridge" | "ford" | "dip", level }
function R.crossings(rv, roadX)
  local out = {}
  local pts = rv.pts
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local fa, fb = a[1] - roadX(a[2]), b[1] - roadX(b[2])
    if (fa <= 0 and fb > 0) or (fa >= 0 and fb < 0) then
      local t = fa ~= fb and fa / (fa - fb) or 0
      local s = a[3] + (b[3] - a[3]) * t
      local z = a[2] + (b[2] - a[2]) * t
      local kind = rv.dry and "dip" or (inRanges(rv.fords, s) and "ford" or "bridge")
      -- the river's angle to the road: a skew crossing needs a longer deck
      local dx, dz = b[1] - a[1], b[2] - a[2]
      local l = sqrt(dx * dx + dz * dz)
      local sinA = l > 0 and abs(dx) / l or 1 -- 1 = square across the road (river along x)
      out[#out + 1] = { s = s, z = z, kind = kind, level = R.level(rv, s), river = rv, sinA = max(0.35, sinA) }
    end
  end
  return out
end

-- a pool record -> prepared ({ x, z, r, depth, flat, level (set by Terrain) })
-- road7: a LAKE is a pool with a wavy shoreline (`lobes = { { n, amp, phase } }`: the shore radius at angle a is
-- r * (1 + sum amp * sin(n a + phase))) and ISLANDS (`islands = { { x, z, r, h } }`, road units: land rising h u over the
-- water); `level` fixes the water height (a waterfall's plunge pool feeding a stream: road/RoadFalls)
function R.prepPool(p)
  local out = { def = p, id = p.id or "pool", x = p.x or 0, z = p.z or 0, r = p.r or 120, depth = p.depth or 16, flat = p.flat or 160,
    green = p.green or 70 }
  if type(p.lobes) == "table" and #p.lobes > 0 then out.lobes = p.lobes end -- road7
  if type(p.islands) == "table" and #p.islands > 0 then out.islands = p.islands end -- road7
  return out
end

-- road7: the shore factor of a pool at the direction (dx, dz) from its centre (1 for a round pool)
function R.shoreK(p, dx, dz)
  local L = p.lobes
  if not L then return 1 end
  local a = math.atan2(dx, dz)
  local k = 1
  for _, l in ipairs(L) do k = k + (l[2] or 0) * math.sin((l[1] or 2) * a + (l[3] or 0)) end
  return math.max(0.45, k)
end
-- road7: a pool's distance in "round pool" units: the shore is at d == p.r whatever the lobes
function R.poolD(p, x, z)
  local dx, dz = x - p.x, z - p.z
  local d = sqrt(dx * dx + dz * dz)
  if not p.lobes then return d end
  return d / R.shoreK(p, dx, dz)
end
R.ISLAND_SHORE = 14 -- u of island land past its radius before the water
-- road7: the island land height at a point (nil off every island) and the island
function R.islandH(p, x, z)
  local best, bi
  for _, il in ipairs(p.islands or {}) do
    local d = sqrt((x - il[1]) ^ 2 + (z - il[2]) ^ 2)
    local ir = il[3] or 60
    if d < ir + 60 then
      local h = (p.level or 0) - 8 + ((il[4] or 18) + 8) * sstep(ir + 60, ir * 0.3, d)
      if not best or h > best then best, bi = h, il end
    end
  end
  return best, bi
end
function R.onIsland(p, x, z)
  for _, il in ipairs(p.islands or {}) do
    if (x - il[1]) ^ 2 + (z - il[2]) ^ 2 <= ((il[3] or 60) + R.ISLAND_SHORE) ^ 2 then return il end
  end
  return nil
end

-- the prepared water of a segment def (rivers, pools) + the road's crossings; `roadX`, `base0` (road z -> h)
function R.prep(def, roadX, base0)
  local W = { rivers = {}, pools = {}, crossings = {} }
  for _, d in ipairs(def.rivers or {}) do
    local rv = R.prepRiver(d)
    if #rv.pts >= 2 then
      W.rivers[#W.rivers + 1] = rv
      for _, c in ipairs(R.crossings(rv, roadX)) do W.crossings[#W.crossings + 1] = c end
    end
  end
  for _, p in ipairs(def.pools or {}) do W.pools[#W.pools + 1] = R.prepPool(p) end
  R.prepWalks(W) -- road7: footbridges over streams (a river's `foot = { { s, len } }`)
  table.sort(W.crossings, function(a, b) return a.z < b.z end)
  -- each crossing's road height target and span (along the road)
  for _, c in ipairs(W.crossings) do
    local rv = c.river
    c.half = (rv.hw + rv.bank) / c.sinA + R.DECK_PAD
    local b = base0(c.z)
    if c.kind == "bridge" then c.target = max(b, c.level + R.CLEAR)
    elseif c.kind == "ford" then c.target = c.level + R.FORD_DIP
    else c.target = min(b, c.level + 2) end
    c.deck = c.kind == "bridge" and { z0 = c.z - c.half, z1 = c.z + c.half, y = c.target + 1.2 } or nil
  end
  return W
end

-- the road's height correction at road z (ramps of RAMP u to each crossing's target)
R.RAMP = 420
function R.baseAdjust(W, z, b)
  local out = b
  for _, c in ipairs(W.crossings) do
    local dz = abs(z - c.z)
    local reach = c.half + R.RAMP
    if dz < reach then
      local t = dz <= c.half and 1 or (1 - sstep(c.half, reach, dz))
      out = out + (c.target - out) * t
    end
  end
  return out
end

-- the deck under a road point (lx, lz): its height or nil
function R.deckAt(W, lx, lz, roadX, roadHalf)
  for _, c in ipairs(W.crossings) do
    local d = c.deck
    if d and lz >= d.z0 and lz <= d.z1 and abs(lx - roadX(lz)) <= (roadHalf or 56) + 6 then return d.y, c end
  end
  for _, wk in ipairs(W.walks or {}) do -- road7: a footbridge (the disc's log bridge) over a stream
    local dx, dz = lx - wk.x, lz - wk.z
    if abs(dx * wk.ax + dz * wk.az) <= wk.len and abs(dx * wk.fx + dz * wk.fz) <= wk.half then return wk.y, wk end
  end
  return nil
end

-- road7: FOOTBRIDGES: a river's `foot = { { s, len } }` -> walkable decks across the stream at s (W.walks)
R.LOG_BRIDGE_LEN = 74 -- the disc's agate.bridge_rail runs 74 u along its x
function R.prepWalks(W)
  for _, rv in ipairs(W.rivers) do
    for _, fb in ipairs(rv.def.foot or {}) do
      local s = tonumber(fb[1] or fb.s) or 0
      local a, b = rv.pts[1], rv.pts[2]
      for k = 1, #rv.pts - 1 do if rv.pts[k + 1][3] >= s then a, b = rv.pts[k], rv.pts[k + 1]; break end end
      if a and b then
        local t = b[3] > a[3] and (s - a[3]) / (b[3] - a[3]) or 0
        local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
        local fx, fz = b[1] - a[1], b[2] - a[2]
        local l = sqrt(fx * fx + fz * fz)
        if l > 1e-6 then
          fx, fz = fx / l, fz / l
          local len = tonumber(fb[2] or fb.len) or (rv.hw * 2 + rv.bank * 1.3)
          local scale = len / R.LOG_BRIDGE_LEN
          W.walks = W.walks or {}
          W.walks[#W.walks + 1] = { x = x, z = z, fx = fx, fz = fz, ax = fz, az = -fx, len = len / 2, half = 11 * scale,
            y = R.level(rv, s) + 3.5, yawDeg = math.deg(math.atan2(fx, fz)), scale = scale, river = rv, fall = rv.def.fall, s = s }
        end
      end
    end
  end
end

-- the water at a road point: class ("deep" | "shallow" | "bank" | "bed" | "pool" | nil), level, river / pool,
-- d, s, side unit (ux, uz)
function R.waterAt(W, lx, lz)
  local best, bc, bl, bd, bs, bux, buz
  for _, rv in ipairs(W.rivers) do
    local d, s, ux, uz = R.nearest(rv, lx, lz)
    if d and (not bd or ((rv.def.arm or best.def.arm) and d - rv.hw < bd - best.hw) or (not rv.def.arm and not best.def.arm and d < bd)) then -- roadkit1: a side arm and its river: the one whose water he is in
      bd, bs, bux, buz, best = d, s, ux, uz, rv
    end
  end
  if best then
    bc = R.classify(best, bd, bs)
    bl = R.level(best, bs)
  end
  for _, p in ipairs(W.pools) do
    local d = R.poolD(p, lx, lz) -- road7: lobed shores
    if d <= p.r and p.level then
      local cls = d <= p.r - R.SHALLOW and "deep" or "shallow"
      if p.islands then -- road7: an island's land (and its wading edge) is not the lake
        local il = R.onIsland(p, lx, lz)
        if il then
          local di = sqrt((lx - il[1]) ^ 2 + (lz - il[2]) ^ 2)
          if di <= (il[3] or 60) then return "bank", p.level, p, d end
          cls = "shallow"
        end
      end
      local dd = sqrt((lx - p.x) ^ 2 + (lz - p.z) ^ 2)
      local ux, uz = dd > 1e-6 and (lx - p.x) / dd or 1, dd > 1e-6 and (lz - p.z) / dd or 0
      return cls, p.level, p, d, nil, ux, uz
    end
  end
  -- ROAD round 2: the SEA (road/RoadSea) where no river / pool answered
  if not bc and W.sea then
    local cls = require("src.colosseum.plus.road.RoadSea").classify(W.sea, W.seaHeight(lx, lz))
    if cls then return cls, W.sea.level, W.sea end
  end
  return bc, bl, best, bd, bs, bux, buz
end

-- push a body of radius r (road units) out of DEEP water toward the near bank (or onto a bridge deck)
function R.pushOut(W, lx, lz, r, roadX, roadHalf)
  local cls, _, rv, d, s, ux, uz = R.waterAt(W, lx, lz)
  if cls ~= "deep" then return lx, lz, false end
  if R.deckAt(W, lx, lz, roadX, roadHalf) then return lx, lz, false end
  if rv and rv.pts then
    local edge = rv.hw - R.SHALLOW + r
    -- the point on the centre line + the edge along the side unit
    local cx, cz = lx - ux * d, lz - uz * d
    local ex, ez = cx + ux * edge, cz + uz * edge
    -- next to a deck: back onto it if that is nearer
    for _, c in ipairs(W.crossings) do
      local dk = c.deck
      if dk and c.river == rv and lz >= dk.z0 - 40 and lz <= dk.z1 + 40 then
        local rx = roadX(lz)
        local lim = (roadHalf or 56) + 6 - r
        local qx = max(rx - lim, min(rx + lim, lx))
        local qz = max(dk.z0, min(dk.z1, lz))
        if (qx - lx) ^ 2 + (qz - lz) ^ 2 < (ex - lx) ^ 2 + (ez - lz) ^ 2 then return qx, qz, true end
      end
    end
    return ex, ez, true
  end
  -- ROAD round 2: the sea: in toward the nearest island's beach
  if rv and rv == W.sea then
    local nx, nz = require("src.colosseum.plus.road.RoadSea").nearestShore(rv, lx, lz, r)
    return nx, nz, (nx ~= lx or nz ~= lz)
  end
  -- a pool: out to its rim (road7: the lobed shore, or the nearer island's shore)
  local p = rv
  if p.islands then
    local bi, bd
    for _, il in ipairs(p.islands) do
      local di = sqrt((lx - il[1]) ^ 2 + (lz - il[2]) ^ 2) - (il[3] or 60)
      if not bd or di < bd then bi, bd = il, di end
    end
    local kx, kz = lx - p.x, lz - p.z
    local rimD = p.r * R.shoreK(p, kx, kz) - sqrt(kx * kx + kz * kz)
    if bi and bd < rimD then
      local dx, dz = lx - bi[1], lz - bi[2]
      local dl = sqrt(dx * dx + dz * dz)
      if dl < 1e-6 then dx, dz, dl = 1, 0, 1 end
      local e = (bi[3] or 60) + R.ISLAND_SHORE - 2 + r
      return bi[1] + dx / dl * e, bi[2] + dz / dl * e, true
    end
  end
  local edge = p.r * R.shoreK(p, ux, uz) - R.SHALLOW + r
  return p.x + ux * edge, p.z + uz * edge, true
end

-- is a road point inside a SURF section (a river's `surf` range or a pool with a `wild` table)?
function R.surfAt(W, lx, lz)
  local cls, _, rv, d, s = R.waterAt(W, lx, lz)
  if not cls then return nil end
  if rv and rv == W.sea then return rv, rv.def end -- ROAD round 2: the whole sea is a SURF section
  if rv and rv.pts then
    local sec = inRanges(rv.surf, s or -1)
    return sec and rv or nil, sec
  end
  return rv, rv and rv.def
end

-- the SURF circles (hm/HmSurf `water` obstacles, road units) along each surf section + one per pool
function R.surfCircles(W)
  local out = {}
  for _, rv in ipairs(W.rivers) do
    if not rv.dry then
      for si, sec in ipairs(rv.surf) do
        local r = rv.hw - 4
        local step = r * 1.1
        local n = 0
        for s = sec[1], sec[2], step do
          -- the sample nearest s
          local p = rv.pts[1]
          for _, q in ipairs(rv.pts) do if q[3] >= s then p = q; break end end
          n = n + 1
          out[#out + 1] = { id = ("%s_surf%d_%d"):format(rv.id, si, n), kind = "water", x = p[1], z = p[2], r = r,
            wild = sec.wild or sec[3], rate = sec.rate or sec[4] or 0.1, road = true }
        end
      end
    end
  end
  for _, p in ipairs(W.pools) do
    if p.def.wild and not (p.lobes or p.islands or p.r > 260) then out[#out + 1] = { id = p.id .. "_surf", kind = "water", x = p.x, z = p.z, r = p.r - 4, wild = p.def.wild, rate = p.def.rate or 0.1, road = true }
    elseif p.def.wild then R.lakeCircles(p, out) end -- road7: a lake: a hex field of circles + a ring along the shore, clear of the islands
  end
  return out
end

-- road7: SURF circles covering a lake (no gap a surfer could land in mid-water; none over an island's land)
R.LAKE_RC, R.LAKE_RING = 100, 78
function R.lakeCircles(p, out)
  local n = 0
  local function clear(x, z, rc)
    for _, il in ipairs(p.islands or {}) do
      if (x - il[1]) ^ 2 + (z - il[2]) ^ 2 < ((il[3] or 60) + R.ISLAND_SHORE + rc + 6) ^ 2 then return false end
    end
    return true
  end
  local function add(x, z, rc)
    n = n + 1
    out[#out + 1] = { id = ("%s_surf%d"):format(p.id, n), kind = "water", x = x, z = z, r = rc, wild = p.def.wild, rate = p.def.rate or 0.1, road = true }
  end
  local rc = R.LAKE_RC
  local sx, sz = rc * 1.5, rc * 1.5 * 0.866
  local reach = p.r * 1.6
  local row = 0
  for z = p.z - reach, p.z + reach, sz do
    row = row + 1
    for x = p.x - reach + ((row % 2) * sx / 2), p.x + reach, sx do
      local dx, dz = x - p.x, z - p.z
      local dd = sqrt(dx * dx + dz * dz)
      if dd + rc + 4 <= p.r * R.shoreK(p, dx, dz) and clear(x, z, rc) then add(x, z, rc) end
    end
  end
  local rr = R.LAKE_RING
  local maxK = 1
  for _, l in ipairs(p.lobes or {}) do maxK = maxK + math.abs(l[2] or 0) end
  local per = p.r * maxK * 2 * math.pi -- (the longest lobe sets the spacing)
  local k = math.max(12, math.ceil(per / (rr * 1.15)))
  for _, inset in ipairs({ 2, rr * 1.3 + 2, rr * 2.6 + 2 }) do -- the shore ring, and two more bridging it to the field
    for i = 0, k - 1 do
      local a = (i + (inset > 2 and 0.5 or 0)) / k * 2 * math.pi
      local ux, uz = math.sin(a), math.cos(a)
      local d = p.r * R.shoreK(p, ux, uz) - rr - inset
      local x, z = p.x + ux * d, p.z + uz * d
      if d > rr and clear(x, z, rr) then add(x, z, rr) end
    end
  end
  -- around each island: two rings hugging its shore
  for _, il in ipairs(p.islands or {}) do
    for ring = 0, 2 do
      local d0 = (il[3] or 60) + R.ISLAND_SHORE + 6 + rr + 0.5 + ring * rr * 1.3 -- (ring 0: just clear of the island's wading edge)
      local kk = math.max(8, math.ceil(d0 * 2 * math.pi / (rr * 1.0)))
      for i = 0, kk - 1 do
        local a = (i + ring * 0.5) / kk * 2 * math.pi
        local x, z = il[1] + math.sin(a) * d0, il[2] + math.cos(a) * d0
        local dx, dz = x - p.x, z - p.z
        if sqrt(dx * dx + dz * dz) + rr <= p.r * R.shoreK(p, dx, dz) and clear(x, z, rr) then add(x, z, rr) end
      end
    end
  end
  return n
end

-- ==== meshes (main thread only) ===========================================================================
-- the water surfaces of a segment: one CmdlMesh (rivers' ribbons + rapids + pools) wearing the disc's water
-- (plus/water/DiscWater), in WORLD units through the segment's frame
R.RIBBON_STEP = 48
local function putV(v, x, y, z, u, w, c)
  local i = #v
  v[i + 1], v[i + 2], v[i + 3] = x, y, z
  v[i + 4], v[i + 5] = u, w
  v[i + 6], v[i + 7], v[i + 8], v[i + 9] = c[1], c[2], c[3], c[4] or 255
  v[i + 10], v[i + 11], v[i + 12] = 0, 1, 0
end

function R.ribbons(seg, W, tileMain, tileRapid)
  local fr = seg.frame
  local main, rapid = {}, {}
  local white = { 255, 255, 255, 255 }
  for _, rv in ipairs(W.rivers) do
    if not rv.dry and rv.length > 0 then
      local n = math.max(2, math.ceil(rv.length / R.RIBBON_STEP))
      local prev
      for i = 0, n do
        local s = rv.length * i / n
        -- the sample + direction at s
        local a, b = rv.pts[1], rv.pts[2]
        for k = 1, #rv.pts - 1 do if rv.pts[k + 1][3] >= s then a, b = rv.pts[k], rv.pts[k + 1]; break end end
        local t = b[3] > a[3] and (s - a[3]) / (b[3] - a[3]) or 0
        local cx, cz = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
        local dx, dz = b[1] - a[1], b[2] - a[2]
        local l = sqrt(dx * dx + dz * dz)
        if l < 1e-6 then dx, dz, l = 0, 1, 1 end
        local nx, nz = -dz / l, dx / l
        local hw = rv.hw + 3
        local y = R.level(rv, s) + 0.4
        local lx1, lz1, lx2, lz2 = cx + nx * hw, cz + nz * hw, cx - nx * hw, cz - nz * hw
        local w1x, w1z = fr:toWorld(lx1, lz1)
        local w2x, w2z = fr:toWorld(lx2, lz2)
        local cur = { w1x, w1z, w2x, w2z, y, s }
        if prev then
          local rap = inRanges(rv.rapids, (s + prev[6]) / 2)
          local function quad(V, tile, yo)
            local v0, v1 = -prev[6] / tile, -s / tile
            local u1, u2 = hw / tile, -hw / tile
            putV(V, prev[1], prev[5] + yo, prev[2], u1, v0, white); putV(V, cur[1], cur[5] + yo, cur[2], u1, v1, white); putV(V, prev[3], prev[5] + yo, prev[4], u2, v0, white)
            putV(V, prev[3], prev[5] + yo, prev[4], u2, v0, white); putV(V, cur[1], cur[5] + yo, cur[2], u1, v1, white); putV(V, cur[3], cur[5] + yo, cur[4], u2, v1, white)
          end
          quad(main, tileMain, 0)
          if rap then quad(rapid, tileRapid, 0.6) end
        end
        prev = cur
      end
    end
  end
  return main, rapid
end

function R.poolVerts(seg, W, tile)
  local fr = seg.frame
  local v = {}
  local white = { 255, 255, 255, 255 }
  for _, p in ipairs(W.pools) do
    if p.level and not p.def.srcOf then -- falls1: a fall's source pool is drawn by road/RoadFalls (one mesh with its neck)
      local n = math.max(72, math.floor(p.r / 9)) -- road7: a lake's wavy shore (water2: round pools too: 40 corners showed)
      local r = p.r + 2
      local cx, cz = fr:toWorld(p.x, p.z)
      local y = p.level + 0.4
      for i = 0, n - 1 do
        local a0, a1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
        -- (road units -> world: the shore factor is read in road units, the frame turns the whole disc)
        local r0 = r * R.shoreK(p, math.sin(a0), math.cos(a0)) + (p.lobes and 6 or 0)
        local r1 = r * R.shoreK(p, math.sin(a1), math.cos(a1)) + (p.lobes and 6 or 0)
        local q0x, q0z = fr:toWorld(p.x + math.sin(a0) * r0, p.z + math.cos(a0) * r0)
        local q1x, q1z = fr:toWorld(p.x + math.sin(a1) * r1, p.z + math.cos(a1) * r1)
        local x1, z1 = q0x, q0z
        local x2, z2 = q1x, q1z
        putV(v, cx, y, cz, cx / tile, cz / tile, white)
        putV(v, x1, y, z1, x1 / tile, z1 / tile, white)
        putV(v, x2, y, z2, x2 / tile, z2 / tile, white)
      end
    end
  end
  return v
end

-- the bridges' decks / rails / piers (ORIGINAL geometry in the Orre palette, RoadGate's box builder)
R.WOOD = { 138, 106, 76 }
R.WOOD_DARK = { 94, 70, 50 }
R.STONE = { 190, 168, 136 }
-- roadkit1 (user 2026-12-31: "Make sure placed bridges and new bridges don't float"): WHAT HOLDS A BRIDGE UP. The posts stood at two places only and
-- went down to one depth; the rail posts over the slopes ended in the air. Now every span has a pair of posts, each down to the DRAWN ground (the
-- 32 u world grid) or the river bed under it and R.SINK into it; a stone footing round its foot; a beam only between two posts that are there.
R.SINK, R.POST_EVERY, R.POST_MIN = 5, 42, 5
function R.drawnGround(seg, lx, lz)
  local wx, wz = seg.frame:toWorld(lx, lz)
  local i, j = floor(wx / 32), floor(wz / 32)
  local u, v = wx / 32 - i, wz / 32 - j
  local function n(a, b) return seg.height(a * 32, b * 32) end
  return (n(i, j) * (1 - u) + n(i + 1, j) * u) * (1 - v) + (n(i, j + 1) * (1 - u) + n(i + 1, j + 1) * u) * v
end
-- -> { { bridge = i | foot = i, row, side, x, z (road units), top, ground, bottom, r } }: pure, tests read it
function R.bridgePosts(seg, W)
  local out = {}
  local half = (seg.roadHalf or 56) + 6
  local function add(t, x, z, top, rad)
    -- the lowest ground under its foot (it stands on a slope)
    local g = math.huge
    for _, q in ipairs({ { 0, 0 }, { rad, 0 }, { -rad, 0 }, { 0, rad }, { 0, -rad } }) do g = min(g, R.drawnGround(seg, x + q[1], z + q[2])) end
    if top - g < R.POST_MIN then return end -- (the deck lies on the ground here)
    t.x, t.z, t.top, t.ground, t.bottom, t.r = x, z, top, g, g - R.SINK, rad
    out[#out + 1] = t
  end
  for ci, c in ipairs(W.crossings) do
    local dk = c.deck
    if dk then
      local n = max(3, math.ceil((dk.z1 - dk.z0) / R.POST_EVERY))
      for i = 0, n do
        local zz = dk.z0 + 8 + i * (dk.z1 - dk.z0 - 16) / n
        for _, side in ipairs({ -1, 1 }) do add({ bridge = ci, row = i, side = side }, seg.roadX(zz) + side * (half - 6), zz, dk.y - 7, 4.4) end
      end
    end
  end
  for wi, w in ipairs(W.walks or {}) do
    for i = -2, 2 do
      local al = i / 2 * (w.len - 7)
      for _, side in ipairs({ -1, 1 }) do local ac = side * w.half * 0.62; add({ foot = wi, row = i, side = side }, w.x + w.ax * al + w.fx * ac, w.z + w.az * al + w.fz * ac, w.y - 2.4, 1.9) end
    end
  end
  return out
end
function R.bridgeVerts(seg, W)
  local G = require("src.colosseum.plus.road.RoadGate")
  local fr = seg.frame
  local B = { v = {}, n = 0 }
  local half = (seg.roadHalf or 56) + 6
  for _, c in ipairs(W.crossings) do
    local dk = c.deck
    if dk then
      local z0, z1 = dk.z0, dk.z1
      local yaw = math.atan2(seg.roadX(c.z + 20) - seg.roadX(c.z - 20), 40)
      local x = seg.roadX(c.z)
      local len = (z1 - z0) / 2
      -- the deck (planks across) at the deck height
      local planks = math.max(4, math.floor((z1 - z0) / 14))
      for i = 0, planks - 1 do
        local zz = z0 + (i + 0.5) * (z1 - z0) / planks
        local shade = (i % 3 == 0) and 0.9 or 1
        G.box(B, fr, seg.roadX(zz), zz, dk.y - 2.4, dk.y - 0.2, half, (z1 - z0) / planks / 2 - 0.4,
          { R.WOOD[1] * shade, R.WOOD[2] * shade, R.WOOD[3] * shade }, yaw)
      end
      -- two stringers under the deck, rails and posts on both sides
      for _, side in ipairs({ -1, 1 }) do
        G.box(B, fr, x + side * (half - 4), c.z, dk.y - 7, dk.y - 2.4, 3, len, R.WOOD_DARK, yaw)
        G.box(B, fr, x + side * (half + 1.5), c.z, dk.y + 9, dk.y + 11, 1.4, len, R.WOOD, yaw)
        G.box(B, fr, x + side * (half + 1.5), c.z, dk.y + 4, dk.y + 5.4, 1.1, len, R.WOOD, yaw)
        local posts = math.max(3, math.floor((z1 - z0) / 40))
        for i = 0, posts do
          local zz = z0 + i * (z1 - z0) / posts
          G.box(B, fr, seg.roadX(zz) + side * (half + 1.5), zz, dk.y - 2, dk.y + 12, 1.8, 1.8, R.WOOD_DARK, yaw)
        end
      end
      -- stone abutments at both ends
      for _, zz in ipairs({ z0 + 6, z1 - 6 }) do
        local low = c.level - 6
        for q = -4, 4 do for _, e in ipairs({ -7, 7 }) do low = min(low, R.drawnGround(seg, seg.roadX(zz) + q * (half + 4) / 4, zz + e) - 4) end end -- roadkit1: down to the ground all along
        G.box(B, fr, seg.roadX(zz), zz, low, dk.y - 2.4, half + 4, 7, R.STONE, yaw)
      end
    end
  end
  -- the posts, their footings, the beams between pairs
  local pair = {}
  for _, p in ipairs(R.bridgePosts(seg, W)) do
    local c = p.bridge and W.crossings[p.bridge]
    local w = p.foot and W.walks[p.foot]
    local yaw = c and math.atan2(seg.roadX(c.z + 20) - seg.roadX(c.z - 20), 40) or math.atan2(w.fx, w.fz)
    G.box(B, fr, p.x, p.z, p.bottom, p.top, p.r, p.r, c and R.WOOD_DARK or R.WOOD_DARK, yaw)
    local f = p.r * 1.75
    G.box(B, fr, p.x, p.z, p.bottom, p.ground + (c and 3.2 or 1.4), f, f, R.STONE, yaw + 0.35)
    if c then G.box(B, fr, p.x, p.z, p.bottom, p.ground + 6.2, p.r * 1.3, p.r * 1.3, R.STONE, yaw) end
    local k = (p.bridge and "b" or "f") .. (p.bridge or p.foot) .. ":" .. p.row
    local o = pair[k]
    if o then
      local len = sqrt((p.x - o.x) ^ 2 + (p.z - o.z) ^ 2) / 2
      local mx, mz = (p.x + o.x) / 2, (p.z + o.z) / 2
      local by = math.atan2(p.x - o.x, p.z - o.z)
      G.box(B, fr, mx, mz, p.top - (c and 4 or 1.6), p.top, c and 3.4 or 1.2, len + (c and 6 or 2), R.WOOD_DARK, by)
      local low = max(p.ground, o.ground)
      if c and p.top - low > 26 then G.box(B, fr, mx, mz, low + (p.top - low) * 0.45, low + (p.top - low) * 0.45 + 3.4, 2, len, R.WOOD, by) end
    else pair[k] = p end
  end
  return B.v
end

-- the water mesh + the bridge mesh of a segment (nil parts when there is nothing / no disc water)
function R.meshes(f, seg)
  local W = seg.water
  if not W or (#W.rivers == 0 and #W.pools == 0 and not W.sea) then return {} end
  local out = {}
  local DW = require("src.colosseum.plus.water.DiscWater")
  local seaObj -- road5: the open sea as one water body (plus/water/SeaSurface: depth colour, the disc's ripple, waves, sky, foam, fog)
  if W.sea then local okS, so = pcall(require("src.colosseum.plus.water.SeaSurface").build, f, seg, { low = require("src.colosseum.plus.road.RoadVista").low() }); if okS and so then seaObj = so; out.waters = { require("src.colosseum.plus.water.SeaSurface").wrap(so) }; out.water = out.waters[1]; out.sea = so else out.seaWhy = tostring(so) end end
  if W.sea and not seaObj then -- ROAD round 2: the open sea wears the disc's pool water (Phenac's, animated)
    local cm, why = DW.build(f, { { verts = require("src.colosseum.plus.road.RoadSea").verts(seg, DW.SPECS.pool.tile), water = "pool" } })
    out.waters = out.waters or {}
    if cm then out.waters[#out.waters + 1] = cm; out.water = cm else out.waterWhy = why end
  end
  local main, rapid = R.ribbons(seg, W, DW.SPECS.river.tile, DW.SPECS.rapids.tile)
  local pools = R.poolVerts(seg, W, DW.SPECS.pool.tile)
  -- one CmdlMesh per water look: a mesh plays one material clock (the rapids run faster than the river)
  out.waters = out.waters or {}
  for _, pt in ipairs({ { main, "river" }, { rapid, "rapids" }, { pools, "pool" } }) do
    if #pt[1] > 0 then
      local cm, why = require("src.colosseum.plus.water.PoolWater1").build(f, pt[1], pt[2], DW.SPECS[pt[2]].tile, seg) -- water2: the sea's water, running (nil: the disc's)
      if not cm then cm, why = DW.build(f, { { verts = pt[1], water = pt[2] } }) end
      if cm then out.waters[#out.waters + 1] = cm; out.water = out.water or cm else out.waterWhy = why end
    end
  end
  do local okF, eF = pcall(require("src.colosseum.plus.road.RoadFalls").meshes, f, seg, out); if not okF then out.fallsErr = tostring(eF) end end -- road7: the waterfalls' sheets (road/RoadFalls)
  local bv = R.bridgeVerts(seg, W)
  if #bv > 0 then
    local Cmdl = require("src.colosseum.CmdlFormat")
    local bytes = Cmdl.build({ meshes = { { verts = bv, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
    local ok, cm = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes)
    if ok then out.bridges = cm end
  end
  return out
end

return R
