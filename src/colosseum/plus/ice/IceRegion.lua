-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ NORTHERN ICE REGION, round 1 (user 2026-12-17: "Above AGATE on the map create a NEW AREA, which you're told about
-- AFTER BEATING THE GAME in a MAIN QUEST, that is an ICE BIOME to the NORTH of Agate"). COLOSSEUM_PLUS.md 15.23.
--
-- The runtime of THE NORTHREACH (the road room plus:ice_road, R15 THE FROSTLINE ROAD; its `ice` table in road units):
--   * the WAY IN: Agate's map edge (the field's openMap, after road/RoadNet's own wrap) asks FROSTLINE ROAD / OTHER ROADS /
--     STAY once RANGER HILDE has opened the road (+ flag ice.asked); FROSTLINE ROAD loads the road at its Agate end, on the
--     bike, as a DRIVE does. RoadNet.between never picks this road (its `b` names Agate only for validation); the far gate
--     is shut (RoadPatch.gateAt), its impostor / vista / gate mesh left out (RoadVista.build, RoadGate.build wrapped).
--   * the LOOK (ORIGINAL geometry and shaders made at run time - the disc has no snow or ice): FROZEN LAKES (glossy sheets with
--     cracks, snow rims), ICE CLIFFS (faceted blue faces, snow shelves), FROZEN WATERFALLS (fluted ice columns, icicles, an ice
--     apron), GLACIERS (a tongue with the cavern's dark mouth, the great wall at the road's end), crystal clusters, snow drifts,
--     snow-capped rocks; colliders for the cliffs / glaciers; a COLD light (snow-bright ambient, blue shade) past the snowline.
--   * the WEATHER: falling SNOW past the snowline (camera-centred flakes), and BLIZZARDS on a deterministic schedule (the
--     weather system's WeatherSchedule with this region's own record: seeded by the + save, ~6 min storms): flakes x4 and
--     driven sideways, a white screen layer of wind-scrolled original noise, the fog pulled in, the disc's wind ambience song
--     and gust; battles started in a blizzard begin in permanent HAIL (battle/Weather1.fieldProvider wrapped); HUD "BLIZZARD".
--   * the NIGHT sky: an AURORA (animated curtains, additive) over the road's own sky (RoadSky.draw wrapped).
--   * ICE underfoot: on a frozen lake Wes SLIDES (momentum: he keeps going and turns slowly); the bike loses grip there.
-- Installed by PlusBoot's "-- ice" line; nothing runs outside a COLOSSEUM+ session or off this road. No disc data.

local M = {}
M.OFF = false
M.ROAD = "plus:ice_road"
M.AREA = "R15_NORTHREACH"
-- the BLIZZARD schedule (WeatherSchedule.window / at with this record: the save's weather seed + play clock)
M.STORM = { chance = 0.55, min = 300, max = 420, slot = 1500, rampIn = 30, rampOut = 40, phase = 200, gap = 420 }
M.BATTLE_MIN = 0.5            -- blizzard strength from which a battle starts in HAIL
M.SLIDE_GRIP = 1.5            -- how fast the slide's velocity turns toward the walk's (1/s)
M.SLIDE_KEEP = 0.55           -- the glide's decay (1/s) with nothing held
M.FLAKES = { 520, 1600 }      -- flakes: calm snow, full blizzard (MEDIUM); LOW quarter
M.FLAKE_R = 360               -- the flakes' box half-size round the eye (u)
M.SNOW_BLEND = 900            -- the snowline's blend (u)
M.FALLS1 = os.getenv("FALLS1OFF") ~= "1" -- falls1: each frozen fall hangs from its cliff's top edge, fed by a FROZEN POOL on a flat terrace of the shelf (FALLS1OFF=1: as before)
M.state = nil
M.cur = nil
M.stats = { builds = 0, tris = 0, colliders = 0, draws = 0, slides = 0, choices = 0, drives = 0, blizzardFrames = 0, aurora = 0,
  hail = 0, lights = 0, gateHeld = 0, betweenSkips = 0, buildMs = 0, drawMs = 0 }

local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi
local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end
M.sstep = sstep
local function hash(i, seed)
  local h = (i * 73856093 + (seed or 1) * 19349663 + 83492791) % 2147483647
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
M.hash = hash
local function vnoise(x, z, cell, seed)
  local fx, fz = x / cell, z / cell
  local ix, iz = floor(fx), floor(fz)
  local tx, tz = fx - ix, fz - iz
  tx, tz = tx * tx * (3 - 2 * tx), tz * tz * (3 - 2 * tz)
  local function hh(a, b) return hash(a * 7919 + b * 104729, seed) end
  local a, b, c, d = hh(ix, iz), hh(ix + 1, iz), hh(ix, iz + 1), hh(ix + 1, iz + 1)
  return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * tz
end
M.vnoise = vnoise

local function session() return M.session end
local function isIce(st) return st and st.isSegment and st.rec and st.rec.name == M.ROAD end
M.isIce = isIce

-- ---- pure: the region's data ----------------------------------------------------------------------------------
-- the snow's share at road z (0 in the forest .. 1 past the snowline)
function M.snowAt(ice, z) return sstep((ice.snowline or 0) - M.SNOW_BLEND, (ice.snowline or 0) + M.SNOW_BLEND * 0.3, z) end

-- a lake's radius toward a direction (lobed shore, deterministic)
function M.lakeR(L, a)
  local s = L.seed or 1
  local lob = L.lobes or 0.15
  return L.r * (1 + lob * (0.55 * sin(3 * a + s) + 0.3 * sin(5 * a + s * 2.3) + 0.15 * sin(9 * a + s * 0.7)))
end
-- the lake a road point is on (inside its lobed shore, `pad` u in), or nil
function M.lakeAt(ice, x, z, pad)
  for _, L in ipairs(ice and ice.lakes or {}) do
    local dx, dz = x - L.x, z - L.z
    local d = sqrt(dx * dx + dz * dz)
    if d < L.r * 1.4 then
      local a = math.atan2(dz, dx)
      if d <= M.lakeR(L, a) - (pad or 0) then return L, d end
    end
  end
  return nil
end

-- the blizzard at clock t (seed: the + save's weather seed) -> strength 0..1, the schedule record
function M.blizzard(seed, t)
  local Sched = require("src.colosseum.plus.weather.WeatherSchedule")
  local r = Sched.at(seed, M.AREA, t, M.STORM)
  return r.strength or 0, r
end

-- one slide step (pure): v = the ice velocity, u = the walk's velocity this frame (u/s) -> new v
function M.slideStep(vx, vz, ux, uz, dt)
  local moving = (ux * ux + uz * uz) > 1
  if moving then
    local k = min(1, M.SLIDE_GRIP * dt)
    vx, vz = vx + (ux - vx) * k, vz + (uz - vz) * k
    -- never slower than the walk's own push along its direction (setting off keeps its pace)
  else
    local k = max(0, 1 - M.SLIDE_KEEP * dt)
    vx, vz = vx * k, vz * k
  end
  return vx, vz
end

-- spots of a scatter (crystals / drifts / rocks): deterministic, off the road, the lakes, the flats, the cliffs and glaciers
function M.scatter(ice, segDef, spec, roadX)
  local out = {}
  if type(spec) ~= "table" then return out end
  local n, seed, keep = spec.n or 0, spec.seed or 7, spec.keep or 200
  local tries, i = 0, 0
  local ch = segDef and segDef.chunks or { x0 = -2, x1 = 1 }
  local xr = (ch.x1 + 1) * 2048 - 300
  while #out < n and tries < n * 12 do
    tries = tries + 1
    i = i + 1
    local z = (spec.z0 or 0) + hash(i * 3, seed) * ((spec.z1 or 0) - (spec.z0 or 0))
    local side = hash(i * 3 + 1, seed) < 0.5 and -1 or 1
    local rx = roadX and roadX(z) or 0
    local x = rx + side * (keep + hash(i * 3 + 2, seed) ^ 1.3 * (xr - keep))
    local ok = abs(x) < xr
    if ok and M.lakeAt(ice, x, z, -60) then ok = false end
    for _, fl in ipairs(ok and segDef and segDef.flats or {}) do if (fl.x - x) ^ 2 + (fl.z - z) ^ 2 < (fl.r + 80) ^ 2 then ok = false; break end end
    for _, c in ipairs(ok and ice.cliffs or {}) do
      local a = math.rad(c.f or 90)
      local fx, fz = sin(a), cos(a)
      local along = (x - c.x) * fz - (z - c.z) * fx
      local out_ = (x - c.x) * fx + (z - c.z) * fz
      if abs(along) < c.w / 2 + 60 and out_ < 80 and out_ > -400 then ok = false; break end
    end
    for _, g in ipairs(ok and ice.glaciers or {}) do
      for _, q in ipairs(g.pts) do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (g.w * 0.75) ^ 2 then ok = false; break end end
      if not ok then break end
    end
    for _, q in ipairs(ok and out or {}) do if (q.x - x) ^ 2 + (q.z - z) ^ 2 < 60 * 60 then ok = false; break end end
    if ok then out[#out + 1] = { x = x, z = z, k = hash(i * 7 + 5, seed), k2 = hash(i * 11 + 3, seed) } end
  end
  return out
end

-- the colliders (road units: { x, z, r }) of the cliffs and glaciers (pure: tests)
function M.colliders(ice)
  local out = {}
  for _, c in ipairs(ice and ice.cliffs or {}) do
    local a = math.rad(c.f or 90)
    local fx, fz = sin(a), cos(a)
    local rx, rz = fz, -fx
    local n = max(2, floor(c.w / 26))
    for k = 0, n do
      local u = -c.w / 2 + c.w * k / n
      -- just behind the face (the face leans back a little)
      out[#out + 1] = { x = c.x + rx * u - fx * 16, z = c.z + rz * u - fz * 16, r = 20, cliff = c.id }
    end
  end
  for _, g in ipairs(ice and ice.glaciers or {}) do
    local pts = g.pts
    local hw = g.w / 2
    local mouth = g.mouth
    for i = 1, #pts - 1 do
      local a, b = pts[i], pts[i + 1]
      local L = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
      local steps = max(1, floor(L / 90))
      for k = 0, steps - (i < #pts - 1 and 1 or 0) do
        local t = k / steps
        local x, z = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
        local taper = (mouth and i == #pts - 1) and (1 - 0.45 * t) or 1
        local r = hw * 0.82 * taper
        -- the mouth stays open: no circle within reach of it
        if mouth and sqrt((x - mouth.x) ^ 2 + (z - mouth.z) ^ 2) < r + 40 then
          -- the tip: two flank circles either side of the mouth instead
          local dx, dz = (b[1] - a[1]) / L, (b[2] - a[2]) / L
          for _, s in ipairs({ -1, 1 }) do
            out[#out + 1] = { x = x - dz * s * (mouth.w + 60), z = z + dx * s * (mouth.w + 60), r = 56, glacier = g.id }
          end
        else
          out[#out + 1] = { x = x, z = z, r = r, glacier = g.id }
        end
      end
    end
    if g.wall then
      -- the great wall: a line of circles along its foot too (nothing passes along the edge of the world)
      for i = 1, #pts - 1 do
        local a, b = pts[i], pts[i + 1]
        local L = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
        local steps = max(1, floor(L / 40))
        for k = 0, steps do
          local t = k / steps
          out[#out + 1] = { x = a[1] + (b[1] - a[1]) * t, z = a[2] + (b[2] - a[2]) * t - hw * 0.55, r = 30, glacier = g.id, foot = true }
        end
      end
    end
  end
  return out
end

-- ---- geometry builders (vertex lists: { x, y, z, nx, ny, nz, r, g, b, a } world units) ---------------------------
local function tri(V, a, b, c) V[#V + 1] = a; V[#V + 1] = b; V[#V + 1] = c end
-- flat-shaded triangles: the face normal on all three (facets read as cut ice)
local function facet(V, p1, p2, p3, col)
  local ux, uy, uz = p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3]
  local vx, vy, vz = p3[1] - p1[1], p3[2] - p1[2], p3[3] - p1[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local l = sqrt(nx * nx + ny * ny + nz * nz)
  if l < 1e-9 then return end
  nx, ny, nz = nx / l, ny / l, nz / l
  if ny < -0.2 then nx, ny, nz = -nx, -ny, -nz end -- (double-sided: keep normals up-ish for the lighting)
  local c1, c2, c3 = p1.c or col, p2.c or col, p3.c or col
  tri(V, { p1[1], p1[2], p1[3], nx, ny, nz, c1[1], c1[2], c1[3], c1[4] or 1 },
    { p2[1], p2[2], p2[3], nx, ny, nz, c2[1], c2[2], c2[3], c2[4] or 1 },
    { p3[1], p3[2], p3[3], nx, ny, nz, c3[1], c3[2], c3[3], c3[4] or 1 })
end
-- a grid of points (rows x cols) -> facets, coloured per point (p.c) or col
local function grid(V, P, col)
  for i = 1, #P - 1 do
    local r0, r1 = P[i], P[i + 1]
    for j = 1, #r0 - 1 do
      facet(V, r0[j], r1[j], r1[j + 1], col)
      facet(V, r0[j], r1[j + 1], r0[j + 1], col)
    end
  end
end

M.ICE = { 0.76, 0.87, 0.95, 0.8 }      -- pale blue ice (alpha = gloss)
M.ICE_DEEP = { 0.56, 0.72, 0.88, 0.9 }
M.SNOW = { 0.95, 0.97, 1.0, 0.15 }
M.ROCKC = { 0.46, 0.5, 0.56, 0.1 }

-- the land's height at a road point (the terrain's own function; 0 when there is none)
local function landY(seg, x, z)
  if seg and seg.heightL then local ok, y = pcall(seg.heightL, x, z); if ok and type(y) == "number" then return y end end
  return 0
end

-- falls1: a cliff's face height at u (the same noise cliffVerts uses)
function M.cliffH(c, u)
  local seed = c.seed or 5
  local ends = sstep(c.w / 2, c.w / 2 - 140, abs(u))
  return c.h * (0.78 + 0.32 * vnoise(u, 0, 90, seed) + 0.12 * vnoise(u, 7, 23, seed + 1)) * ends
end
-- falls1: a frozen fall's cliff (same facing, the lip within reach of its face) and where on it: { c, u, bx, bz (the face's top
-- edge above the fall, road units), top (its height), gy (the land at the foot), r (the frozen pool), vt (the terrace's depth) }
function M.fallSite(ice, seg, F)
  if not M.FALLS1 then return nil end
  for _, c in ipairs(ice and ice.cliffs or {}) do
    if (c.f or 90) == (F.f or 90) then
      local a = math.rad(c.f or 90)
      local fx, fz = sin(a), cos(a)
      local rx, rz = fz, -fx
      local d = (F.x - c.x) * fx + (F.z - c.z) * fz
      local u = (F.x - c.x) * rx + (F.z - c.z) * rz
      if abs(u) < c.w / 2 - 80 and d > -40 and d < 160 then
        local bx, bz = c.x + rx * u - fx * 26, c.z + rz * u - fz * 26
        local r = F.w * 0.55
        return { c = c, u = u, fx = fx, fz = fz, rx = rx, rz = rz, bx = bx, bz = bz, top = landY(seg, bx, bz) + M.cliffH(c, u),
          gy = landY(seg, c.x + rx * u + fx * 30, c.z + rz * u + fz * 30), r = r, vt = 26 + 4 + 2 * r + 16 }
      end
    end
  end
  return nil
end

-- falls1: the FROZEN POOL on a fall's terrace (a lake table for lakeVerts / rimVerts): its front shore 1 u past the face's
-- top edge (the ice runs on into the column's top), the ice 1.5 u over the terrace, the snow rim open across the front
function M.fallPool(ice, seg, F)
  local s = M.fallSite(ice, seg, F)
  if not s then return nil end
  local L = { r = s.r, seed = #(F.id or "f") + 3, lobes = 0.12, y = s.top + 1.5 - 0.6 }
  local af = math.atan2(s.fz, s.fx)
  local rf = M.lakeR(L, af)
  L.x, L.z = s.bx - s.fx * (rf - 1), s.bz - s.fz * (rf - 1)
  L.open, L.openW = af, 0.75
  return L
end

-- an ICE CLIFF: a face along u (width w), rising to h, a snow shelf on top running back, the ends tapered
function M.cliffVerts(V, seg, fr, c, ice)
  local a = math.rad(c.f or 90)
  local fx, fz = sin(a), cos(a)        -- out of the face
  local rx, rz = fz, -fx               -- along it
  local seed = c.seed or 5
  local nu = max(6, floor(c.w / 34))
  local depthRows = { 0, 5, 14, 26, 60, 120, 220 } -- v back from the face foot
  local sites = {} -- falls1: the frozen falls on this face: a flat terrace behind each (its pool), a row at 170 to end it
  if M.FALLS1 and ice then
    for _, F in ipairs(ice.falls or {}) do local s = M.fallSite(ice, seg, F); if s and s.c == c then sites[#sites + 1] = s end end
    if #sites > 0 then depthRows = { 0, 5, 14, 26, 60, 120, 170, 220 }; nu = max(nu, floor(c.w / 20)) end
  end
  local P = {}
  for iv, v in ipairs(depthRows) do
    local row = {}
    for k = 0, nu do
      local u = -c.w / 2 + c.w * k / nu
      local ends = sstep(c.w / 2, c.w / 2 - 140, abs(u))
      local hn = 0.78 + 0.32 * vnoise(u, 0, 90, seed) + 0.12 * vnoise(u, 7, 23, seed + 1)
      local H = c.h * hn * ends
      local lx, lz = c.x + rx * u - fx * v, c.z + rz * u - fz * v
      local gy = landY(seg, lx, lz)
      local y, col
      if v == 0 then y = gy - 6; col = M.ICE_DEEP
      elseif v <= 26 then
        -- the face: near-vertical, leaning back, with fluting (columns) and a bulge at mid height
        local t = v / 26
        y = gy - 6 + (H + 6) * min(1, t * 1.05)
        -- strata: bands of deeper and paler ice down the face
        local band = vnoise(u * 0.2, y, 26, seed + 7)
        col = (t > 0.85) and M.SNOW or (band > 0.58 and M.ICE_DEEP or M.ICE)
      else
        local back = sstep(220, 60, v)
        y = gy + H * (0.92 + 0.08 * vnoise(u, v, 60, seed + 3)) * (0.35 + 0.65 * back) + (1 - back) * 0
        col = M.SNOW
      end
      for _, s in ipairs(sites) do -- falls1: the terrace (flat at the fall's top) behind the fall, easing out along / back
        if v >= 26 then
          local w = sstep(s.r + 70, s.r + 20, abs(u - s.u)) * sstep(s.vt + 50, s.vt, v)
          if w > 0 then y = y + (s.top - y) * w end
        end
      end
      -- the face's fluting: columns pushed out / in
      local flute = (v > 0 and v <= 26) and ((vnoise(u, 3, 18, seed + 5) - 0.5) * 22 + (vnoise(u, 9, 7, seed + 6) - 0.5) * 6) or 0
      local wx, wz = fr:toWorld(lx + fx * flute, lz + fz * flute)
      row[#row + 1] = { wx, y, wz, c = col }
    end
    P[#P + 1] = row
  end
  grid(V, P, M.ICE)
  return V
end

-- a FROZEN WATERFALL: a fluted bulging column down the face (lip at h), an icicle fringe at the lip, an apron at the foot
function M.fallVerts(V, seg, fr, F, ice)
  local a = math.rad(F.f or 90)
  local fx, fz = sin(a), cos(a)
  local rx, rz = fz, -fx
  local gy = landY(seg, F.x + fx * 30, F.z + fz * 30)
  local top = gy + F.h
  local site = ice and M.fallSite(ice, seg, F) -- falls1: hang from the face's top edge (6 u in), at the frozen pool's ice height
  if site then gy = site.gy; top = site.top + 1.5; F = setmetatable({ x = site.bx - fx * 6, z = site.bz - fz * 6 }, { __index = F }) end
  local nu, nv = 10, 12
  local P = {}
  for iv = 0, nv do
    local t = iv / nv                       -- 0 the lip .. 1 the foot
    local y = top - (top - gy) * t
    local row = {}
    for k = 0, nu do
      local s = k / nu * 2 - 1              -- across
      local wsp = F.w * (0.5 + 0.18 * t) * (1 + 0.08 * sin(t * 9 + k))
      local bulge = (1 - s * s) ^ 0.7 * (10 + 26 * sin(pi * min(1, t * 1.1)) + 18 * t * t)
      local flute = (k % 2 == 0) and 3 or -2
      local out_ = 8 + bulge + flute
      local lx, lz = F.x + rx * s * wsp + fx * out_, F.z + rz * s * wsp + fz * out_
      local wx, wz = fr:toWorld(lx, lz)
      local col = { 0.7 + 0.15 * (1 - t), 0.86 + 0.08 * (1 - t), 0.98, 0.95 }
      row[#row + 1] = { wx, y, wz, c = col }
    end
    P[#P + 1] = row
  end
  grid(V, P, M.ICE)
  -- icicles under the lip (thin cones) and a few hanging off the sides
  for k = 0, 14 do
    local s = (k / 14) * 2 - 1
    local len = 14 + 26 * hash(k, (F.seed or 3) + 11)
    local lx, lz = F.x + rx * s * F.w * 0.62 + fx * 10, F.z + rz * s * F.w * 0.62 + fz * 10
    local wx, wz = fr:toWorld(lx, lz)
    local ax, az = fr:toWorld(lx + rx * 2.5, lz + rz * 2.5)
    local bx, bz = fr:toWorld(lx - rx * 2.5, lz - rz * 2.5)
    local cx, cz = fr:toWorld(lx + fx * 3, lz + fz * 3)
    local tip = { wx, top - len, wz }
    facet(V, { ax, top, az }, { bx, top, bz }, tip, M.ICE)
    facet(V, { bx, top, bz }, { cx, top, cz }, tip, M.ICE)
    facet(V, { cx, top, cz }, { ax, top, az }, tip, M.ICE)
  end
  -- the apron: a frozen splash cone at the foot
  local ar = F.w * 0.9
  local ring = {}
  for k = 0, 12 do
    local an = k / 12 * 2 * pi
    local lx, lz = F.x + fx * (30 + ar * 0.6) + cos(an) * ar, F.z + fz * (30 + ar * 0.6) + sin(an) * ar
    local wx, wz = fr:toWorld(lx, lz)
    ring[#ring + 1] = { wx, landY(seg, lx, lz) - 3, wz }
  end
  local cx, cz = fr:toWorld(F.x + fx * 24, F.z + fz * 24)
  local apex = { cx, gy + 16, cz }
  for k = 1, #ring - 1 do facet(V, ring[k], ring[k + 1], apex, M.ICE) end
  return V
end

-- a GLACIER: a ridge along pts (cross-sections of 9 points, a rounded faceted top, snow on top, ice on the flanks);
-- the tongue's tip is capped with an ice face and the CAVERN's mouth (a dark arch) when `mouth`
function M.glacierVerts(V, seg, fr, g)
  local pts = g.pts
  local hw = g.w / 2
  local seed = 37 + #pts
  -- resample the polyline every ~70 u
  local S = {}
  for i = 1, #pts - 1 do
    local a, b = pts[i], pts[i + 1]
    local L = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    local n = max(1, floor(L / 70))
    for k = 0, n - 1 do
      local t = k / n
      S[#S + 1] = { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, (b[1] - a[1]) / L, (b[2] - a[2]) / L }
    end
  end
  local last = pts[#pts]
  local pa = pts[#pts - 1]
  local Ll = sqrt((last[1] - pa[1]) ^ 2 + (last[2] - pa[2]) ^ 2)
  S[#S + 1] = { last[1], last[2], (last[1] - pa[1]) / Ll, (last[2] - pa[2]) / Ll }
  local NC = 10
  local P = {}
  for i, s in ipairs(S) do
    local t = (i - 1) / (#S - 1)
    local taper = g.mouth and (1 - 0.45 * sstep(0.6, 1, t)) or 1
    local H = g.h * taper * (0.85 + 0.3 * vnoise(i * 70, 0, 400, seed))
    local row = {}
    for k = 0, NC do
      local q = k / NC * 2 - 1
      local px, pz = -s[4], s[3]           -- across (perpendicular)
      local w = hw * taper * (1 + 0.1 * (vnoise(i * 70, k * 30, 200, seed + 1) - 0.5))
      local lx, lz = s[1] + px * q * w, s[2] + pz * q * w
      local gy = landY(seg, lx, lz)
      local prof = (1 - q * q) ^ 0.55
      local y = gy - 10 + (H + 10) * prof + (vnoise(lx, lz, 60, seed + 2) - 0.5) * 18 * prof
      local wx, wz = fr:toWorld(lx, lz)
      local top = prof > 0.7
      local col = top and M.SNOW or ((vnoise(lx, lz, 50, seed + 4) > 0.55) and M.ICE_DEEP or M.ICE)
      row[#row + 1] = { wx, y, wz, c = col }
    end
    P[#P + 1] = row
  end
  grid(V, P, M.ICE)
  -- the tongue's tip: a cap from the last section down to a point ahead (the ice face)
  if g.mouth then
    local s = S[#S]
    local row = P[#P]
    local m = g.mouth
    local lxA, lzA = s[1] + s[3] * hw * 0.3, s[2] + s[4] * hw * 0.3
    local gy = landY(seg, lxA, lzA)
    local wx, wz = fr:toWorld(lxA, lzA)
    local apex = { wx, gy - 6, wz, c = M.ICE_DEEP }
    for k = 1, #row - 1 do facet(V, row[k], row[k + 1], apex, M.ICE_DEEP) end
    -- the MOUTH: a dark arch on the face (a half-disc of near-black blue, a lit ice rim)
    local mx, mz = m.x, m.z
    local a = math.rad(m.f or 90)
    local fx, fz = sin(a), cos(a)
    local rx, rz = fz, -fx
    local my = landY(seg, mx, mz)
    local dark = { 0.02, 0.05, 0.1, 0 }
    local rim = { 0.8, 0.92, 1.0, 1 }
    local cxw, czw = fr:toWorld(mx - fx * 2, mz - fz * 2)
    local centre = { cxw, my, czw, c = dark }
    local prev
    for k = 0, 12 do
      local an = k / 12 * pi
      local lx, lz = mx + rx * cos(an) * m.w - fx * 2, mz + rz * cos(an) * m.w - fz * 2
      local wx2, wz2 = fr:toWorld(lx, lz)
      local p = { wx2, my + sin(an) * m.h, wz2, c = dark }
      if prev then facet(V, centre, prev, p, dark) end
      -- the rim: a thin band out of the face
      local lx2, lz2 = mx + rx * cos(an) * (m.w + 7) + fx * 3, mz + rz * cos(an) * (m.w + 7) + fz * 3
      local wx3, wz3 = fr:toWorld(lx2, lz2)
      local q = { wx3, my + sin(an) * (m.h + 7), wz3, c = rim }
      if prev then facet(V, prev, p, q, rim); if prev.q then facet(V, prev, q, prev.q, rim) end end
      p.q = q
      prev = p
    end
  end
  return V
end

-- the FROZEN LAKE sheets (rings inset from the lobed shore) and their snow rims (a low white bank)
function M.lakeVerts(V, fr, L)
  local N = 40
  local y = (L.y or 0) + 0.6
  local cx, cz = fr:toWorld(L.x, L.z)
  local centre = { cx, y, cz }
  local rings = { 1.0, 0.94, 0.7, 0.4 }
  local P = {}
  for _, rr in ipairs(rings) do
    local row = {}
    for k = 0, N do
      local a = k / N * 2 * pi
      local r = M.lakeR(L, a) * rr
      local wx, wz = fr:toWorld(L.x + cos(a) * r, L.z + sin(a) * r)
      local edge = rr >= 0.99
      row[#row + 1] = { wx, y + (edge and 0.2 or 0), wz, c = edge and { 0.86, 0.93, 1.0, 0.5 } or (rr > 0.9 and { 0.7, 0.86, 0.96, 0.85 } or { 0.5, 0.74, 0.9, 1 }) }
    end
    P[#P + 1] = row
  end
  grid(V, P, M.ICE)
  local inner = P[#P]
  for k = 1, #inner - 1 do facet(V, inner[k], inner[k + 1], { centre[1], centre[2], centre[3], c = { 0.42, 0.68, 0.88, 1 } }, M.ICE) end
  return V
end
function M.rimVerts(V, seg, fr, L)
  local N = 40
  local P = {}
  for _, rr in ipairs({ 0.97, 1.03, 1.1, 1.2 }) do
    local row = {}
    for k = 0, N do
      local a = k / N * 2 * pi
      local r = M.lakeR(L, a) * rr
      local lx, lz = L.x + cos(a) * r, L.z + sin(a) * r
      local gy = max((L.y or 0), landY(seg, lx, lz))
      local bump = (rr == 1.03 or rr == 1.1) and (3 + 3 * vnoise(lx, lz, 40, 5)) or -0.5
      if L.open and abs(((a - L.open + pi) % (2 * pi)) - pi) < L.openW then bump = -0.5 end -- falls1: a frozen fall's pool - no snow rim across its brink
      local wx, wz = fr:toWorld(lx, lz)
      row[#row + 1] = { wx, gy + bump, wz, c = M.SNOW }
    end
    P[#P + 1] = row
  end
  grid(V, P, M.SNOW)
  return V
end

-- an ice CRYSTAL cluster (pointed hexagonal prisms leaning out), a snow DRIFT (a smooth mound), a ROCK with a snow cap
function M.crystalVerts(V, seg, fr, s)
  local gy = landY(seg, s.x, s.z)
  local n = 3 + floor(s.k * 4)
  for j = 1, n do
    local a0 = hash(j, floor(s.x)) * 2 * pi
    local lean = 0.15 + 0.5 * hash(j + 7, floor(s.z))
    local h = (16 + 34 * hash(j + 3, floor(s.x + s.z))) * (0.7 + s.k2 * 0.8)
    local r = h * 0.16
    local ox, oz = cos(a0) * r * 1.4, sin(a0) * r * 1.4
    local tx, tz = ox + cos(a0) * lean * h, oz + sin(a0) * lean * h
    local base, mid = {}, {}
    for k = 0, 6 do
      local a = k / 6 * 2 * pi
      local bx, bz = fr:toWorld(s.x + ox + cos(a) * r, s.z + oz + sin(a) * r)
      local mx, mz = fr:toWorld(s.x + ox + tx * 0.75 + cos(a) * r * 0.9, s.z + oz + tz * 0.75 + sin(a) * r * 0.9)
      base[#base + 1] = { bx, gy - 3, bz }
      mid[#mid + 1] = { mx, gy + h * 0.75, mz }
    end
    local ax, az = fr:toWorld(s.x + ox + tx, s.z + oz + tz)
    local apex = { ax, gy + h, az }
    local col = (j % 2 == 0) and { 0.62, 0.84, 1.0, 1 } or { 0.78, 0.92, 1.0, 1 }
    for k = 1, 6 do
      facet(V, base[k], base[k + 1], mid[k + 1], col)
      facet(V, base[k], mid[k + 1], mid[k], col)
      facet(V, mid[k], mid[k + 1], apex, col)
    end
  end
  return V
end
function M.driftVerts(V, seg, fr, s)
  local rx, rz = 40 + 70 * s.k, 25 + 40 * s.k2
  local h = 6 + 12 * s.k2
  local ang = s.k * pi
  local P = {}
  for _, t in ipairs({ 1.0, 0.75, 0.45, 0.0 }) do
    local row = {}
    for k = 0, 14 do
      local a = k / 14 * 2 * pi
      local ex, ez = cos(a) * rx * t, sin(a) * rz * t
      local lx, lz = s.x + ex * cos(ang) - ez * sin(ang), s.z + ex * sin(ang) + ez * cos(ang)
      local gy = landY(seg, lx, lz)
      local wx, wz = fr:toWorld(lx, lz)
      row[#row + 1] = { wx, gy - 1 + h * (1 - t * t), wz, c = M.SNOW }
    end
    P[#P + 1] = row
  end
  grid(V, P, M.SNOW)
  return V
end
function M.rockVerts(V, seg, fr, s)
  local r = 14 + 30 * s.k
  local h = r * (0.7 + 0.6 * s.k2)
  local gy = landY(seg, s.x, s.z)
  local P = {}
  for _, t in ipairs({ -0.2, 0.25, 0.6, 0.85, 1.0 }) do
    local row = {}
    for k = 0, 9 do
      local a = k / 9 * 2 * pi
      local rr = r * (1 - max(0, t) ^ 2 * 0.85) * (0.8 + 0.4 * hash(k + floor(t * 10), floor(s.x)))
      if k == 9 then rr = r * (1 - max(0, t) ^ 2 * 0.85) * (0.8 + 0.4 * hash(0 + floor(t * 10), floor(s.x))) end
      local wx, wz = fr:toWorld(s.x + cos(a) * rr, s.z + sin(a) * rr)
      local snow = t >= 0.6
      row[#row + 1] = { wx, gy + h * t, wz, c = snow and M.SNOW or M.ROCKC }
    end
    P[#P + 1] = row
  end
  grid(V, P, M.ROCKC)
  return V
end

-- every solid mesh's vertices for a road visit (cliffs, falls, glaciers, rims, crystals, drifts, rocks) + the lakes
function M.buildVerts(st, ice, low)
  local seg, fr = st.seg, st.frame
  local solid, lakes = {}, {}
  for _, c in ipairs(ice.cliffs or {}) do M.cliffVerts(solid, seg, fr, c, ice) end -- falls1: + ice (the falls' terraces)
  for _, F in ipairs(ice.falls or {}) do M.fallVerts(solid, seg, fr, F, ice) end -- falls1: + ice (hang from the cliff's edge)
  for _, F in ipairs(ice.falls or {}) do local L = M.fallPool(ice, seg, F); if L then M.lakeVerts(lakes, fr, L); M.rimVerts(solid, seg, fr, L) end end -- falls1: the frozen pool
  for _, g in ipairs(ice.glaciers or {}) do M.glacierVerts(solid, seg, fr, g) end
  for _, L in ipairs(ice.lakes or {}) do M.lakeVerts(lakes, fr, L); M.rimVerts(solid, seg, fr, L) end
  local k = low and 0.5 or 1
  local function cut(list) local o = {} for i, e in ipairs(list) do if i <= math.ceil(#list * k) then o[#o + 1] = e end end return o end
  for _, s in ipairs(cut(M.scatter(ice, st.segDef, ice.crystals, seg.roadX))) do M.crystalVerts(solid, seg, fr, s) end
  for _, s in ipairs(cut(M.scatter(ice, st.segDef, ice.drifts, seg.roadX))) do M.driftVerts(solid, seg, fr, s) end
  for _, s in ipairs(cut(M.scatter(ice, st.segDef, ice.rocks, seg.roadX))) do M.rockVerts(solid, seg, fr, s) end
  if ice.roofSnow ~= false then pcall(require("src.colosseum.plus.polish.PolishSnow").roadVerts, solid, st.rec and st.rec.plusRoom, fr, function(x, z) return landY(seg, x, z) end) end -- polish5: snow caps, icicles and banks on Rimehold's buildings (polish/PolishSnow)
  return solid, lakes
end

-- ---- shaders --------------------------------------------------------------------------------------------------------
local VS = [[
varying vec3 vWorld;
varying vec3 vNormal;
#ifdef VERTEX
// and2: vertex-only uniforms inside VERTEX (declared for both stages = highp vs mediump: OpenGL ES refuses to link)
uniform mat4 viewProj;
uniform float flipY;
uniform float zBias;
attribute vec3 VertexNormal;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vWorld = vertex_position.xyz;
    vNormal = VertexNormal;
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    p.z -= zBias * p.w;
    return p;
}
#endif
]]
local SH_ICE = VS .. [[
#ifdef PIXEL
uniform vec3 eye;
uniform vec3 sunDir;
uniform vec3 sunCol;
uniform vec3 amb;
uniform vec3 skyCol;
uniform vec3 fogCol;
uniform vec2 fogRange;
uniform float lake;
uniform float t;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
// thin cracks: the edges of a cell pattern (sheet ice)
float cracks(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p);
    float d1 = 9.0, d2 = 9.0;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        vec2 o = vec2(float(x), float(y));
        vec2 c = o + vec2(h2(i + o), h2(i + o + 17.0)) - f;
        float d = dot(c, c);
        if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
    }
    return 1.0 - smoothstep(0.0, 0.06, sqrt(d2) - sqrt(d1));
}
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec3 n = normalize(vNormal);
    vec3 V = eye - vWorld; // and2: scaled by its largest component first - GLES mediump (fp16) overflowed normalize() past ~256 u
    V = normalize(V / max(max(abs(V.x), abs(V.y)), max(abs(V.z), 1e-3)));
    vec3 L = normalize(sunDir);
    float gloss = color.a;
    vec3 base = color.rgb;
    // a little depth / grain in the ice, never flat
    float g = vn(vWorld.xz * 0.045) * 0.6 + vn(vWorld.xz * 0.2) * 0.4;
    base *= 0.9 + 0.14 * g;
    if (lake > 0.5) {
        float c = cracks(vWorld.xz * 0.012) * 0.5 + cracks(vWorld.xz * 0.05) * 0.3;
        base = mix(base, vec3(0.92, 0.97, 1.0), c * 0.55);
        // wind-blown snow lying on the ice in streaks
        float s = smoothstep(0.62, 0.8, vn(vWorld.xz * vec2(0.008, 0.03) + vec2(t * 0.002, 0.0)));
        base = mix(base, vec3(0.95, 0.97, 1.0), s * 0.7);
        gloss *= 1.0 - s * 0.8;
        n = normalize(n + vec3(vn(vWorld.xz * 0.3) - 0.5, 0.0, vn(vWorld.xz * 0.3 + 9.0) - 0.5) * 0.06);
    }
    float dif = max(dot(n, L), 0.0);
    vec3 lit = base * (amb + sunCol * dif * 0.85);
    // snow-bright: the snow catches the sky
    lit += base * skyCol * 0.18 * max(n.y, 0.0);
    vec3 R = reflect(-L, n);
    float spec = pow(max(dot(R, V), 0.0), 48.0) * gloss;
    float fres = pow(1.0 - max(dot(n, V), 0.0), 3.0) * gloss;
    lit = mix(lit, skyCol * 1.05, fres * 0.55);
    lit += sunCol * spec * 0.9;
    float d = distance(vWorld / 1024.0, eye / 1024.0) * 1024.0; // and2: GLES mediump (fp16): the squared distance overflowed past 256 u
    float fogK = clamp((d - fogRange.x) / max(1.0, fogRange.y - fogRange.x), 0.0, 1.0);
    lit = mix(lit, fogCol, fogK);
    return vec4(lit, 1.0);
}
#endif
]]
-- the flakes: soft round dots (uv 0..1), faded with distance
local SH_FLAKE = [[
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
uniform vec3 eye;
uniform float fadeFar;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float r = length(uv * 2.0 - 1.0);
    float a = smoothstep(1.0, 0.25, r) * color.a;
    float d = distance(vWorld / 1024.0, eye / 1024.0) * 1024.0; // and2: fp16 overflow past 256 u
    a *= clamp((fadeFar - d) / (fadeFar * 0.4), 0.0, 1.0) * smoothstep(18.0, 60.0, d);
    if (a < 0.01) discard;
    return vec4(color.rgb, a);
}
#endif
]]
-- the aurora: curtains (uv.x along, uv.y up), additive
local SH_AURORA = [[
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    p.z = p.w * 0.9999;
    return p;
}
#endif
#ifdef PIXEL
uniform float t;
uniform float k;
float h2(float p) { return fract(sin(p * 127.1) * 43758.5453); }
float vn(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h2(i), h2(i + 1.0), f); }
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    float x = uv.x;
    float rays = 0.45 + 0.55 * vn(x * 90.0 + t * 0.35) * vn(x * 23.0 - t * 0.12 + 4.0);
    float fold = 0.5 + 0.5 * sin(x * 18.0 + t * 0.25 + vn(x * 5.0 + t * 0.05) * 4.0);
    float y = uv.y;
    float base = smoothstep(0.0, 0.12, y) * pow(1.0 - y, 1.6);
    vec3 green = vec3(0.25, 1.0, 0.55);
    vec3 teal = vec3(0.2, 0.75, 0.9);
    vec3 pink = vec3(0.85, 0.35, 0.75);
    vec3 c = mix(green, teal, smoothstep(0.2, 0.6, y + 0.2 * fold));
    c = mix(c, pink, smoothstep(0.55, 0.95, y) * 0.8);
    float edge = smoothstep(0.0, 0.08, x) * smoothstep(1.0, 0.92, x);
    float a = min(1.0, 1.4 * base * rays * (0.55 + 0.45 * fold) * edge * k * color.a);
    return vec4(c * a, a);
}
#endif
]]
local shaders = {}
local function shader(name, src)
  if shaders[name] == nil then
    local ok, sh = pcall(love.graphics.newShader, src)
    shaders[name] = ok and sh or false
    if not ok then M.lastShaderError = name .. ": " .. tostring(sh) end
  end
  return shaders[name] or nil
end
M.shader = shader
M.SRC = { ice = SH_ICE, flake = SH_FLAKE, aurora = SH_AURORA }
local function sendVP(sh, vp, flipY)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] },
    { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", flipY or -1)
end
local FORMAT = { { "VertexPosition", "float", 3 }, { "VertexNormal", "float", 3 }, { "VertexColor", "float", 4 } }
local function mesh(verts)
  if #verts < 3 then return nil end
  local ok, m = pcall(love.graphics.newMesh, FORMAT, verts, "triangles", "static")
  if ok then return m end
  M.lastError = "mesh: " .. tostring(m)
  return nil
end

-- ---- the quality ----------------------------------------------------------------------------------------------
function M.quality()
  local W = package.loaded["src.colosseum.plus.weather.Weather"]
  if W and W.quality then local ok, q = pcall(W.quality); if ok then return q end end
  return "medium"
end

-- ---- build / release per road visit ---------------------------------------------------------------------------------
function M.build(st)
  local def = st.rec and st.rec.plusRoom
  local ice = def and def.ice
  if not ice then return nil end
  local t0 = love.timer.getTime()
  local low = M.quality() == "low"
  local solidV, lakeV = M.buildVerts(st, ice, low)
  local S = { st = st, ice = ice, low = low, t = 0, flakes = {}, vel = { 0, 0 }, said = {}, k = 0, blz = 0 }
  S.solid = mesh(solidV)
  S.lakes = mesh(lakeV)
  M.stats.tris = (#solidV + #lakeV) / 3
  -- colliders (road units -> world)
  local n = 0
  for _, c in ipairs(M.colliders(ice)) do
    local wx, wz = st.frame:toWorld(c.x, c.z)
    st.coll:addCircle(wx, wz, c.r)
    n = n + 1
  end
  M.stats.colliders = n
  M.stats.builds = M.stats.builds + 1
  M.stats.buildMs = (love.timer.getTime() - t0) * 1000
  pcall(function() require("src.core.Logger").info("colosseum+ ice: built %d tris, %d colliders in %.0f ms (low %s)", M.stats.tris, n, M.stats.buildMs, tostring(low)) end)
  return S
end

function M.release(S)
  if not S then return end
  for _, k in ipairs({ "solid", "lakes", "flakeMesh", "auroraMesh" }) do if S[k] and S[k].release then pcall(S[k].release, S[k]) end; S[k] = nil end
end

-- ---- text ---------------------------------------------------------------------------------------------------------
local function text(s, key, vars)
  local ok, line = pcall(function() return require("src.colosseum.plus.PlusContent").text(s.watcher.content, "ice", key, "en") end)
  local v = ok and line or ("[ice." .. key .. "]")
  if type(v) == "table" then v = table.concat(v, " ") end
  return (tostring(v):gsub("{(%w+)}", function(k) return vars and vars[k] ~= nil and tostring(vars[k]) or "{" .. k .. "}" end))
end
M.text = text

function M.roadOpen(store)
  if not store then return false end
  local ok, v = pcall(store.flag, store, "ice.asked")
  return ok and v and true or false
end

-- ---- per frame -------------------------------------------------------------------------------------------------------
local function busy(s, f) return (s.runner and s.runner:busy()) or (f.events and (f.events.box or f.events.choiceBox or f.events.phase)) or f.battle end

function M.update(st, dt)
  local s = M.session
  if M.OFF or not (s and isIce(st)) then
    if M.state then M.release(M.state); M.state = nil end
    M.cur = nil
    return
  end
  local S = M.state
  if not S or S.st ~= st then
    if S then M.release(S) end
    local ok, r = pcall(M.build, st)
    if not ok then M.lastError = tostring(r); r = nil end
    S = r or { st = st, ice = {}, flakes = {}, vel = { 0, 0 }, said = {}, t = 0, k = 0, blz = 0 }
    M.state = S
  end
  dt = math.min(dt or 0, 1 / 20)
  S.t = S.t + dt
  local f = st.f
  local p = f.player
  local riding = st.mode == "ride"
  local wx, wz = riding and st.x or p.x, riding and st.z or p.z
  local lx, lz = st.frame:toLocal(wx, wz)
  -- the snow's share here; the blizzard (smoothed)
  local k = M.snowAt(S.ice, lz)
  local W = package.loaded["src.colosseum.plus.weather.Weather"]
  local seed = W and W.seed and W.seed(s) or 1
  local clock = W and W.clock and W.clock(s) or 0
  local want, rec = M.blizzard(seed, clock)
  if M.forceBlizzard then want = M.forceBlizzard end
  want = want * k
  local step = 0.35 * dt
  S.blz = S.blz + max(-step, min(step, want - S.blz))
  if S.first == nil then S.first = true; S.blz = want end
  S.k = k
  if S.blz > 0.25 then M.stats.blizzardFrames = M.stats.blizzardFrames + 1 end
  -- toasts: the snowline, a blizzard starting / ending
  local isBusy = busy(s, f)
  if k > 0.6 and not S.said.snowline and not isBusy then S.said.snowline = true; pcall(s.toast, s, text(s, "snowline_toast"), 4) end
  if S.blz > 0.5 and not S.blzSaid and not isBusy then S.blzSaid = true; pcall(s.toast, s, text(s, "blizzard_toast"), 5) end
  if S.blz < 0.15 and S.blzSaid then S.blzSaid = false; pcall(s.toast, s, text(s, "blizzard_end"), 4) end
  -- the wind's song in a blizzard (the disc's wind ambience, as plus/weather does for sandstorms) + the gust
  if not f.battle then
    if S.blz > 0.35 and not S.windSong then
      S.windSong = true
      pcall(function() require("src.colosseum.ColosseumMusic").request(0x22, 2500, 127, f.cache) end)
    elseif S.blz < 0.2 and S.windSong then
      S.windSong = false
      pcall(function() require("src.colosseum.ColosseumMusic").request(require("src.colosseum.worldmap.WorldMap").MUSIC, 2500, 127, f.cache) end)
    end
    if S.blz > 0.3 then
      S.gustT = (S.gustT or 0) - dt
      if S.gustT <= 0 then
        S.gustT = 5
        pcall(function() local A = require("src.colosseum.ColosseumAudio"); if not A.isPlaying(1136) then A.play(1136, f.cache) end; A.setVolume(1136, 0.12 + 0.25 * S.blz) end)
      end
    end
  end
  -- ICE underfoot: slide on foot; a loose grip on the bike
  local L = M.lakeAt(S.ice, lx, lz, 6)
  if not riding and L and not isBusy then
    if not S.said["lake_" .. L.id] then S.said["lake_" .. L.id] = true; pcall(s.toast, s, text(s, "ice_toast"), 3) end
    local last = S.last
    if last and last.on then
      local ux, uz = (p.x - last.x) / max(dt, 1e-3), (p.z - last.z) / max(dt, 1e-3)
      local vx, vz = M.slideStep(S.vel[1], S.vel[2], ux, uz, dt)
      S.vel = { vx, vz }
      local nx, nz = last.x + vx * dt, last.z + vz * dt
      -- not through walls / people (the field's own pushWalls; the shore just ends the slide)
      local okW, px2, pz2 = pcall(st.coll.pushWalls, st.coll, nx, p.y, nz, 4.5, 17)
      if okW and px2 then nx, nz = px2, pz2 end
      local nlx, nlz = st.frame:toLocal(nx, nz)
      if M.lakeAt(S.ice, nlx, nlz, 2) then
        p.x, p.z = nx, nz
        if vx * vx + vz * vz > 9 then p.facing = math.deg(math.atan2(vx, vz)) end
        local okY, gy = pcall(st.coll.sample, st.coll, nx, nz)
        if okY and gy then p.y = gy end
        M.stats.slides = M.stats.slides + 1
      else S.vel = { 0, 0 } end
    end
    S.last = { x = p.x, z = p.z, on = true }
  else
    S.vel = { 0, 0 }
    S.last = { x = p.x, z = p.z, on = false }
    if riding and L and abs(st.v or 0) > 40 then
      -- the bike on the ice: the wheels lose grip - it keeps a little of its speed sideways off its heading (a drift)
      local hx, hz = sin(st.heading), cos(st.heading)
      S.bikeVel = S.bikeVel or { hx * st.v, hz * st.v }
      local bvx, bvz = S.bikeVel[1] + (hx * st.v - S.bikeVel[1]) * min(1, 2.0 * dt), S.bikeVel[2] + (hz * st.v - S.bikeVel[2]) * min(1, 2.0 * dt)
      S.bikeVel = { bvx, bvz }
      local sx, sz = (bvx - hx * st.v) * dt * 0.6, (bvz - hz * st.v) * dt * 0.6
      st.x, st.z = st.x + sx, st.z + sz
      M.stats.drift = (M.stats.drift or 0) + 1
    else S.bikeVel = nil end
  end
  -- the far end: the great glacier holds (the gate there is shut)
  if S.ice.glaciers and lz > 16950 and not S.said.wall and not isBusy then S.said.wall = true; pcall(s.toast, s, text(s, "wall_toast"), 4) end
  -- the region counts as visited (the world map's marker: plus/town/TownMap marks the room) - and the quest's flag
  if not S.visitSaid then
    S.visitSaid = true
    pcall(function() if not s.store:flag("ice.visited") then s.store:setFlag("ice.visited", true) end end)
  end
  -- the flakes (in world space round the eye)
  pcall(M.stepFlakes, S, f, dt)
  pcall(require("src.colosseum.plus.ice.AerieFrame").update, st, f, dt, lx, lz) -- cpaerie2b: THE AERIE II's framing zone at the tether (the whole hull in the foot camera; ice/AerieFrame)
  M.cur = { st = st, k = k, blz = S.blz, lake = L and L.id or nil, lz = lz, lx = lx, sched = rec }
end

-- ---- the flakes -------------------------------------------------------------------------------------------------------
local function eyeOf(f)
  local c = f.camTarget or { 0, 0, 0 }
  local cp = cos(f.camPitch or 0.3)
  local dist = f.camDistEff or f.camDist or 95
  return c[1] + sin(f.camYaw or 0) * cp * dist, c[2] + sin(f.camPitch or 0.3) * dist, c[3] + cos(f.camYaw or 0) * cp * dist
end
M.eyeOf = eyeOf
function M.flakeCount(S)
  local q = M.quality()
  local n = M.FLAKES[1] + (M.FLAKES[2] - M.FLAKES[1]) * (S.blz or 0)
  n = n * (S.k or 0)
  if q == "low" then n = n * 0.25 end
  return floor(n)
end
function M.stepFlakes(S, f, dt)
  local ex, ey, ez = eyeOf(f)
  local want = M.flakeCount(S)
  local R = M.FLAKE_R
  local fl = S.flakes
  while #fl > want do fl[#fl] = nil end
  local i = #fl
  while #fl < want do
    i = i + 1
    fl[#fl + 1] = { x = ex + (math.random() * 2 - 1) * R, y = ey + (math.random() * 2 - 1) * R * 0.6, z = ez + (math.random() * 2 - 1) * R,
      s = 0.45 + math.random() * 0.8, ph = math.random() * 6.28, fall = 22 + math.random() * 20 }
  end
  -- the wind: north-west, harder in a blizzard (world: the road frame's own heading + a fixed bearing)
  local b = S.blz or 0
  local wa = (S.st.frame and S.st.frame.dir or 0) + 2.4 + 0.3 * sin(S.t * 0.2)
  local wsp = 18 + 260 * b
  local wxv, wzv = sin(wa) * wsp, cos(wa) * wsp
  for _, q in ipairs(fl) do
    q.x = q.x + (wxv + sin(S.t * 1.3 + q.ph) * 8) * dt
    q.z = q.z + (wzv + cos(S.t * 1.1 + q.ph) * 8) * dt
    q.y = q.y - q.fall * (1 + b * 1.5) * dt
    -- wrap round the eye (a box that follows the camera)
    if q.x < ex - R then q.x = q.x + 2 * R elseif q.x > ex + R then q.x = q.x - 2 * R end
    if q.z < ez - R then q.z = q.z + 2 * R elseif q.z > ez + R then q.z = q.z - 2 * R end
    if q.y < ey - R * 0.6 then q.y = q.y + R * 1.2 elseif q.y > ey + R * 0.6 then q.y = q.y - R * 1.2 end
  end
  S.windW = { wxv, wzv }
end

-- ---- drawing -----------------------------------------------------------------------------------------------------------
local function lightOf(st)
  local Ls = st.light and st.light.lights or { amb = { 0.5, 0.5, 0.5 }, inf = { { 0.3, 0.86, 0.42, 0.6, 0.6, 0.55 } } }
  local sun = Ls.inf[1]
  local fog = st.light and st.light.fog or { 900, 4000, 0.7, 0.75, 0.8 }
  local sky = st.light and st.light.sky or { 0.6, 0.7, 0.85 }
  return Ls.amb, { sun[1], sun[2], sun[3] }, { sun[4], sun[5], sun[6] }, fog, sky
end

-- the world meshes, the flakes and the blizzard screen (inside the road's canvas; Weather.draw3d wrapped)
function M.draw3d(st, field, vp, view, vw, vh)
  local S = M.state
  if M.OFF or not (S and S.st == st) then return 0 end
  local t0 = love.timer.getTime()
  local g = love.graphics
  local n = 0
  local ex, ey, ez = eyeOf(field)
  local amb, sunDir, sunCol, fog, sky = lightOf(st)
  g.push("all")
  g.setMeshCullMode("none")
  local sh = shader("ice", SH_ICE)
  if sh and (S.solid or S.lakes) then
    g.setShader(sh)
    sendVP(sh, vp, -1)
    sh:send("eye", { ex, ey, ez })
    sh:send("sunDir", sunDir); sh:send("sunCol", sunCol); sh:send("amb", amb)
    sh:send("skyCol", { sky[1], sky[2], sky[3] })
    sh:send("fogCol", { fog[3] or 0.8, fog[4] or 0.85, fog[5] or 0.9 })
    sh:send("fogRange", { fog[1] or 900, fog[2] or 4000 })
    sh:send("t", S.t)
    g.setBlendMode("alpha")
    g.setColor(1, 1, 1, 1)
    g.setDepthMode("lequal", true)
    if S.solid then sh:send("lake", 0); sh:send("zBias", 0); g.draw(S.solid); n = n + 1 end
    if S.lakes then sh:send("lake", 1); sh:send("zBias", 0.00025); g.draw(S.lakes); n = n + 1 end
    g.setShader()
  end
  -- the flakes
  local fsh = shader("flake", SH_FLAKE)
  if fsh and #S.flakes > 0 then
    local inv = view
    -- the view's right / up (world) from the view matrix rows
    local rx, ry, rz = inv[1], inv[2], inv[3]
    local ux, uy, uz = inv[5], inv[6], inv[7]
    local verts = S.flakeVerts or {}
    local b = S.blz or 0
    local stretch = 1 + b * 3
    local wv = S.windW or { 0, 0 }
    local wl = sqrt(wv[1] * wv[1] + wv[2] * wv[2])
    local sx, sz = wl > 0 and wv[1] / wl or 0, wl > 0 and wv[2] / wl or 0
    local fogc = { fog[3] or 0.85, fog[4] or 0.88, fog[5] or 0.92 }
    local cr, cg, cb = min(1, 0.8 + amb[1] * 0.4), min(1, 0.82 + amb[2] * 0.4), min(1, 0.88 + amb[3] * 0.3)
    local nv = 0
    for _, q in ipairs(S.flakes) do
      local s = q.s
      -- a quad: right * s, up * s (a blizzard streaks it along the wind)
      local ax, ay, az = rx * s + sx * s * (stretch - 1), ry * s, rz * s + sz * s * (stretch - 1)
      local bx, by, bz = ux * s, uy * s, uz * s
      local a = 0.85
      local function put(px, py, pz, u, v)
        nv = nv + 1
        local e = verts[nv]
        if not e then e = {}; verts[nv] = e end
        e[1], e[2], e[3], e[4], e[5], e[6], e[7], e[8], e[9] = px, py, pz, u, v, cr, cg, cb, a
      end
      local x0, y0, z0 = q.x - ax - bx, q.y - ay - by, q.z - az - bz
      local x1, y1, z1 = q.x + ax - bx, q.y + ay - by, q.z + az - bz
      local x2, y2, z2 = q.x + ax + bx, q.y + ay + by, q.z + az + bz
      local x3, y3, z3 = q.x - ax + bx, q.y - ay + by, q.z - az + bz
      put(x0, y0, z0, 0, 0); put(x1, y1, z1, 1, 0); put(x2, y2, z2, 1, 1)
      put(x0, y0, z0, 0, 0); put(x2, y2, z2, 1, 1); put(x3, y3, z3, 0, 1)
    end
    for j = #verts, nv + 1, -1 do verts[j] = nil end
    S.flakeVerts = verts
    if nv > 0 then
      if not S.flakeMesh or (S.flakeCap or 0) < nv then
        if S.flakeMesh then pcall(S.flakeMesh.release, S.flakeMesh) end
        S.flakeCap = max(nv, 600 * 6)
        S.flakeMesh = g.newMesh({ { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }, S.flakeCap, "triangles", "stream")
      end
      S.flakeMesh:setVertices(verts, 1, nv)
      S.flakeMesh:setDrawRange(1, nv)
      g.setShader(fsh)
      sendVP(fsh, vp, -1)
      fsh:send("eye", { ex, ey, ez })
      fsh:send("fadeFar", M.FLAKE_R * 1.1)
      g.setDepthMode("lequal", false)
      g.setBlendMode("alpha")
      g.setColor(1, 1, 1, 1)
      g.draw(S.flakeMesh)
      g.setShader()
      n = n + 1
    end
    local _ = fogc
  end
  -- the BLIZZARD screen: a white wall + wind-scrolled noise sheets (original), heavier toward full strength
  local b = (S.blz or 0) * (S.k or 0)
  if b > 0.02 then
    local Amb = require("src.colosseum.plus.weather.Ambience")
    M._noise = M._noise or Amb.makeNoise()
    local dt = love.timer.getDelta()
    S.s1 = (S.s1 or 0) + dt * (0.5 + 2.2 * b)
    S.s2 = (S.s2 or 0) + dt * (0.9 + 3.4 * b)
    S.v1 = (S.v1 or 0) + dt * 0.12
    S.q1 = S.q1 or g.newQuad(0, 0, 1, 1, 128, 128)
    S.q2 = S.q2 or g.newQuad(0, 0, 1, 1, 128, 128)
    g.setShader()
    g.setDepthMode("always", false)
    g.origin()
    g.setBlendMode("alpha")
    local fr, fg, fb = min(1, (fog[3] or 0.85) * 1.05), min(1, (fog[4] or 0.88) * 1.05), min(1, (fog[5] or 0.92) * 1.06)
    g.setColor(fr, fg, fb, 0.45 * b)
    g.rectangle("fill", 0, 0, vw, vh)
    S.q1:setViewport(-S.s1 * 128, S.v1 * 128, vw / 2.6, vh / 2.6, 128, 128)
    S.q2:setViewport(-S.s2 * 128 + 37, -S.v1 * 60, vw / 1.2, vh / 1.2, 128, 128)
    g.setColor(1, 1, 1, 0.42 * b)
    g.draw(M._noise, S.q1, 0, 0, 0, 2.6, 2.6)
    g.setColor(0.9, 0.94, 1, 0.34 * b)
    g.draw(M._noise, S.q2, 0, 0, 0, 1.2, 1.2)
    n = n + 3
  end
  g.pop()
  M.stats.draws = M.stats.draws + 1
  M.stats.drawMs = (love.timer.getTime() - t0) * 1000
  return n
end

-- the AURORA (night, past the snowline): curtains on an arc in the northern sky, after the road's sky dome
function M.drawSky(st, f, view, vw, vh)
  local S = M.state
  if M.OFF or not (S and S.st == st) then return end
  local night = st.light and st.light.phase == "night"
  local k = (night and 1 or 0) * (S.k or 0) * (1 - (S.blz or 0))
  if k < 0.02 then return end
  local sh = shader("aurora", SH_AURORA)
  if not sh then return end
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local ex, ey, ez = eyeOf(f)
  if not S.auroraMesh then
    -- three curtains on arcs north of the road (world: the frame's +z = north is the road's way; north = -z world)
    local V = {}
    local fr = st.frame
    for c = 1, 3 do
      local dist = 4600 + c * 900
      local a0, a1 = -1.1 + c * 0.25, 1.0 - c * 0.18
      local base, top = 120 + c * 60, 1700 + c * 300 -- (2..22 deg up: the chase camera looks down; its sky is a low band)
      local N = 40
      for i = 0, N - 1 do
        local u0, u1 = i / N, (i + 1) / N
        local function pt(u, y)
          local a = a0 + (a1 - a0) * u
          local wob = 380 * sin(u * 7 + c * 1.7)
          local lx, lz = sin(a) * (dist + wob), cos(a) * (dist + wob)
          -- a direction in road units turned into the world (the frame's own turn, no offset)
          local ox, oz = fr:toWorld(0, 0)
          local wx, wz = fr:toWorld(lx, lz)
          return wx - ox, y, wz - oz
        end
        local x0, y0, z0 = pt(u0, base); local x1, y1, z1 = pt(u1, base)
        local x2, y2, z2 = pt(u1, top); local x3, y3, z3 = pt(u0, top)
        local A = 1 / c
        V[#V + 1] = { x0, y0, z0, u0, 0, 1, 1, 1, A }; V[#V + 1] = { x1, y1, z1, u1, 0, 1, 1, 1, A }; V[#V + 1] = { x2, y2, z2, u1, 1, 1, 1, 1, A }
        V[#V + 1] = { x0, y0, z0, u0, 0, 1, 1, 1, A }; V[#V + 1] = { x2, y2, z2, u1, 1, 1, 1, 1, A }; V[#V + 1] = { x3, y3, z3, u0, 1, 1, 1, 1, A }
      end
    end
    S.auroraMesh = g.newMesh({ { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 }, { "VertexColor", "float", 4 } }, V, "triangles", "static")
  end
  -- the curtains ride with the eye (the sky is infinitely far): a translation by the eye, a far projection
  local T = { 1, 0, 0, ex, 0, 1, 0, 0, 0, 0, 1, ez, 0, 0, 0, 1 }
  local vpFar = MM.mul4(MM.mul4(MM.perspective(math.rad(st.fov or 45), vw / vh, 40, 40000), view), T)
  g.push("all")
  g.setDepthMode("always", false)
  g.setMeshCullMode("none")
  g.setBlendMode("add", "premultiplied")
  g.setShader(sh)
  sendVP(sh, vpFar, -1)
  sh:send("t", S.t)
  sh:send("k", k)
  g.setColor(1, 1, 1, 1)
  g.draw(S.auroraMesh)
  g.setShader()
  g.pop()
  M.stats.aurora = M.stats.aurora + 1
end

-- the HUD line in a blizzard (the road HUD, after RoadPatch.drawHud)
function M.drawHud(st, f)
  local C = M.cur
  if M.OFF or not (C and C.st == st and (C.blz or 0) > 0.25) or not f or f.battle then return end
  local g = love.graphics
  local w = g.getDimensions()
  local L = f.layout and f:layout() or { u = 1 }
  local u = L.u or 1
  local fnt = f:font(15 * u)
  g.setFont(fnt)
  local s = M.session
  local txt = s and text(s, "hud_blizzard") or "BLIZZARD"
  local tw = fnt:getWidth(txt) + 56 * u
  local x, y = w - tw - 12 * u, 12 * u + fnt:getHeight() + 18 * u
  do local okP, HP = pcall(require, "src.colosseum.plus.outpost.OutpostHudPos"); if okP and HP.topTag then x, y = HP.topTag(x, y, tw, fnt:getHeight() + 10 * u, u, nil, nil, nil, "row2") end end -- roads16: clear of the touch R
  g.setColor(0.16, 0.26, 0.42, 0.62)
  g.rectangle("fill", x, y, tw, fnt:getHeight() + 10 * u, 5 * u, 5 * u)
  -- a little snowflake (original): three crossed strokes
  local cx, cy, r = x + 22 * u, y + (fnt:getHeight() + 10 * u) / 2, 8 * u
  g.setColor(0.9, 0.96, 1, 1)
  g.setLineWidth(max(1, 1.6 * u))
  for i = 0, 2 do local a = i * pi / 3; g.line(cx - cos(a) * r, cy - sin(a) * r, cx + cos(a) * r, cy + sin(a) * r) end
  g.print(txt, x + 40 * u, y + 5 * u)
  g.setColor(1, 1, 1, 1)
end

-- the COLD light past the snowline, the blizzard's fog and overcast (RoadPatch.lightAt wrapped)
function M.coldLight(l, k, b)
  if not (l and l.lights) or k <= 0 then return l end
  local function mix3(a, c, t) return { a[1] + (c[1] - a[1]) * t, a[2] + (c[2] - a[2]) * t, a[3] + (c[3] - a[3]) * t } end
  local night = l.phase == "night"
  -- snow country: a paler, bluer sky and horizon, a brighter blue-white ambient (the snow throws light back)
  l.sky = mix3(l.sky, night and { 0.04, 0.07, 0.16 } or { 0.52, 0.68, 0.9 }, 0.55 * k)
  l.low = mix3(l.low, night and { 0.1, 0.14, 0.24 } or { 0.84, 0.9, 0.97 }, 0.6 * k)
  local a = l.lights.amb
  l.lights.amb = mix3(a, { a[1] * 1.05 + 0.06, a[2] * 1.08 + 0.08, a[3] * 1.15 + 0.12 }, k)
  local s = l.lights.inf[1]
  s[4], s[5], s[6] = s[4] + (s[4] * 0.96 - s[4]) * k, s[5] + (s[5] * 0.98 - s[5]) * k, s[6] + (min(1.2, s[6] * 1.08) - s[6]) * k
  if l.fog then
    l.fog[3], l.fog[4], l.fog[5] = l.fog[3] + (l.low[1] - l.fog[3]) * k, l.fog[4] + (l.low[2] - l.fog[4]) * k, l.fog[5] + (l.low[3] - l.fog[5]) * k
  end
  if b > 0 then
    -- the blizzard: the fog in close, white; the sky overcast (RoadSky reads light.storm), the sun dimmed
    local wc = night and { 0.3, 0.34, 0.42 } or { 0.86, 0.89, 0.93 }
    if l.fog then
      l.fog[1] = l.fog[1] + (40 - l.fog[1]) * b
      l.fog[2] = l.fog[2] + (620 - l.fog[2]) * b
      l.fog[3], l.fog[4], l.fog[5] = l.fog[3] + (wc[1] - l.fog[3]) * b, l.fog[4] + (wc[2] - l.fog[4]) * b, l.fog[5] + (wc[3] - l.fog[5]) * b
    end
    l.low = mix3(l.low, wc, b)
    l.sky = mix3(l.sky, wc, b * 0.85)
    l.storm = max(l.storm or 0, b)
    s[4], s[5], s[6] = s[4] * (1 - 0.6 * b), s[5] * (1 - 0.6 * b), s[6] * (1 - 0.55 * b)
    local a2 = l.lights.amb
    l.lights.amb = { a2[1] + 0.1 * b, a2[2] + 0.1 * b, a2[3] + 0.12 * b }
  end
  return l
end

-- ---- the way in from Agate ---------------------------------------------------------------------------------------------
function M.driveNorth(E, f)
  local s = M.session
  local ix = s and s.field:roomIndex(f, M.ROAD)
  if not ix then return false end
  E.target = { ix = ix, entry = 1, from = f.rec and f.rec.archive, trig = -1, plusRoad = { start = "a", from = f.rec.name, to = M.ROAD } }
  E.phase, E.fade, E.armed = "out", 0, false
  E.warps = (E.warps or 0) + 1
  local Net = require("src.colosseum.plus.road.RoadNet")
  Net.lastDrive = { road = M.ROAD, start = "a", from = f.rec.name, to = M.ROAD }
  M.stats.drives = M.stats.drives + 1
  pcall(function() require("src.core.Logger").info("colosseum+ ice: DRIVE north from %s onto %s", tostring(f.rec.name), M.ROAD) end)
  return true
end

M.FROM = { M3_out = true }
function M.installEvents(E)
  if not E or E._iceRoad or not E._plusRoad then return false end
  E._iceRoad = true
  local oOpen = E.openMap
  function E:openMap(...)
    local s = M.session
    if M.OFF or not s or self._plusTravelGo or self._iceSkip then self._iceSkip = nil; return oOpen(self, ...) end
    if self.map or self.choiceBox then return oOpen(self, ...) end
    local f = self.f
    local here = f and f.rec and f.rec.name
    if not (here and M.FROM[here] and M.roadOpen(s.store)) then return oOpen(self, ...) end
    local me, args = self, { ... }
    self.armed = false
    M.stats.choices = M.stats.choices + 1
    self.choiceBox = { sel = 1, opts = { text(s, "road_opt_north"), text(s, "road_opt_other"), text(s, "road_opt_stay") }, plus = true, cb = function(i)
      if i == 0 then M.driveNorth(me, f)
      elseif i == 1 then me._iceSkip = true; me:openMap(unpack(args))
      else me.armed = false end
    end }
    pcall(s.toast, s, text(s, "road_choice"), 4)
  end
  return true
end

-- ---- install (PlusBoot's "-- ice" line) -----------------------------------------------------------------------------------
M.SNOW_KIT = { n = { 2, 4 }, spread = 140, step = 460, off = { 220, 1700 }, far = 2400, items = {
  { "original3.orre_pine", 5, 0.9, 1.4 }, { "agate.spire_tree_a", 1, 0.8, 1.0 },
  { "original3.basalt_rock", 3, 1.0, 1.7 }, { "original3.fallen_log", 1, 1, 1.2, false }, { "desert.stone_c", 1, 1, 1.4, false } } }

function M.tick(s, f, dt)
  M.session = s
  -- the Agate choice (after RoadNet's own openMap wrap)
  if f and f.events then
    local E = getmetatable(f.events) and getmetatable(f.events).__index
    if E and not E._iceRoad and E._plusRoad then pcall(M.installEvents, E) end
  end
  local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]
  local st = RP and RP.state
  if st and st.f == f and isIce(st) then
    local ok, err = pcall(M.update, st, dt)
    if not ok then M.lastError = tostring(err) end
  elseif M.state then
    M.release(M.state); M.state = nil; M.cur = nil
  end
end

function M.install(session)
  M.session = session
  if M._installed then return end
  M._installed = true
  local RP = require("src.colosseum.plus.road.RoadPatch")
  local oTick, oGate, oLight, oHud = RP.tick, RP.gateAt, RP.lightAt, RP.drawHud
  RP.tick = function(sess, f, dt, ...)
    local r = oTick(sess, f, dt, ...)
    local ok, err = pcall(M.tick, sess, f, dt)
    if not ok then M.lastError = tostring(err) end
    return r
  end
  -- the far end of the Frostline Road is the great glacier: no gate hands off there
  RP.gateAt = function(st, ...)
    local w = oGate(st, ...)
    if w == "b" and isIce(st) and not M.OFF then M.stats.gateHeld = M.stats.gateHeld + 1; return nil end
    return w
  end
  RP.lightAt = function(minute, ...)
    local l = oLight(minute, ...)
    local C = M.cur
    if not M.OFF and C and l then
      local ok = pcall(M.coldLight, l, C.k or 0, (C.blz or 0) * (C.k or 0))
      if ok then M.stats.lights = M.stats.lights + 1 end
    end
    return l
  end
  RP.drawHud = function(st, f, ...)
    local r = oHud(st, f, ...)
    pcall(M.drawHud, st, f)
    return r
  end
  -- no DRIVE pick lands on this road (its `b` names Agate only for RoadNet.validate)
  pcall(function()
    local Net = require("src.colosseum.plus.road.RoadNet")
    local oB = Net.between
    Net.between = function(roads, from, to, ...)
      if M.OFF or not M.session then return oB(roads, from, to, ...) end
      local list = {}
      for _, r in ipairs(roads or {}) do if r.room ~= M.ROAD then list[#list + 1] = r else M.stats.betweenSkips = M.stats.betweenSkips + 1 end end
      return oB(list, from, to, ...)
    end
  end)
  -- the far end: no vista of Agate, no gate mesh (the glacier stands there)
  pcall(function()
    local RV = require("src.colosseum.plus.road.RoadVista")
    local oV = RV.build
    RV.build = function(st, f, sess, ...)
      if not (isIce(st) and st.segDef and not M.OFF) then return oV(st, f, sess, ...) end
      local def = st.segDef
      local proxy = setmetatable({ b = false }, { __index = def })
      st.segDef = proxy
      local ok, r = pcall(oV, st, f, sess, ...)
      st.segDef = def
      st.vista = st.vista or {}
      st.vista.b = st.vista.b or { none = true }
      if not ok then error(r, 0) end
      return st.vista
    end
    local RG = require("src.colosseum.plus.road.RoadGate")
    local oG = RG.build
    RG.build = function(seg, segDef, gateAt, skip, ...)
      local out = oG(seg, segDef, gateAt, skip, ...)
      local s = M.session
      local RPs = package.loaded["src.colosseum.plus.road.RoadPatch"]
      local f = s and s.field and s.field:field()
      if not M.OFF and f and f.rec and f.rec.name == M.ROAD and type(out) == "table" then
        local keep = {}
        for _, e in ipairs(out) do if e.which ~= "b" then keep[#keep + 1] = e elseif e.mesh and e.mesh.release then pcall(e.mesh.release, e.mesh) end end
        return keep
      end
      local _ = RPs
      return out
    end
  end)
  -- the sky's aurora (after the road's sky dome)
  pcall(function()
    local RS = require("src.colosseum.plus.road.RoadSky")
    local oS = RS.draw
    RS.draw = function(st, f, view, vw, vh, ...)
      local r = oS(st, f, view, vw, vh, ...)
      local ok, err = pcall(M.drawSky, st, f, view, vw, vh)
      if not ok then M.lastError = tostring(err) end
      return r
    end
  end)
  -- the world meshes, flakes, blizzard screen (in the road's canvas, after Weather's layer)
  pcall(function()
    local W = require("src.colosseum.plus.weather.Weather")
    local oD = W.draw3d
    W.draw3d = function(st, field, vp, view, vw, vh, ...)
      local n = oD(st, field, vp, view, vw, vh, ...) or 0
      local ok, m = pcall(M.draw3d, st, field, vp, view, vw, vh)
      if not ok then M.lastError = tostring(m) end
      return n + (ok and m or 0)
    end
  end)
  -- battles in a blizzard begin in HAIL (battle/Weather1's field provider; plus/weather keeps its sandstorms)
  pcall(function()
    local W1 = require("src.colosseum.battle.Weather1")
    local oP = W1.fieldProvider
    W1.fieldProvider = function(app, ...)
      local C = M.cur
      if not M.OFF and C and ((C.blz or 0) * (C.k or 0)) >= M.BATTLE_MIN then
        local okF, f = pcall(function() return M.session.field:field() end)
        if not (app and okF and f and app.f ~= f) then M.stats.hail = M.stats.hail + 1; return "hail" end
      end
      if oP then return oP(app, ...) end
      return nil
    end
  end)
  -- the snow kit for the road biomes' decor (road/RoadBiomeDecor: the segment's decor.flavour = "snow")
  pcall(function()
    local RBD = require("src.colosseum.plus.road.RoadBiomeDecor")
    RBD.KITS.snow = RBD.KITS.snow or M.SNOW_KIT
    if RBD.DECAL_KIT then RBD.DECAL_KIT.snow = RBD.DECAL_KIT.snow or { "stones" } end
  end)
end

return M
