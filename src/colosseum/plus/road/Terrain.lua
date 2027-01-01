-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPEN ROAD, round 4 feasibility patch: ORIGINAL generated desert
-- terrain (no disc data) in the plan's chunk shape (COLOSSEUM_PLUS.md 15.5):
-- square chunks of 2,048 u, a 65 x 65 height grid (32 u spacing), a
-- surface kind per cell (sand / hardpan / road), drawn as ordinary .cmdl
-- meshes (CmdlFormat.build -> CmdlMesh) so the port's renderer and gfx
-- presets draw them like a room. Heights come from a seeded value noise plus
-- a flattened road strip along +z through x = 0.
--
-- Clean-remaster palette (15.9.2): sand #D9B98A, hardpan #C7A27A, road
-- #A88C6A with a lighter centre line; colours are vertex colours (de-lit,
-- the light set does the shading).

local Cmdl = require("src.colosseum.CmdlFormat")

local T = {}
T.CHUNK = 2048
T.N = 65            -- grid points per side
T.STEP = 32         -- T.CHUNK / (T.N - 1)
T.ROAD_HALF = 56    -- road half width (u)
T.SHOULDER = 64     -- flattened shoulder beyond the road
T.KIND = { sand = 1, hardpan = 2, road = 3 }
T.COLOURS = { [1] = { 217, 185, 138 }, [2] = { 199, 162, 122 }, [3] = { 168, 140, 106 } }

local floor, sqrt, abs = math.floor, math.sqrt, math.abs

-- deterministic value noise (integer hash -> [0, 1))
local function hash(ix, iz, seed)
  -- every product stays below 2^53 (exact in doubles, JIT on or off)
  local h = (ix * 73856093 + iz * 19349663 + seed * 83492791) % 2147483647
  if h < 0 then h = h + 2147483647 end
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271 + iz % 977) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
local function smooth(t) return t * t * (3 - 2 * t) end
local function vnoise(x, z, cell, seed)
  local fx, fz = x / cell, z / cell
  local ix, iz = floor(fx), floor(fz)
  local tx, tz = smooth(fx - ix), smooth(fz - iz)
  local a, b = hash(ix, iz, seed), hash(ix + 1, iz, seed)
  local c, d = hash(ix, iz + 1, seed), hash(ix + 1, iz + 1, seed)
  return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * tz
end

-- the height field (world units) at x, z
function T.height(x, z, seed)
  seed = seed or 4
  local h = (vnoise(x, z, 900, seed) - 0.5) * 90 + (vnoise(x, z, 260, seed + 1) - 0.5) * 34 + (vnoise(x, z, 90, seed + 2) - 0.5) * 6
  -- long dune ridges across the road
  h = h + math.sin(z / 380 + vnoise(x, z, 600, seed + 3) * 3) * 10
  -- the road and its shoulder are flattened toward a gentle grade
  local d = abs(x - T.roadX(z))
  local base = math.sin(z / 1500) * 12
  if d < T.ROAD_HALF then return base end
  if d < T.ROAD_HALF + T.SHOULDER then
    local t = smooth((d - T.ROAD_HALF) / T.SHOULDER)
    return base + (h - base) * t
  end
  return h
end

-- the road's centre line: a gentle S along +z
function T.roadX(z) return math.sin(z / 1700) * 220 end

function T.kind(x, z, seed)
  local d = abs(x - T.roadX(z))
  if d < T.ROAD_HALF then return T.KIND.road end
  if vnoise(x, z, 340, (seed or 4) + 7) > 0.62 then return T.KIND.hardpan end
  return T.KIND.sand
end

