-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, CPLUS-ROADS-16 (2026-12-24, tag "-- roads16"): TUNNELS and WALK-IN CAVES on the roads WITHOUT
-- canyons (and on R7 / R12 / R13, whose canyon spots are taken by buildings or too low): BUILD-11's bores
-- (road/RoadBore11) set into a ROCK OUTCROP beside the road. Same bore records, carve, shell, walls, cutaway and camera as
-- BUILD-11; new here:
--   * PLAN (one call at the end of RoadBore11.choose): scan the road every M.STEP u outside its canyons and end plazas,
--     both sides (seeded order). Where the land already rises (a hill / mesa / outcrop face within M.REACH of the road)
--     the mouth goes at that face's foot; else at a seeded spot M.OPEN_D off the road. A bore takes the spot only when
--     its whole outcrop footprint keeps clear of the road, the room's people / finds / props / doors, stops, flats,
--     pools, rivers, camps, jump sites and ROAD-HM gates (BUILD-11's keep circles), the walk in from the shoulder is
--     walkable, it stays inside the streamed chunks, and it is >= M.SPACING from every other bore.
--   * THE OUTCROP (pure terrain, RoadBore11.install's "-- roads16" lines; also in the terrain worker): a knoll raised
--     round the bore - a rounded-square footprint with a jagged outline, a steep front face the bore's arch opens in,
--     steep flanks (rock by their steepness, and the top kind = rock), an uneven top. It merges with the land (max),
--     so a bore at a real hill just tops the hill up. It belongs to the UNCUT land (BUILD-11's lid / roof probes see it),
--     then the slot / hollow / chamber are carved out of it as in a canyon wall. A tunnel's hollow sits inside the
--     outcrop's ring (open sky, walled in all round). Footprint numbers are written on the bore (b.k16, plain data).
-- Pure (no love.*).

local M = {}
M.ON = true
M.MAX = 3          -- outcrop bores per road
M.CANYON_ENOUGH = 2 -- a road with this many canyon bores (R3 / R4 / R9) gets no outcrop bores
M.STEP = 260       -- scan step along the road (u)
M.SPACING = 1700   -- min z distance to any other bore (u)
M.FOOT_H = 34      -- a hill's foot: land at most this over the road's base
M.FACE_RUN = 420   -- a real face rises a roof high within this run from its foot (u)
M.REACH = 1100     -- a face's foot at most this far from the road's centre
M.OPEN_D = 420     -- no face: the mouth this far from the road's centre (+ up to 160, seeded)
M.NEAR = 260       -- the mouth at least this far from the road's centre
M.ROAD_CLEAR = 150 -- the outcrop's foot at least this far from the road's edge
M.H = 215          -- outcrop height over the road's base (u)
M.PAD = 170        -- outcrop rock round a cave's chamber (u)
M.PAD_T = 240      -- outcrop rock round a tunnel's hollow (u): its ring stands > 120 over the hollow floor
M.VERIFY = true    -- check each chosen spot on the real carved terrain (M.verify)
M.why = {}
M.err = nil
M.stats = { scanned = 0, faces = 0, placed = 0, raised = 0 }

local floor, sqrt, abs, min, max, cos, sin, pi, atan2 = math.floor, math.sqrt, math.abs, math.min, math.max, math.cos, math.sin, math.pi, math.atan2
local function sstep(e0, e1, x) local t = (x - e0) / (e1 - e0); if t < 0 then t = 0 elseif t > 1 then t = 1 end; return t * t * (3 - 2 * t) end

local function segDist(px, pz, ax, az, bx, bz)
  local vx, vz = bx - ax, bz - az
  local L2 = vx * vx + vz * vz
  local t = L2 > 0 and ((px - ax) * vx + (pz - az) * vz) / L2 or 0
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  local dx, dz = px - (ax + vx * t), pz - (az + vz * t)
  return sqrt(dx * dx + dz * dz)
end

-- ---- the outcrop (pure) ------------------------------------------------------------------------------------------------
-- footprint along the bore: s from the face (sA) to past the chamber / hollow (sB); half width W; height H
function M.footprint(B, b)
  local sA = 0
  local sB, W
  if b.kind == "tunnel" then
    sB = B.centreS(b) + b.hr + M.PAD_T
    W = b.hr + M.PAD_T
  else
    sB = B.endS(b) + M.PAD
    W = b.cr + M.PAD
  end
  local cs, hs = (sA + sB) / 2, (sB - sA) / 2
  b.k16 = { cs = floor(cs), hs = floor(hs), W = floor(W), H = M.H }
  return b.k16
end

-- the outcrop's rounded-square radius at (s, u) (1 = the outline, < 1 inside), jagged by angle
function M.radius(b, s, u)
  local k = b.k16
  if not k then return 99 end
  local ds, du = (s - k.cs) / k.hs, u / k.W
  local r = (ds ^ 4 + du ^ 4) ^ 0.25
  local a = atan2(du, ds)
  local sd = b.seed or 1
  return r * (1 + 0.07 * sin(a * 3 + sd) + 0.045 * sin(a * 7 + sd * 1.7) + 0.025 * sin(a * 13 + sd * 2.3))
end

-- 0 outside .. 1 on the top (steep flanks: a butte, rock by its steepness)
function M.t(b, s, u)
  local r = M.radius(b, s, u)
  if r >= 1.04 then return 0 end
  return sstep(1.04, 0.88, r)
end

-- 0 on the bore's carved floor / walls .. 1 clear of them (RoadBiome's relief is scaled by it: s.boreMask)
function M.mask(B, b, rx0, lx, lz)
  local s, u = B.su(b, rx0, lx, lz)
  local sE = B.endS(b)
  local m = 1
  if s > -130 and s < sE + 110 then
    local w = (s <= sE) and B.width(b, max(0, s)) or 0
    local e = w + B.EDGE
    local k = sstep(e + 10, e + B.WALL + 60, abs(u))
    k = max(k, 1 - sstep(-130, -60, s))
    if b.kind == "cave" then k = max(k, sstep(sE + 30, sE + 110, s)) end
    m = min(m, k)
  end
  if b.kind == "tunnel" then
    local ds = s - B.centreS(b)
    local r = sqrt(ds * ds + u * u)
    m = min(m, sstep(b.hr + 20, b.hr + 160, r))
  end
  return m
end

-- the raised land (relative relief h at road point lx, lz -> h)
function M.raise(b, rx0, lx, lz, h)
  local k = b.k16
  if not k then return h end
  local s, u = (lx - rx0) * b.side - b.d0, lz - b.z
  local t = M.t(b, s, u)
  if t <= 0 then return h end
  -- the way in: nothing of the outcrop in front of the mouth (its jagged foot would stand across the walk in); the face
  -- rises at the mouth itself
  if s < 70 then
    local cw = b.hw + 14 + 40 + 50
    local inC = 1 - sstep(cw, cw + 60, abs(u))
    if inC > 0 then t = t * (1 - inC * (1 - sstep(-20, 70, s))) end
  end
  local sd = b.seed or 1
  local top = k.H * (0.88 + 0.08 * sin(s / 67 + sd) * cos(u / 53 + sd * 0.7) + 0.05 * sin((s + u) / 23 + sd * 3))
  local v = top * t
  if v > h then return v end
  return h
end

-- the outcrop's top reads as rock (Terrain kind), not as the road's grass / sand
function M.rock(b, rx0, lx, lz, B)
  if not b.k16 then return false end
  local s, u = (lx - rx0) * b.side - b.d0, lz - b.z
  if M.t(b, s, u) <= 0.45 then return false end
  if B and M.mask(B, b, rx0, lx, lz) < 0.5 then return false end -- (the carved floors keep the road's own ground: a hollow's open floor is not rock)
  return true
end

-- does a square plot (centre x, z, half size P, road units) touch an outcrop of segment def? (OutpostVisit.ownSpot: a
-- visited base claimed off the lots never stands in the rock - it takes a free lot instead)
function M.plotHits(def, x, z, P)
  local list = def and def.bores11
  if type(list) ~= "table" then return false end
  local roadX
  for _, b in ipairs(list) do
    if b.k16 and abs(z - b.z) < max(b.k16.hs, b.k16.W) * 1.3 + P + 400 then
      local rx0 = b.rx0
      if not rx0 then
        if not roadX then roadX = require("src.colosseum.plus.road.Terrain").curve(def.curve or { { 0, 0 } }) end
        rx0 = roadX(b.z)
      end
      for _, q in ipairs({ { 0, 0 }, { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 }, { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
        local px, pz = x + q[1] * P, z + q[2] * P
        if M.radius(b, (px - rx0) * b.side - b.d0, pz - b.z) < 1.1 then return true end
      end
    end
  end
  return false
end

-- ---- plan --------------------------------------------------------------------------------------------------------------
function M.make(B, segId, idx, kind, z, sd, d0, seed)
  local b = { id = "b11_" .. tostring(segId or "r"):lower() .. "_h" .. idx, kind = kind, z = floor(z), side = sd,
    d0 = floor(d0), hw = B.HW, ceil = B.CEIL, seed = (idx * 7 + seed) % 97 + 1, hill16 = true }
  if kind == "tunnel" then b.len = 170 + 150 + 120; b.hr = B.HOLLOW_R else b.len = 170 + 140; b.cr = B.CHAMBER_R; b.hw = B.HW - 8 end
  M.footprint(B, b)
  return b
end

-- does bore b fit? -> true | false, why. probeRel = the uncut land (without this outcrop)
function M.fits(B, b, rx, C, probeRel, roadX, limX, limXn, roadHalf)
  local k = b.k16
  -- the footprint's outline samples (and its middle)
  local pts = {}
  for i = 0, 23 do
    local a = i / 24 * 2 * pi
    local c, s = cos(a), sin(a)
    local e = (abs(c) ^ 4 + abs(s) ^ 4) ^ -0.25 -- (the rounded square's outline at this angle)
    pts[#pts + 1] = { k.cs + k.hs * c * e * 1.08, k.W * s * e * 1.08 }
  end
  for _, p in ipairs(pts) do
    local x, z = B.at(b, rx, p[1], p[2])
    if x > limX or x < limXn then return false, "edge" end
    if abs(x - roadX(z)) < roadHalf + M.ROAD_CLEAR then return false, "road" end
  end
  -- keeps: nothing of the room inside the outcrop (+ the keep's own radius) or on the walk in
  local ax, az = B.at(b, rx, -M.NEAR * 0.5, 0)
  local mx, mz = B.at(b, rx, 0, 0)
  for _, kk in ipairs(C) do
    local s, u = (kk[1] - rx) * b.side - b.d0, kk[2] - b.z
    local r = M.radius(b, s, u)
    local reach = 1.12 + kk[3] / max(k.hs, k.W)
    if r < reach then return false, ("keep %.0f,%.0f r%.0f"):format(kk[1], kk[2], kk[3]) end
    if segDist(kk[1], kk[2], ax, az, mx, mz) < kk[3] + b.hw then return false, ("keep(walk) %.0f,%.0f"):format(kk[1], kk[2]) end
  end
  -- the floor's start (as BUILD-11): the lowest land between the foot and the slot
  local hm = B.FLOOR
  for sv = -30, 140, 10 do hm = min(hm, probeRel(B.at(b, rx, sv, 0))) end
  b.fm = floor(max(-60, hm))
  -- the outcrop stands on land no higher than its own top (it must not bury a taller ridge's shape oddly) and no lower
  -- than a gentle dip (no floating face over a gully)
  local lo, hi = 1e9, -1e9
  for _, p in ipairs(pts) do
    local h = probeRel(B.at(b, rx, p[1] * 0.85 + k.cs * 0.15, p[2] * 0.85))
    lo, hi = min(lo, h), max(hi, h)
  end
  if lo < -70 then return false, ("dip %.0f"):format(lo) end
  if hi > k.H + 60 then return false, ("ridge %.0f"):format(hi) end
  -- the walk in: from the road's shoulder to the mouth, no step steeper than ~45 deg
  local prev
  for d = (roadHalf or 60) + 40, b.d0 + 10, 20 do
    local h = probeRel(rx + b.side * d, b.z)
    if prev and abs(h - prev) > 20 then return false, ("approach step at %d"):format(d) end
    prev = h
  end
  return true
end

-- the carved result, checked on the REAL terrain (a segment built with just this bore): the walk in from the shoulder
-- (natural land <= 20 u per 16 u, the bore's floor <= 8), the floor at the road's grade under the roof and in the
-- hollow / chamber, the slot's walls over the ceiling on both sides, the outcrop walled in all round. -> true | false, why
function M.verify(B, b, seg, roadX)
  local T = require("src.colosseum.plus.road.Terrain")
  local def = {}
  for k, v in pairs(seg) do def[k] = v end
  def.bores11 = { b }
  def.offroadKeep = {} -- (the road's own keep circles + this bore's, as the final segment will have them)
  for i, k in ipairs(seg.offroadKeep or {}) do def.offroadKeep[i] = k end
  B.keepOut(def, roadX)
  local okS, s = pcall(T.segment, def)
  b.rx0, b.r0, b.r1 = nil, nil, nil
  if not okS or not s then return false, "segment " .. tostring(s) end
  if s.bores11Spans0 then s.bores11Spans0() end
  local r0, r1 = b.r0, b.r1
  b.rx0, b.r0, b.r1 = nil, nil, nil -- (the real segment works them out again)
  if not (r0 and r1) then return false, "no roof" end
  local rx0 = s.roadX(b.z)
  local base = s.base(b.z)
  local last
  for sv = -(b.d0 - 80), B.centreS(b), 16 do
    local y = s.heightL(B.at(b, rx0, sv, 0))
    if last and abs(y - last) > ((sv <= 0) and 20 or 8) then return false, ("step at s %d (%.0f)"):format(sv, y - last) end
    last = y
  end
  local mid = (r0 + r1) / 2
  local fy = s.heightL(B.at(b, rx0, mid, 0))
  if abs(fy - (base + B.FLOOR)) >= 8 then return false, ("floor %.0f"):format(fy - base) end
  local e = B.width(b, mid) + B.EDGE
  for _, sg in ipairs({ 1, -1 }) do
    if s.heightL(B.at(b, rx0, mid, sg * (e + B.WALL + 30))) - fy <= b.ceil + 10 then return false, "low slot wall " .. sg end
  end
  local cy = s.heightL(B.at(b, rx0, B.centreS(b), 0))
  if abs(cy - (base + B.FLOOR)) >= 10 then return false, ("end floor %.0f"):format(cy - base) end
  local R = (b.kind == "tunnel") and (b.hr + 160) or (b.cr + 80)
  for i = 0, 15 do
    local a = i / 16 * 2 * pi
    if cos(a) > -0.6 then
      local h = s.heightL(B.at(b, rx0, B.centreS(b) + R * cos(a), R * sin(a))) - cy
      if h <= 120 then return false, ("open rim %.0f at %d"):format(h, i) end
    end
  end
  return true
end

-- the outcrop bores of a road, appended to `out` (RoadBore11.choose's last line). C = its keep circles.
function M.choose(B, room, seg, roadX, probeRel, out, C, seed)
  local ok, err = pcall(function()
    M.why = {}
    M.stats = { scanned = 0, faces = 0, placed = 0, raised = 0 }
    M.err = nil
    if #out >= B.MAX then return end
    -- the player's own base on this road (a claim may stand off the lots): no outcrop over its plot
    local C2 = {}
    for i, c in ipairs(C) do C2[i] = c end
    pcall(function()
      local OPm = package.loaded["src.colosseum.plus.outpost.Outpost"]
      local o = OPm and OPm.state and OPm.state()
      local bs = o and o.bases and o.bases[B.roomKey(seg)]
      if bs and type(bs.x) == "number" then C2[#C2 + 1] = { bs.x, bs.z, (tonumber(bs.plot) or 96) * 1.45 + 60 } end
    end)
    C = C2
    local ch = seg.chunks or {}
    local zBase = (ch.z0 or 0) * 2048
    local len = seg.length or (((ch.z1 or 9) + 1) - (ch.z0 or 0)) * 2048
    local limX = ((ch.x1 or 1) + 1) * 2048 - 400
    local limXn = (ch.x0 or -2) * 2048 + 400
    local roadHalf = 60
    local canyons = type(seg.canyons) == "table" and seg.canyons or {}
    local function inCanyon(z)
      for _, c in ipairs(canyons) do
        local z0, z1 = tonumber(c[1] or c.z0) or 0, tonumber(c[2] or c.z1) or 0
        if z > z0 - 500 and z < z1 + 500 then return true end
      end
      return false
    end
    if seg.sea then return end -- (the sea route: islands, no outcrops)
    local need0 = B.CEIL + 14
    -- a road whose canyons already hold M.CANYON_ENOUGH bores keeps just those; else up to M.MAX outcrop bores, one per
    -- equal stretch of the road (searched outward from the stretch's middle, so they spread along the whole road)
    if #out >= M.CANYON_ENOUGH then return end
    local want = min(M.MAX, B.MAX - #out)
    local n = 0
    local zs = {}
    local lo, hi = zBase + 1700, zBase + len - 1700
    if hi <= lo then return end
    local part = (hi - lo) / want
    for i = 1, want do
      local mid = lo + part * (i - 0.5) + ((seed * (i + 3)) % 200) - 100
      local reach = part / 2
      for j = 0, floor(reach / M.STEP) do
        for _, sg in ipairs(j == 0 and { 1 } or { 1, -1 }) do
          local zz = mid + sg * j * M.STEP
          if zz >= lo and zz <= hi then zs[#zs + 1] = { zz, i } end
        end
      end
    end
    local done = {}
    for ki, zi in ipairs(zs) do
      local z, stretch = zi[1], zi[2]
      local k = ki
      local spaced = not done[stretch] and n < want and #out < B.MAX
      for _, o in ipairs(out) do if abs(o.z - z) < M.SPACING then spaced = false end end
      if spaced and not inCanyon(z) then
        M.stats.scanned = M.stats.scanned + 1
        local rx = roadX(z)
        local side0 = (B.hash(500 + k, seed) < 0.5) and -1 or 1
        local placed = false
        for _, sd in ipairs({ side0, -side0 }) do
          if not placed then
            -- a real face (hill / mesa / outcrop) near the road -> the mouth at its foot; else an open spot
            local dFoot, dWall
            for d = M.NEAR, M.REACH + M.FACE_RUN, 20 do
              local h = probeRel(rx + sd * d, z)
              if h <= M.FOOT_H then dFoot = d end
              if h >= need0 then dWall = d; break end
            end
            local cands = {}
            if dWall and dFoot and dWall - dFoot <= M.FACE_RUN and dFoot <= M.REACH then
              M.stats.faces = M.stats.faces + 1
              cands[#cands + 1] = max(M.NEAR, dFoot - 30)
            end
            cands[#cands + 1] = M.OPEN_D + floor(160 * B.hash(900 + k, seed))
            local first = (B.hash(700 + k, seed) < 0.5) and "tunnel" or "cave"
            for _, d0 in ipairs(cands) do
              for _, kind in ipairs({ first, first == "tunnel" and "cave" or "tunnel" }) do
                if not placed then
                  local b = M.make(B, seg.id, k, kind, z, sd, d0, seed)
                  local fit, why = M.fits(B, b, rx, C, probeRel, roadX, limX, limXn, roadHalf)
                  if fit and M.VERIFY then fit, why = M.verify(B, b, seg, roadX) end
                  if fit then
                    out[#out + 1] = b; placed = true; n = n + 1; done[stretch] = true
                    M.stats.placed = M.stats.placed + 1
                  elseif #M.why < 120 then
                    M.why[#M.why + 1] = ("%s z%d side%d d0 %d %s"):format(b.id, b.z, sd, b.d0, tostring(why))
                  end
                end
              end
            end
          end
        end
      end
    end
  end)
  if not ok then M.err = tostring(err) end
  return out
end

return M
