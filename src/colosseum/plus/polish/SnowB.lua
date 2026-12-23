-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH B round 2 (2026-12-22; coordinator: "gym7's snow drifts read as flat white blobs"): legends/LegendLook's SNOW
-- DRIFTS (look.drifts + the caps) were shaded only by a weak, symmetric slope term (238 x [0.62 .. 1]) - in a lit room
-- every mound came out the same paper white with no form. Same mounds (same footprint, height and ground follow), drawn
-- denser (8 rings x 24 spokes) and shaded as packed snow:
--   * a key light from the room's upper left (LegendLook's KEY) with a low ambient: the lit flank near white, the far
--     flank a cool blue-grey;
--   * snow's blue shadow in the hollows: the lower rings and the foot (contact) darker and bluer, the crest brightest;
--   * wind ridges: a slow ripple across each mound (the drift's own seed) that catches the light in bands;
--   * crust sparkle: a few bright texels (hash) on the lit side, faint grey grit on the shadow side.
-- One anchored line at the end of LegendLook's drift section calls SnowB.wrap(M); LegendLook's own driftVerts is kept as
-- M._driftVertsLL (SnowB.OFF = true draws it again). Pure Lua (no love.*): the tests build the vertices.

local M = {}
M.OFF = false
M.RINGS, M.SPOKES = 8, 24
M.stats = { drifts = 0, verts = 0 }
local sin, cos, floor, min, max, sqrt, pi = math.sin, math.cos, math.floor, math.min, math.max, math.sqrt, math.pi

local function hash(x, y, s)
  local n = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453
  return n - floor(n)
end
M.LIT = { 228, 233, 242 }      -- sunlit packed snow (LegendLook's lit shader multiplies by the room's light, up to 1.2:
                               -- 206 x 1.2 = 247 - the old 238-255 vertex white saturated to a flat paper white)
M.SHADE = { 128, 146, 178 }    -- snow's blue shadow
M.KEY = { -0.45, 0.75, 0.48 }  -- from the upper left, toward the camera

-- the colour of a snow vertex: n = its normal, u = 0 crest .. 1 foot, rip = ridge term, sp = sparkle hash
function M.colour(nx, ny, nz, u, rip, sp)
  local L = sqrt(nx * nx + ny * ny + nz * nz)
  if L == 0 then L = 1 end
  local k = M.KEY
  local kl = sqrt(k[1] * k[1] + k[2] * k[2] + k[3] * k[3])
  local d = max(0, (nx * k[1] + ny * k[2] + nz * k[3]) / (L * kl))
  local light = 0.36 + 0.64 * d                      -- low ambient: form reads
  light = light * (1 - 0.30 * u ^ 2.2)               -- the foot / hollow in shadow
  light = light * (1 + 0.07 * rip)                   -- wind ridges
  light = max(0, min(1, light))
  local c = {}
  for i = 1, 3 do c[i] = M.SHADE[i] + (M.LIT[i] - M.SHADE[i]) * light end
  if sp > 0.965 and d > 0.5 then for i = 1, 3 do c[i] = 255 end end            -- crust glint
  if sp < 0.03 and d < 0.35 then for i = 1, 3 do c[i] = c[i] * 0.86 end end     -- grit in the shade
  return floor(min(255, c[1])), floor(min(255, c[2])), floor(min(255, c[3]))
end

local function tri(v, a, b, c) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c end

-- the drift mesh (LegendLook's vertex layout: { x, y, z, u, v, r, g, b, a } tables, triangles)
function M.driftVerts(LL, look)
  local v = {}
  local list = {}
  for _, dr in ipairs(look.drifts or {}) do list[#list + 1] = dr end
  for _, dr in ipairs(LL.capsOf and LL.capsOf(look) or {}) do list[#list + 1] = dr end
  local R, S = M.RINGS, M.SPOKES
  for di, dr in ipairs(list) do
    local base = dr.y or 0
    local follow = LL.groundH and not dr.y
    local seed = floor(dr[1] * 3 + dr[2] * 7 + di)
    local P = {}
    local H = {}
    -- heights first (the normals come from the neighbours)
    for ri = 0, R do
      H[ri] = {}
      local u = ri / R
      for si = 0, S - 1 do
        local a = si / S * pi * 2
        local wob = 1 + (hash(si, seed, 5) - 0.5) * 0.24
        local x, z = dr[1] + cos(a) * dr[3] * u * wob, dr[2] + sin(a) * dr[4] * u * wob
        local h = dr[5] * max(0, 1 - u * u) ^ 0.75
        h = h * (1 + 0.05 * sin(a * 3 + seed))                         -- a lopsided mound, not a dome
        local y = (follow and LL.gy(x, z) or base) + h - (ri == R and 0.4 or 0)
        H[ri][si] = { x, y, z, u }
      end
    end
    for ri = 0, R do
      P[ri] = {}
      for si = 0, S - 1 do
        local p = H[ri][si]
        local q1 = H[min(R, ri + 1)][si]
        local q0 = H[max(0, ri - 1)][si]
        local s1, s0 = H[ri][(si + 1) % S], H[ri][(si - 1) % S]
        -- normal = (along the spoke) x (around the ring)
        local ax, ay, az = q1[1] - q0[1], q1[2] - q0[2], q1[3] - q0[3]
        local bx, by, bz = s1[1] - s0[1], s1[2] - s0[2], s1[3] - s0[3]
        local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
        if ny < 0 then nx, ny, nz = -nx, -ny, -nz end
        if ri == 0 then nx, ny, nz = 0, 1, 0 end
        local rip = sin((p[1] * 0.42 + p[3] * 0.18) + seed)
        local sp = hash(floor(p[1] * 2), floor(p[3] * 2), 9)
        local r, g, b = M.colour(nx, ny, nz, p[4], rip, sp)
        -- (LegendLook's mesh is love.graphics.newMesh from tables: colour components are 0..1 there - its own 238..255
        -- values clamped to 1, which is why every drift came out flat white)
        P[ri][si] = { p[1], p[2], p[3], 0, 0, r / 255, g / 255, b / 255, 1 }
      end
    end
    for ri = 0, R - 1 do
      for si = 0, S - 1 do
        local sj = (si + 1) % S
        local a, b, c, d = P[ri][si], P[ri][sj], P[ri + 1][sj], P[ri + 1][si]
        tri(v, a, b, c); tri(v, a, c, d)
      end
    end
    M.stats.drifts = M.stats.drifts + 1
  end
  M.stats.verts = #v
  return v
end

function M.wrap(LL)
  if type(LL) ~= "table" or LL._snowB or type(LL.driftVerts) ~= "function" then return false end
  LL._snowB = true
  LL._driftVertsLL = LL.driftVerts
  LL.driftVerts = function(look)
    if M.OFF then return LL._driftVertsLL(look) end
    local ok, v = pcall(M.driftVerts, LL, look)
    if ok and v then return v end
    M.lastError = tostring(v)
    return LL._driftVertsLL(look)
  end
  return true
end

return M