-- one chunk (cx, cz chunk coordinates; origin at the chunk's min corner)
-- -> { cx, cz, x0, z0, h = { [i] }, kind = { [i] }, mesh bytes, info }
function T.chunk(cx, cz, seed)
  seed = seed or 4
  local N, S = T.N, T.STEP
  local x0, z0 = cx * T.CHUNK, cz * T.CHUNK
  local h, kind = {}, {}
  for j = 0, N - 1 do
    for i = 0, N - 1 do
      local x, z = x0 + i * S, z0 + j * S
      h[j * N + i + 1] = T.height(x, z, seed)
      kind[j * N + i + 1] = T.kind(x, z, seed)
    end
  end
  local function H(i, j)
    i = math.max(0, math.min(N - 1, i)); j = math.max(0, math.min(N - 1, j))
    return h[j * N + i + 1]
  end
  local verts, n = {}, 0
  local function put(i, j)
    local x, z = x0 + i * S, z0 + j * S
    local y = H(i, j)
    local nx, ny, nz = H(i - 1, j) - H(i + 1, j), 2 * S, H(i, j - 1) - H(i, j + 1)
    local l = sqrt(nx * nx + ny * ny + nz * nz)
    local k = kind[j * N + i + 1]
    local c = T.COLOURS[k]
    local shade = 0.94 + 0.06 * vnoise(x, z, 40, seed + 9) -- a little grain, no baked light
    local r, g, b = c[1] * shade, c[2] * shade, c[3] * shade
    if k == T.KIND.road and abs(x - T.roadX(z)) < 3 and (floor(z / 60) % 2 == 0) then r, g, b = 226, 214, 186 end -- centre dashes
    verts[n + 1], verts[n + 2], verts[n + 3] = x, y, z
    verts[n + 4], verts[n + 5] = i / (N - 1), j / (N - 1)
    verts[n + 6], verts[n + 7], verts[n + 8], verts[n + 9] = r, g, b, 255
    verts[n + 10], verts[n + 11], verts[n + 12] = nx / l, ny / l, nz / l
    n = n + 12
  end
  for j = 0, N - 2 do
    for i = 0, N - 2 do
      put(i, j); put(i, j + 1); put(i + 1, j)
      put(i + 1, j); put(i, j + 1); put(i + 1, j + 1)
    end
  end
  local bytes, info = Cmdl.build({ meshes = { { verts = verts, diffuse = { 255, 255, 255, 255 }, renderMode = 4 } } }, function() return nil end)
  return { cx = cx, cz = cz, x0 = x0, z0 = z0, h = h, kind = kind, bytes = bytes, info = info, seed = seed }
end

-- bilinear height + normal from a chunk's grid
function T.sample(ch, x, z)
  local N, S = T.N, T.STEP
  local fx, fz = (x - ch.x0) / S, (z - ch.z0) / S
  local i, j = floor(fx), floor(fz)
  if i < 0 then i = 0 elseif i > N - 2 then i = N - 2 end
  if j < 0 then j = 0 elseif j > N - 2 then j = N - 2 end
  local tx, tz = math.max(0, math.min(1, fx - i)), math.max(0, math.min(1, fz - j))
  local h = ch.h
  local a, b = h[j * N + i + 1], h[j * N + i + 2]
  local c, d = h[(j + 1) * N + i + 1], h[(j + 1) * N + i + 2]
  local y = (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * tz
  -- the plane's normal (from the cell's slopes)
  local dx = ((b - a) * (1 - tz) + (d - c) * tz) / S
  local dz = ((c - a) * (1 - tx) + (d - b) * tx) / S
  local l = sqrt(dx * dx + 1 + dz * dz)
  local k = ch.kind[floor(fz + 0.5) * N + floor(fx + 0.5) + 1] or T.KIND.sand
  return y, -dx / l, 1 / l, -dz / l, k
end

-- =====================================================================================
-- ROUND 5: ROAD SEGMENTS (OR-R1). A segment is described by its + room's data
-- (`segment = { seed, chunks = { x0, x1, z0, z1 }, curve = { {z, x}, ... }, grade }`);
-- the road centre follows the curve (Catmull-Rom through the points), the
-- road's own height follows a gentle grade along z, the desert around it is
-- dunes + low hills + flat-topped rock OUTCROPS (mesas, kept away from the road).
-- Surface kinds per grid point: sand / hardpan / road / ROCK (steep or outcrop);
-- a coarse ZONE grid (16 x 16 cells of 128 u per chunk, 15.4) for the biome
-- encounters; meshes are TEXTURED (road/TerrainTex detail maps, one part per
-- kind) with the palette BLENDED per vertex over the neighbouring kinds, at
-- three levels of detail (step 1 / 2 / 4) with skirts against cracks.
T.KIND.rock = 4
T.COLOURS[4] = { 178, 112, 82 }          -- red rock #B2603E lifted toward the strata #C9805A (15.9.2)
T.ROAD_COLOUR = { 150, 124, 96 }         -- a segment's road: packed dirt, darker than the hardpan around it
T.ZONE_CELLS = 16                        -- per chunk side (128 u cells)
T.ZONE_ROAD = 120                        -- road half width + shoulder: zone 0 (no encounters, OR2 lore)
T.OUTCROP_KEEP = 520                     -- no outcrop this close to the road centre
T.ROCK_NY = 0.86                         -- steeper than ~31 deg: rock
-- ROAD round 1: water and oasis kinds (road/RoadRiver): 5 deep water (blocks), 6 shallow water / ford
-- (slow, splash), 7 a dry wash's bed, 8 oasis green; each drawn with one of the four detail maps (TEXK)
T.KIND.water, T.KIND.shallow, T.KIND.wash, T.KIND.green = 5, 6, 7, 8
T.COLOURS[5] = { 74, 112, 118 }          -- a river / pool bed under the disc's water (deep teal)
T.COLOURS[6] = { 138, 136, 112 }         -- wet sand at the water's edge and in fords
T.COLOURS[7] = { 214, 192, 150 }         -- a dry wash's pale sand bed
T.COLOURS[8] = { 112, 140, 84 }          -- oasis green (#5E8F4B lifted to the sand's value range)
T.TEXK = { [5] = 4, [6] = 1, [7] = 1, [8] = 1 }
T.KINDS = 8

-- Catmull-Rom through { {z, x}, ... } sorted by z; flat beyond the ends
function T.curve(points)
  local P = {}
  for i, p in ipairs(points or {}) do P[i] = { p[1], p[2] } end
  table.sort(P, function(a, b) return a[1] < b[1] end)
  if #P == 0 then return function() return 0 end end
  return function(z)
    if z <= P[1][1] then return P[1][2] end
    if z >= P[#P][1] then return P[#P][2] end
    local i = 1
    while P[i + 1] and P[i + 1][1] < z do i = i + 1 end
    local p0, p1, p2, p3 = P[i - 1] or P[i], P[i], P[i + 1], P[i + 2] or P[i + 1]
    local t = (z - p1[1]) / (p2[1] - p1[1])
    local t2, t3 = t * t, t * t * t
    return 0.5 * ((2 * p1[2]) + (-p0[2] + p2[2]) * t + (2 * p0[2] - 5 * p1[2] + 4 * p2[2] - p3[2]) * t2
      + (-p0[2] + 3 * p1[2] - 3 * p2[2] + p3[2]) * t3)
  end
end

local function sstep(e0, e1, x)
  local t = (x - e0) / (e1 - e0)
  if t < 0 then t = 0 elseif t > 1 then t = 1 end
  return t * t * (3 - 2 * t)
end

-- def: the room's `segment` table -> a segment object.
-- Round 6: an optional ROAD FRAME (road/RoadFrame): the segment's own numbers (curve, chunks,
-- stops) are ROAD coordinates (z along the road from end a, x across); the world sees the
-- segment turned the way the world map shows. s.height / s.kindAt / s.roadDist take WORLD
-- points; s.heightL / s.kindL / s.roadX take road points. Without a frame d = 0: road = world.
T.PLAZA = 1300         -- round 6: the last u before each end: a flat plaza for the gate + town impostor
T.FLAT_PAD = 36        -- ROAD round 1: the road's flat band reaches one grid step past its edge (the ribbon is never covered)
T.PLAZA_HALF = 900     -- its half width across the road
function T.segment(def, frame)
  if type(def.falls) == "table" and not def.falls7Expanded then def = require("src.colosseum.plus.road.RoadFalls").expand(def) end -- road7: WATERFALLS add their plunge pools / streams (road/RoadFalls)
  local s = { def = def, seed = tonumber(def.seed) or 11, grade = tonumber(def.grade) or 150 }
  -- ROAD round 1: per-segment road width and terrain character (mesas / relief / tint), canyons
  s.roadHalf = tonumber(def.roadHalf) or T.ROAD_HALF
  local TP = type(def.terrain) == "table" and def.terrain or {}
  local OUT_T = tonumber(TP.outcrop) or 0.64
  local OUT_H = tonumber(TP.outcropH) or 120
  local RELIEF = tonumber(TP.relief) or 1
  local DUNES = tonumber(TP.dunes) or 1
  local HARD_T = tonumber(TP.hardpan) or 0.6 -- lower = more hardpan (a salt pan)
  local SANDS = type(def.legendSands) == "table" and def.legendSands or {} -- legends r9: { { x, z, r } } road units: sand only (kindL)
  s.tint = type(TP.tint) == "table" and TP.tint or nil
  s.roadColour = type(TP.road) == "table" and TP.road or nil
  s.texk = type(TP.texk) == "table" and TP.texk or nil -- polish5: per-segment detail maps per kind (the Northreach wears SNOW, road/TerrainTex kind 5)
  local CANYONS = type(def.canyons) == "table" and def.canyons or {}
  local fr = frame or require("src.colosseum.plus.road.RoadFrame").new(0)
  s.frame = fr
  local c = def.chunks or { x0 = -2, x1 = 1, z0 = 0, z1 = 9 }
  -- the road rectangle (road units)
  s.lx0, s.lz0 = c.x0 * T.CHUNK, c.z0 * T.CHUNK
  s.lx1, s.lz1 = (c.x1 + 1) * T.CHUNK, (c.z1 + 1) * T.CHUNK
  s.length = def.length or (s.lz1 - s.lz0)
  -- its world bounding box and world chunk range
  local wx0, wz0, wx1, wz1 = math.huge, math.huge, -math.huge, -math.huge
  for _, p in ipairs({ { s.lx0, s.lz0 }, { s.lx1, s.lz0 }, { s.lx0, s.lz1 }, { s.lx1, s.lz1 } }) do
    local x, z = fr:toWorld(p[1], p[2])
    wx0, wz0, wx1, wz1 = math.min(wx0, x), math.min(wz0, z), math.max(wx1, x), math.max(wz1, z)
  end
  s.x0, s.z0, s.x1, s.z1 = wx0, wz0, wx1, wz1
  s.cx0, s.cz0 = floor(wx0 / T.CHUNK + 1e-6), floor(wz0 / T.CHUNK + 1e-6)
  s.cx1, s.cz1 = math.ceil(wx1 / T.CHUNK - 1e-6) - 1, math.ceil(wz1 / T.CHUNK - 1e-6) - 1
  s.roadX = T.curve(def.curve or { { 0, 0 } })
  local seed, grade = s.seed, s.grade
  -- the road's height along z (both ends at 0, so the gates sit at a known height)
  local function base0(z)
    local e = sstep(0, 900, z) * sstep(0, 900, s.length - z)
    return ((vnoise(0, z, 1900, seed + 5) - 0.5) * grade + math.sin(z / 1500) * 10) * e
  end
  -- ROAD round 1: rivers / washes / pools (road/RoadRiver): the road rises onto bridges, dips into fords
  local RR = require("src.colosseum.plus.road.RoadRiver")
  local W = RR.prep(def, s.roadX, base0)
  s.water = W
  -- ROAD round 2: the SEA ROUTE (road/RoadSea: open water + islands) and FLATS (outpost plazas: the land and the
  -- road near them level at the flat's own height `y`, so data can place kit buildings at a known y)
  local SEA = require("src.colosseum.plus.road.RoadSea").prep(def.sea, s.seed)
  s.sea, W.sea = SEA, SEA
  if SEA then W.seaHeight = function(x, z) return require("src.colosseum.plus.road.RoadSea").height(SEA, x, z) end end
  local FLATS = type(def.flats) == "table" and def.flats or {}
  s.flats = FLATS
  local hasWater = #W.rivers > 0 or #W.pools > 0 or SEA ~= nil
  local function flatBase(z, b)
    for _, fl in ipairs(FLATS) do
      if fl.road ~= false and math.abs(fl.x - s.roadX(fl.z)) < (fl.r or 300) + 700 then
        local w = sstep((fl.r or 300) + (fl.ramp or 400), fl.r or 300, abs(z - fl.z))
        if w > 0 then b = b + ((fl.y or 0) - b) * w end
      end
    end
    return b
  end
  function s.base(z)
    if #W.crossings == 0 then return #FLATS > 0 and flatBase(z, base0(z)) or base0(z) end
    local b = RR.baseAdjust(W, z, base0(z))
    return #FLATS > 0 and flatBase(z, b) or b
  end
  -- 1 inside a flat's radius .. 0 beyond its ramp, and that flat
  function s.flatAt(x, z)
    local bw, bf = 0, nil
    for _, fl in ipairs(FLATS) do
      local d = sqrt((x - fl.x) ^ 2 + (z - fl.z) ^ 2)
      local w = sstep((fl.r or 300) + (fl.ramp or 400), fl.r or 300, d)
      if w > bw then bw, bf = w, fl end
    end
    return bw, bf
  end
  -- round 6: how flat the end plazas are at a road point (1 = flat)
  function s.plaza(x, z)
    local dz = math.min(z, s.length - z)
    if dz >= T.PLAZA then return 0 end
    return sstep(T.PLAZA, T.PLAZA - 300, dz) * sstep(T.PLAZA_HALF + 300, T.PLAZA_HALF, abs(x))
  end
  function s.outcropL(x, z)
    local d = abs(x - s.roadX(z))
    if d < T.OUTCROP_KEEP then return 0 end
    local wx, wz = fr:toWorld(x, z)
    local m = vnoise(wx, wz, 760, seed + 11)
    local keep = sstep(T.OUTCROP_KEEP, T.OUTCROP_KEEP + 300, d)
    return sstep(OUT_T, OUT_T + 0.05, m) * keep * (1 - s.plaza(x, z))
  end
  -- ROAD round 1: how deep in a canyon a road point is (0 none .. 1), and its wall height
  local function canyonL(z)
    local best, wall, half = 0, 0, 0
    for _, c in ipairs(CANYONS) do
      local e = sstep(c[1] or c.z0 or 0, (c[1] or c.z0 or 0) + 600, z) * sstep(c[2] or c.z1 or 0, (c[2] or c.z1 or 0) - 600, z)
      if e > best then best, wall, half = e, tonumber(c.wall) or 180, tonumber(c.half) or 230 end
    end
    return best, wall, half
  end
  -- the noise is sampled at WORLD points (one desert under every road through it); the road's
  -- own shape (curve, grade, shoulder, plazas) in road units
  do local okO, O = pcall(require, "src.colosseum.plus.road.RoadOffroad1"); if okO and O and O.install then pcall(O.install, s, def, T, fr) end end -- offroad1: the land beside / beyond the road shaped by biome (road/RoadOffroad1)
  do local okC, C = pcall(require, "src.colosseum.plus.road.RoadCrater"); if okC and C and C.install then pcall(C.install, s, def, T, fr) end end -- postgame12: impact craters in the ground (R13's METEOR SCAR; road/RoadCrater)
  do local okB, B = pcall(require, "src.colosseum.plus.road.RoadBore11"); if okB and B and B.install then pcall(B.install, s, def, T, fr) end end -- build11: tunnels / walk-in caves carved into the canyon walls (road/RoadBore11)
  local function landL(x, z)
    local rx = s.roadX(z)
    local base = s.base(z)
    local d = abs(x - rx)
    if d < s.roadHalf + T.FLAT_PAD then return base, true end
    local wx, wz = fr:toWorld(x, z)
    local h = ((vnoise(wx, wz, 900, seed) - 0.5) * 110 + (vnoise(wx, wz, 260, seed + 1) - 0.5) * 38) * RELIEF + (vnoise(wx, wz, 90, seed + 2) - 0.5) * 6
    h = h + math.sin(z / 380 + vnoise(wx, wz, 600, seed + 3) * 3) * 12 * DUNES
    local o = s.outcropL(x, z)
    if o > 0 then h = h + o * (OUT_H + 40 * vnoise(wx, wz, 300, seed + 12)) end
    -- ROAD round 1: canyon walls rise beside the road (rock by their steepness)
    if #CANYONS > 0 then
      local e, wall, half = canyonL(z)
      if e > 0 then h = h + e * wall * sstep(half, half + 170, d) * (0.8 + 0.4 * vnoise(wx, wz, 220, seed + 14)) end
    end
    if s.offroad then h = s.offroad(x, z, h, d, wx, wz) end -- offroad1: dunes / mesas / gullies / rises off the road (road/RoadOffroad1)
    h = base + h * sstep(0, 1, (d - s.roadHalf - T.FLAT_PAD) / (s.shoulderW and s.shoulderW(x, z, h, d) or T.SHOULDER)) -- offroad5: the shoulder ramp widens where the land drops far below the road (road/RoadOffroad1.easeInstall)
    local p = s.plaza(x, z)
    if p > 0 then h = h + (base - h) * p end
    if #FLATS > 0 then local fw, fl = s.flatAt(x, z); if fw > 0 then h = h + ((fl.y or 0) - h) * fw end end -- ROAD round 2
    return h, d < s.roadHalf + T.SHOULDER
  end
  s.landL = landL
  -- pools sit in their own flattened basin: the water level from the land at the centre (once)
  for _, pl in ipairs(W.pools) do pl.level = tonumber(pl.def.level) or (math.min((landL(pl.x, pl.z)), s.base(pl.z) + 10) - 4) end -- in low ground (15.13); road7: a fixed level (a waterfall's plunge pool)
  function s.heightL(x, z)
    if SEA then -- ROAD round 2: the sea route: islands out of the water, flats (the island town's quay) on them
      local h = W.seaHeight(x, z)
      if #FLATS > 0 then local fw, fl = s.flatAt(x, z); if fw > 0 and h > SEA.level - 20 then h = h + ((fl.y or 0) - h) * fw end end
      return h
    end
    local h, onRoad = landL(x, z)
    if not hasWater then return h end
    -- rivers / washes: the channel + banks override (also under the road: a bridge spans it), the valley
    -- eases the land down to the river (not the road)
    local inBed = false -- roadkit1
    local chan = false -- road7: inside a stream's channel + banks (a pool's flat ring keeps it: streams leave plunge pools / lakes)
    for _, rv in ipairs(W.rivers) do
      local d, sAlong = RR.nearest(rv, x, z)
      if d then
        local c = RR.carve(rv, d, sAlong, h, onRoad)
        if inBed and d > rv.hw then c = nil end -- roadkit1: a side arm's banks never close the river it leaves (water2: no river's banks do: a wedge of land stood in R5's river at the bridge)
        if d <= rv.hw then inBed = true end
        if c then
          if d <= rv.hw + rv.bank then h = c; if rv.def.fall or rv.def.keepChannel then chan = true end
          elseif not onRoad then h = c end
        end
      end
    end
    for _, pl in ipairs(W.pools) do
      local d = RR.poolD(pl, x, z) -- road7: a lake's lobed shore
      local reach = pl.r + pl.flat
      if d < reach then
        local L = pl.level
        if d <= pl.r then h = L - pl.depth * (1 - (d / pl.r) ^ 2)
        elseif chan or inBed then -- road7: the stream's channel runs on through the ring (water2: any river's bed)
        else
          local t = sstep(pl.r, reach, d)
          h = (L + 3) + (h - (L + 3)) * t
        end
        if pl.islands then local ih = RR.islandH(pl, x, z); if ih and ih > h then h = ih end end -- road7: islands rise out of the lake
      end
    end
    return h
  end
  function s.kindL(x, z, noRoad)
    if SEA then -- ROAD round 2: water / wading edge / beach / island scrub and rock; no road
      local h = s.heightL(x, z)
      local cls = require("src.colosseum.plus.road.RoadSea").classify(SEA, h)
      if cls == "deep" then return T.KIND.water end
      if cls == "shallow" then return T.KIND.shallow end
      if s.flatAt(x, z) > 0.6 then return T.KIND.hardpan end
      if h < SEA.level + 9 then return T.KIND.sand end
      local wx, wz = fr:toWorld(x, z)
      if vnoise(wx, wz, 300, seed + 21) > 0.5 then return T.KIND.green end
      return T.KIND.sand
    end
    local d = noRoad and math.huge or abs(x - s.roadX(z))
    if #FLATS > 0 and d >= s.roadHalf and s.flatAt(x, z) > 0.7 then return T.KIND.hardpan end -- ROAD round 2: an outpost's plaza
    -- ROAD round 1: water first (a bridge's road is the deck mesh; the carved channel under it is water)
    if hasWater then
      local cls, _, wv, wd = RR.waterAt(W, x, z)
      if cls == "deep" then return T.KIND.water end
      if cls == "shallow" then return T.KIND.shallow end
      -- a dry wash: the road keeps its own surface across the bed (no saw-tooth of two textures on the road)
      if (cls == "bed" or (cls == "bank" and wv and wv.dry)) and d < s.roadHalf then return T.KIND.road end
      if cls == "bed" then return T.KIND.wash end
      if cls == "bank" and wv and wv.dry then return T.KIND.wash end
      if wv and not wv.pts and wd and wd <= wv.r + wv.green then return T.KIND.green end
      if not cls then
        for _, pl in ipairs(W.pools) do
          local dd = RR.poolD(pl, x, z) -- road7
          if dd <= pl.r + pl.green then return dd <= pl.r and T.KIND.shallow or T.KIND.green end
        end
      end
    end
    if d < s.roadHalf then return T.KIND.road end
    if s.outcropL(x, z) > 0.5 then return T.KIND.rock end
    if s.plaza(x, z) > 0.6 then return T.KIND.hardpan end
    for _, sp in ipairs(SANDS) do local dx, dz, r = x - (sp[1] or sp.x or 0), z - (sp[2] or sp.z or 0), sp[3] or sp.r or 120; if dx * dx + dz * dz < r * r then return T.KIND.sand end end -- legends r9: a trail mouth's drifted sand (def.legendSands, legends/LegendRoad roadMark `sand`): no crust patch's hard texture edge through its view
    if s.offroadKind then local ko = s.offroadKind(x, z); if ko then return ko end end -- offroad1: gully beds / mesa tops wear the crust (road/RoadOffroad1)
    local wx, wz = fr:toWorld(x, z)
    local hx, hz, hj = wx, wz, 0; if s.hardWarp then hx, hz, hj = s.hardWarp(wx, wz) end -- offroad4: crust pans warped (their square level lines read as lighter rectangles; road/RoadOffroad1.hardWarp)
    if vnoise(hx, hz, 340, seed + 7) + hj > HARD_T then return T.KIND.hardpan end
    return T.KIND.sand
  end
  -- world-point wrappers
  function s.height(x, z) local lx, lz = fr:toLocal(x, z); return s.heightL(lx, lz) end
  function s.kindAt(x, z, noRoad) local lx, lz = fr:toLocal(x, z); return s.kindL(lx, lz, noRoad) end
  function s.outcrop(x, z) local lx, lz = fr:toLocal(x, z); return s.outcropL(lx, lz) end
  function s.roadDist(x, z) local lx, lz = fr:toLocal(x, z); return abs(lx - s.roadX(lz)), lx, lz end
  -- ROAD round 1: the water at a world point (road/RoadRiver.waterAt in road units) and the deck height
  function s.waterAt(x, z) local lx, lz = fr:toLocal(x, z); return RR.waterAt(W, lx, lz) end
  function s.deckAt(x, z) if #W.crossings == 0 and not W.walks then return nil end local lx, lz = fr:toLocal(x, z); return RR.deckAt(W, lx, lz, s.roadX, s.roadHalf) end -- road7: + footbridges
  -- a point on the road centre (world x, z) and the road's world heading there
  function s.roadPoint(z) return fr:toWorld(s.roadX(z), z) end
  function s.roadHeading(z, back)
    local dx = s.roadX(z + 20) - s.roadX(z - 20)
    local h = math.atan2(dx, 40) + fr.dir
    if back then h = h + math.pi end
    return h
  end
  -- does a world chunk touch the road rectangle?
  function s.chunkUsed(cx, cz)
    if cx < s.cx0 or cx > s.cx1 or cz < s.cz0 or cz > s.cz1 then return false end
    local mx, mz = (cx + 0.5) * T.CHUNK, (cz + 0.5) * T.CHUNK
    local lx, lz = fr:toLocal(mx, mz)
    local m = T.CHUNK * 0.71
    return lx > s.lx0 - m and lx < s.lx1 + m and lz > s.lz0 - m and lz < s.lz1 + m
  end
  if def.regions or def.lava or def.seabed or (type(def.sea) == "table" and def.sea.rings) then require("src.colosseum.plus.road.RoadBiome").apply(s, def, T) end -- road3: biomes / lava / the seabed map (road/RoadBiome)
  if def.vales or def.mesas then require("src.colosseum.plus.road.RoadVale1").apply(s, def, T) end -- roadkit1: hidden valleys, plateaus, ramps (road/RoadVale1)
  if type(def.falls) == "table" and #def.falls > 0 then require("src.colosseum.plus.road.RoadFalls").apply(s, def, T) end -- road7: the waterfalls' cliffs (road/RoadFalls)
  if def.bores11 then require("src.colosseum.plus.road.RoadVale1").lanes(s, def) end -- roadkit1: the caves' and tunnels' ways in, never steeper than a bike climbs
  if def.ramps then require("src.colosseum.plus.road.RoadVale1").ramps(s, def) end -- roadkit1
  if #W.crossings > 0 or W.walks then require("src.colosseum.plus.road.RoadVale1").seats(s) end -- roadkit1: both ends of every bridge on the ground
  if def.dress1 then require("src.colosseum.plus.road.RoadDress1").install(s, def, T) end -- roaddress1: the painted ground of the filled places
  if type(def.track) == "table" then require("src.colosseum.plus.road.RoadTrack").install(s, def, T) end -- cprail1: a railway's own grade, the land graded to it (road/RoadTrack)
  return s
end

-- a chunk's grid: heights, kinds (incl. ROCK on steep ground), the zone grid
function T.grid(s, cx, cz)
  local N, S = T.N, T.STEP
  local x0, z0 = cx * T.CHUNK, cz * T.CHUNK
  local h, kind = {}, {}
  for j = 0, N - 1 do
    for i = 0, N - 1 do
      local x, z = x0 + i * S, z0 + j * S
      h[j * N + i + 1] = s.height(x, z)
      kind[j * N + i + 1] = s.kindAt(x, z)
    end
  end
  -- steep ground is rock (normal from the grid; borders sample the height function)
  local function H(i, j)
    if i >= 0 and i < N and j >= 0 and j < N then return h[j * N + i + 1] end
    return s.height(x0 + i * S, z0 + j * S)
  end
  for j = 0, N - 1 do
    for i = 0, N - 1 do
      local k = j * N + i + 1
      if kind[k] ~= T.KIND.road and kind[k] < T.KIND.water then -- (ROAD r1: water / wash / green keep their kind)
        local nx, ny, nz = H(i - 1, j) - H(i + 1, j), 2 * S, H(i, j - 1) - H(i, j + 1)
        if ny / sqrt(nx * nx + ny * ny + nz * nz) < T.ROCK_NY then kind[k] = T.KIND.rock end
      end
    end
  end
  if s.offroadClean then s.offroadClean(kind, N) end -- offroad1: lone rock specks / holes cleaned (no jagged single-vertex texture patches; road/RoadOffroad1)
  -- the zone grid (15.4): 0 on / beside the road, else the cell's majority kind
  local Z, zc = T.ZONE_CELLS, T.CHUNK / T.ZONE_CELLS
  local zone = {}
  local per = (N - 1) / Z
  for j = 0, Z - 1 do
    for i = 0, Z - 1 do
      local zx, zz = x0 + (i + 0.5) * zc, z0 + (j + 0.5) * zc
      local v = 0
      if (s.roadDist and s.roadDist(zx, zz) or abs(zx - s.roadX(zz))) >= T.ZONE_ROAD then
        local cnt = {}
        for jj = j * per, (j + 1) * per do
          for ii = i * per, (i + 1) * per do
            local k = kind[jj * N + ii + 1]
            cnt[k] = (cnt[k] or 0) + 1
          end
        end
        local best, bn = T.KIND.sand, -1
        for k = 1, T.KINDS do if (cnt[k] or 0) > bn then best, bn = k, cnt[k] or 0 end end
        if best == T.KIND.road then best = T.KIND.sand end
        v = best
      end
      zone[j * Z + i + 1] = v
    end
  end
  -- ROAD round 1: what lies UNDER the road cells (drawn with the land's own material; the road itself is the
  -- ribbon, road/RoadRibbon)
  local under = {}
  for j = 0, N - 1 do
    for i = 0, N - 1 do
      local k = j * N + i + 1
      if kind[k] == T.KIND.road then
        local u = s.kindAt(x0 + i * S, z0 + j * S, true)
        if u == T.KIND.road or u == T.KIND.rock then u = T.KIND.sand end
        under[k] = u
      end
    end
  end
  return { cx = cx, cz = cz, x0 = x0, z0 = z0, h = h, kind = kind, zone = zone, seed = s.seed, seg = s, under = under }
end

-- the zone (0 none, else a surface kind) at a world point of a grid
function T.zoneAt(ch, x, z)
  local Z = T.ZONE_CELLS
  local i = floor((x - ch.x0) / (T.CHUNK / Z))
  local j = floor((z - ch.z0) / (T.CHUNK / Z))
  if i < 0 or j < 0 or i >= Z or j >= Z then return 0 end
  return ch.zone[j * Z + i + 1] or 0
end

-- a textured mesh for a grid at a level of detail (step 1 = 64 x 64 cells, 2, 4)
function T.mesh(ch, step)
  step = step or 1
  local TT = require("src.colosseum.plus.road.TerrainTex")
  local N, S = T.N, T.STEP
  local h, kind = ch.h, ch.kind
  local x0, z0 = ch.x0, ch.z0
  local seg = ch.seg
  local function H(i, j)
    if i >= 0 and i < N and j >= 0 and j < N then return h[j * N + i + 1] end
    return seg and seg.height(x0 + i * S, z0 + j * S) or h[math.max(0, math.min(N - 1, j)) * N + math.max(0, math.min(N - 1, i)) + 1]
  end
  -- ROAD round 1: a segment's road cells are drawn with the shoulder's material; the visible road is the
  -- ribbon along the curve (road/RoadRibbon: no more saw-tooth edge of road / sand grid triangles)
  local under = seg and ch.under or nil
  local function K(i, j)
    i = math.max(0, math.min(N - 1, i)); j = math.max(0, math.min(N - 1, j))
    local k = kind[j * N + i + 1]
    if under and k == T.KIND.road then return under[j * N + i + 1] or T.KIND.sand end
    return k
  end
  -- per grid point: the blended palette colour (3 x 3 kinds, the road edge kept crisp)
  local inv = 1 / TT.MEAN
  local F2 = require("src.colosseum.plus.polish.FloorTex2") -- cpfloor2
  local colOf = {}
  local function col(i, j)
    local key = j * N + i + 1
    local c = colOf[key]
    if c then return c end
    local r, g, b, n = 0, 0, 0, 0
    local here = K(i, j)
    for dj = -step, step, step do
      for di = -step, step, step do
        local k = K(i + di, j + dj)
        if (here == T.KIND.road) == (k == T.KIND.road) then
          local p = k == T.KIND.road and (seg and seg.roadColour or T.ROAD_COLOUR) or (seg and seg.tint and seg.tint[k]) or T.COLOURS[k]
          if seg and seg.biomeTint and k ~= T.KIND.road then p = seg.biomeTint(k, x0 + i * S, z0 + j * S, p) end -- road3: biome palettes blended by weight (road/RoadBiome)
          r, g, b, n = r + p[1], g + p[2], b + p[3], n + 1
        end
      end
    end
    local x, z = x0 + i * S, z0 + j * S
    local shade = (0.95 + 0.05 * vnoise(x, z, 40, (ch.seed or 4) + 9)) * inv
    local warm = 0
    if F2.ON and here ~= T.KIND.road then local mk, mw = F2.macro(x, z, (ch.seed or 4) + 9); shade, warm = 0.975 * mk * inv, mw end -- cpfloor2: soft sweeps that never repeat (polish/FloorTex2)
    c = { math.min(255, r / n * shade * (1 + 0.012 * warm)), math.min(255, g / n * shade), math.min(255, b / n * shade * (1 - 0.03 * warm)) }
    if seg and seg.colourVar and here ~= T.KIND.road then c = seg.colourVar(c, x, z, here) end -- offroad3: large colour patches (road/RoadOffroad1.colourInstall)
    if seg and seg.dress1 and here ~= T.KIND.road then c = seg.dress1.col(c, x, z, here) end -- roaddress1
    if here == T.KIND.road and seg and not seg.roadColour then -- centre dashes (road units: round 6 frames); ROAD r1: none on a paved highway
      local d, _, lz = seg.roadDist(x, z)
      if d < 3 and (floor(lz / 60) % 2 == 0) then c = { 255, 250, 228 } end
    end
    colOf[key] = c
    return c
  end
  local parts = {}
  -- road4 (draw calls): kinds that wear the same detail map share ONE part (their palettes are in the vertex colours):
  -- at most 4 draws a chunk instead of up to 11
  local byTex = {}
  local function texOf(k) return (seg and seg.texk and seg.texk[k]) or T.TEXK[k] or k end -- polish5: the segment's own maps first
  for k = 1, T.KINDS do
    local tk = texOf(k) -- polish5 (was T.TEXK[k] or k)
    if not byTex[tk] or T.SPLIT_KINDS then byTex[tk] = { verts = {}, n = 0, k = k } end
    parts[k] = byTex[tk]
  end
  local fr = seg and seg.frame
  local function put(P, i, j, yOff, alpha, side) -- cpfloor2: + side -- offroad2: + alpha (the blend overlay)
    local v, n = P.verts, P.n
    local x, z = x0 + i * S, z0 + j * S
    local U = F2.units(TT, texOf(P.k)) -- cpfloor2 (was UK[..] or TT.UV_UNITS) -- polish5 (was T.TEXK[P.k] or P.k)
    local ux, uz = x, z
    if fr then ux, uz = fr:toLocal(x, z) end -- round 6: UVs in road units
    local y = H(i, j) + (yOff or 0)
    local nx, ny, nz = H(i - step, j) - H(i + step, j), 2 * S * step, H(i, j - step) - H(i, j + step)
    if seg and seg.padSoft then local w = seg.padSoft(ux, uz); if w > 0 then local s2 = step * 3; local mx, my, mz = H(i - s2, j) - H(i + s2, j), 2 * S * s2, H(i, j - s2) - H(i, j + s2); local la, lb = sqrt(nx * nx + ny * ny + nz * nz), sqrt(mx * mx + my * my + mz * mz); nx, ny, nz = nx / la + (mx / lb - nx / la) * w, ny / la + (my / lb - ny / la) * w, nz / la + (mz / lb - nz / la) * w end end -- offroad3: the road's flat pad edge lit softly (its 32 u grid step read as lighter rectangles beside the road)
    local l = sqrt(nx * nx + ny * ny + nz * nz)
    local c = col(i, j)
    v[n + 1], v[n + 2], v[n + 3] = x, y, z
    if side then if side == 1 then ux, uz = uz, H(i, j) else uz = H(i, j) end end -- cpfloor2: a steep rock face wears the picture upright (level strata), not smeared down from above
    v[n + 4], v[n + 5] = ux / U, uz / U
    v[n + 6], v[n + 7], v[n + 8], v[n + 9] = c[1], c[2], c[3], alpha or 255 -- offroad2
    v[n + 10], v[n + 11], v[n + 12] = nx / l, ny / l, nz / l
    P.n = n + 12
  end
  local function triKind(a, b, c)
    if a == b or a == c then return a end
    if b == c then return b end
    -- three different kinds: road wins (keeps the road's edge), else the first
    if a == T.KIND.road or b == T.KIND.road or c == T.KIND.road then return T.KIND.road end
    return a
  end
  local last = N - 1
  -- cpfloor2: a rock triangle steeper than about 45 degrees -> 1 (it climbs across the road) / 2 (along it), else nil
  local cd, sd0 = 1, 0
  if fr then local ax, az = fr:toLocal(0, 0); local bx, bz = fr:toLocal(1, 0); cd, sd0 = bx - ax, bz - az end
  local function steep(P, i, j, ix, jx, iz, jz, sgn)
    if not F2.ON or texOf(P.k) ~= 4 then return nil end
    local h0 = H(i, j)
    local gx, gz = (H(ix, jx) - h0) * sgn / (S * step), (H(iz, jz) - h0) * sgn / (S * step)
    if gx * gx + gz * gz < 0.9 then return nil end
    -- (the slope in road units: a world step (1, 0) is (cd, sd0) there)
    local lx, lz = gx * cd - gz * sd0, gx * sd0 + gz * cd
    return abs(lx) > abs(lz) and 1 or 2
  end
  for j = 0, last - step, step do
    for i = 0, last - step, step do
      local k00, k01, k10, k11 = K(i, j), K(i, j + step), K(i + step, j), K(i + step, j + step)
      local P = parts[triKind(k00, k01, k10)]
      local sd = steep(P, i, j, i + step, j, i, j + step, 1) -- cpfloor2
      put(P, i, j, nil, nil, sd); put(P, i, j + step, nil, nil, sd); put(P, i + step, j, nil, nil, sd)
      P = parts[triKind(k10, k01, k11)]
      sd = steep(P, i + step, j + step, i, j + step, i + step, j, -1) -- cpfloor2
      put(P, i + step, j, nil, nil, sd); put(P, i, j + step, nil, nil, sd); put(P, i + step, j + step, nil, nil, sd)
    end
  end
  -- offroad2 (the sand / hardpan STAIRCASE: every triangle wore one detail map, so a kind border ran in 32 u steps): at full
  -- detail each border triangle is drawn again in the OTHER map's overlay part, its alpha 255 at the vertices of that map and
  -- 0 elsewhere (translucent, depth-tested, no depth write): the two maps fade into each other across the triangle
  local ov, ovList = {}, {}
  if step == 1 and T.BLEND ~= false and not (seg and seg.def and seg.def.offroadBlend == false) then
    local function ovPart(tk, k)
      local o = ov[tk]
      if not o then o = { verts = {}, n = 0, k = k }; ov[tk] = o; ovList[#ovList + 1] = tk end
      return o
    end
    if seg and seg.dress1 then local RK = { k = T.KIND.rock }; seg.dress1.mesh(ch, H, ovPart, function(tk) return F2.units(TT, tk) end, function(...) return steep(RK, ...) end) end -- roaddress1: ways, damp earth, rubble, wall layers
    local function blendTri(P, a, b, c, sq) -- cpfloor2: sq = the triangle's corners as steep() takes them
      local tP = texOf(P.k)
      for q = 1, 3 do
        local vq = (q == 1 and a) or (q == 2 and b) or c
        local tk = texOf(vq[3])
        if tk ~= tP and (F2.ON or (tk ~= 4 and tP ~= 4)) then -- cpfloor2: rock borders too (saw-toothed triangles up every hillside) -- (offroad2 perf: rock borders keep their edge - steep ground, the staircase showed on the flat crust / sand / grass / snow)
          local o = ovPart(tk, vq[3])
          if not o._tri or o._tri ~= a then -- once per triangle and map
            o._tri = a
            local sd = tk == 4 and steep(o, sq[1], sq[2], sq[3], sq[4], sq[5], sq[6], sq[7]) or nil -- cpfloor2
            for _, w in ipairs({ a, b, c }) do put(o, w[1], w[2], nil, texOf(w[3]) == tk and 255 or 0, sd) end
          end
        end
      end
    end
    for j = 0, last - step, step do
      for i = 0, last - step, step do
        local k00, k01, k10, k11 = K(i, j), K(i, j + step), K(i + step, j), K(i + step, j + step)
        if not (k00 == k01 and k00 == k10 and k00 == k11) and not (seg and seg.dress1 and seg.dress1.full and seg.dress1.full[j * N + i]) then -- (roaddress1: not under a painted floor)
          blendTri(parts[triKind(k00, k01, k10)], { i, j, k00 }, { i, j + step, k01 }, { i + step, j, k10 }, { i, j, i + step, j, i, j + step, 1 })
          blendTri(parts[triKind(k10, k01, k11)], { i + step, j, k10 }, { i, j + step, k01 }, { i + step, j + step, k11 }, { i + step, j + step, i, j + step, i + step, j, -1 })
        end
      end
    end
  end
  -- skirts (lower levels of detail): a strip hanging 24 u down along each border
  if step > 1 then
    local drop = -24
    for e = 0, last - step, step do
      for _, side in ipairs({ { e, 0, e + step, 0 }, { e + step, last, e, last }, { 0, e + step, 0, e }, { last, e, last, e + step } }) do
        local ia, ja, ib, jb = side[1], side[2], side[3], side[4]
        local P = parts[K(ia, ja)]
        put(P, ia, ja); put(P, ib, jb); put(P, ia, ja, drop)
        put(P, ib, jb); put(P, ib, jb, drop); put(P, ia, ja, drop)
      end
    end
  end
  local meshes = {}
  local done = {}
  for k = 1, T.KINDS do
    local P = parts[k]
    if P.n > 0 and not done[P] then
      done[P] = true -- road4: a shared part once
      F2.near(P.verts) -- cpfloor2
      meshes[#meshes + 1] = { verts = P.verts, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0,
        texture = { name = TT.NAMES[texOf(k)], wrapS = 1, wrapT = 1 } } -- polish5 (was T.TEXK[k] or k)
    end
  end
  if step == 1 and seg and seg.cover then -- offroad3: the GROUND COVER, one alpha-cut part per full-detail chunk (road/RoadOffroad1.coverInstall)
    local okC, cv = pcall(seg.cover, ch, H)
    if okC and cv and #cv > 0 then meshes[#meshes + 1] = { verts = cv, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0,
      texture = { name = TT.NAMES[7], wrapS = 0, wrapT = 0 } } end
  end
  for _, tk in ipairs(ovList) do -- offroad2: the blend overlays, after every opaque part
    local o = ov[tk]
    if o.n > 0 then F2.near(o.verts); meshes[#meshes + 1] = { verts = o.verts, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, translucent = true,
      texture = { name = TT.NAMES[tk], wrapS = 1, wrapT = 1 } } end
  end
  local bytes, info = Cmdl.build({ meshes = meshes }, function(tex) return tex.name end)
  return bytes, info
end

return T
