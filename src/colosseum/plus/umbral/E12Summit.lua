-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 5: MT. BATTLE's SUMMIT reads as a MOUNTAIN TOP (coordinator's critique of round 4: "the crown
-- is a bare flat stone strip between dark rock walls", "the trail is a pit ... grey void at the room's top edge").
-- A summit room's `backdrop = { kind = "summit", ... }` (plus/prologue/P1Backdrop draws it under the room) is built here
-- instead of P1Backdrop's ring of walls - the summit's own rock is kept LOW (shape.tall) so the camera sees past it:
--   * the FLANK: the mountain falls away on every side of the room's floor box in stepped TERRACES (three tiers per
--     40 u segment, each lower and wider than the one above, jittered), scree on the terrace treads and wind-bent
--     KRUMMHOLZ (crooked trunks, flat canopies swept downwind) here and there - no edge of the room ends in void;
--   * the VALLEY far below (a hazy slab `drop` u under the room) and a RANGE of distant peaks all round (stacked,
--     tapering, the tallest snow-capped) under the room's fog: the open sky view;
--   * the room's own DRESSING in the same mesh (no collision; a room gives its blocks in ground.blocks): `poles` = lines
--     of PRAYER-FLAG-like pennants between two poles (cloth squares in five colours, the line sagging), `cairns` =
--     stacked flat stones, `shrubs` = krummholz on the walk's edge, `shrine` = the SUMMIT SHRINE (a stone plinth, two
--     posts, a heavy lintel roof, a tablet and offerings).
-- The flank's tops follow the room's levels (ground.levels) so a raised tier's edge meets its own terrace. Original
-- geometry (road/RoadGate boxes, vertex colours, CmdlFormat / CmdlMesh like P1Backdrop); nothing from the disc.
-- Installed once at load: P1Backdrop.build answers kind "summit" through M.build (P1Backdrop itself is not edited).

local M = {}
M.stats = { builds = 0, boxes = 0, installed = 0 }
local floor, min, max, sin, cos, sqrt, atan2 = math.floor, math.min, math.max, math.sin, math.cos, math.sqrt, math.atan2 or math.atan

M.KIND = { floor = { 104, 112, 92 }, wall = { 118, 112, 104 }, wall2 = { 96, 92, 86 }, y0 = -240, margin = 0, h = 0 }
local ROCK1, ROCK2, ROCK3 = { 118, 92, 76 }, { 102, 80, 66 }, { 88, 70, 60 }   -- the valley rock's own browns (LavaRock)
local SCREE = { 140, 124, 108 }
local PEAK, PEAK2, SNOW = { 118, 128, 146 }, { 104, 112, 130 }, { 232, 236, 242 }
local CLOTH = { { 196, 52, 44 }, { 226, 190, 60 }, { 60, 150, 76 }, { 52, 96, 186 }, { 236, 234, 226 } }
local WOOD, STONE, STONE2 = { 104, 78, 54 }, { 150, 146, 138 }, { 124, 120, 114 }
local NEEDLE, NEEDLE2 = { 60, 92, 58 }, { 74, 108, 64 }

local function hash(i, j, s) local n = sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453; return n - floor(n) end
M.hash = hash

-- the floor height of the room at (x, z): its highest level rect there (else 0)
function M.levelAt(levels, x, z)
  local y = 0
  for _, l in ipairs(levels or {}) do if x >= l[1] and x <= l[3] and z >= l[2] and z <= l[4] and (l[5] or 0) > y then y = l[5] end end
  return y
end

-- the flank's box list (pure; the tests read it): { cx, cz, y0, y1, hw, hd, col, yaw }
function M.flank(spec)
  local out = {}
  local x0, z0, x1, z1 = spec.x0 or -200, spec.z0 or -200, spec.x1 or 200, spec.z1 or 200
  local drop = spec.drop or M.KIND.y0
  local seg = spec.seg or 40
  local lip = spec.lip or 10                      -- the first tread's top under the floor's edge
  local inset = spec.inset or 30                  -- the top tier reaches under the room's own rock
  local function side(ax, az, bx, bz, ox, oz, south)
    local L = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
    local n = math.max(1, floor(L / seg + 0.5))
    for k = 0, n - 1 do
      local t = (k + 0.5) / n
      local px, pz = ax + (bx - ax) * t, az + (bz - az) * t
      local base = M.levelAt(spec.levels, px - ox * 12, pz - oz * 12)
      local top = base - lip - hash(k, floor(px + pz), 3) * 6
      if south then top = min(top, base - lip - 6) end
      local cum = 0
      for tier = 1, 3 do
        local w = 34 + tier * 26 + hash(k, tier, 5) * 22   -- the tread's depth out from the edge
        local prev = cum
        cum = cum + w
        local half = L / n / 2 + 4 + hash(k, tier, 7) * 6
        -- the box runs from `inset` under the room's own rock out to `cum` past the edge
        local d, halfN = (cum - inset) / 2, (cum + inset) / 2
        local hw = (ox ~= 0) and halfN or half
        local hd = (oz ~= 0) and halfN or half
        local base3 = (tier == 1) and ROCK1 or (tier == 2 and ROCK2 or ROCK3)
        local v = 0.9 + hash(k, tier, 25) * 0.2
        out[#out + 1] = { px + ox * d, pz + oz * d, drop, top, hw, hd, { base3[1] * v, base3[2] * v, base3[3] * v }, 0, tier = tier, k = k }
        -- wind-bent KRUMMHOLZ on some treads (leaning away from the summit, the wind's way)
        if hash(k, tier, 27) < (spec.krumm or 0.3) then
          local ds = prev + w * (0.25 + hash(k, tier, 29) * 0.5)
          local along = (hash(k, tier, 30) - 0.5) * half
          M._shrub(out, { px + ox * ds + (oz ~= 0 and along or 0), pz + oz * ds + (ox ~= 0 and along or 0), top, 1.4 + hash(k, tier, 32) * 0.8,
            wind = atan2(-oz, ox) }, k * 3 + tier)
        end
        -- scree on the tread (a few flat light stones)
        for s = 1, 2 do
          if hash(k, tier * 7 + s, 9) < 0.55 then
            local ds = prev + w * (0.3 + hash(k, s, 11) * 0.6)
            local along = (hash(k, s, 13) - 0.5) * half * 1.6
            local sx = px + ox * ds + (oz ~= 0 and along or 0)
            local sz = pz + oz * ds + (ox ~= 0 and along or 0)
            out[#out + 1] = { sx, sz, top, top + 1.5 + hash(k, s, 15) * 2, 3 + hash(k, s, 17) * 4, 2 + hash(k, s, 19) * 3, SCREE, hash(k, s, 21) * 3, scree = true }
          end
        end
        top = top - (26 + hash(k, tier, 23) * 30)
      end
    end
  end
  side(x0, z0, x1, z0, 0, -1, false)   -- north
  side(x0, z1, x1, z1, 0, 1, true)     -- south (the camera side: lower)
  side(x0, z0, x0, z1, -1, 0, false)   -- west
  side(x1, z0, x1, z1, 1, 0, false)    -- east
  -- the corners: a tall block under each, out to the third tier
  for _, c in ipairs({ { x0, z0, -1, -1 }, { x1, z0, 1, -1 }, { x0, z1, -1, 1 }, { x1, z1, 1, 1 } }) do
    local base = M.levelAt(spec.levels, c[1] - c[3] * 12, c[2] - c[4] * 12)
    out[#out + 1] = { c[1] + c[3] * 50, c[2] + c[4] * 50, drop, base - lip - 20, 80, 80, ROCK2, 0, corner = true }
  end
  return out
end

-- the distant RANGE (pure): peaks as stacks of tapering boxes round the room
function M.range(spec)
  local out = {}
  local cx, cz = ((spec.x0 or -200) + (spec.x1 or 200)) / 2, ((spec.z0 or -200) + (spec.z1 or 200)) / 2
  local drop = spec.drop or M.KIND.y0
  local n = spec.peaks or 16
  for k = 1, n do
    local a = (k - 1) / n * 2 * math.pi + hash(k, 1, 31) * 0.3
    local r = 1100 + hash(k, 2, 33) * 700
    local px, pz = cx + cos(a) * r, cz + sin(a) * r
    local hgt = 140 + hash(k, 3, 35) * 360       -- above the room's floor
    local base = 300 + hash(k, 4, 37) * 220
    -- a jagged CONE (organic ridgelines, not stacked boxes) and a shoulder peak beside it
    out[#out + 1] = { cone = true, x = px, z = pz, y0 = drop, y1 = hgt, r = base, sides = 7, seed = k, col = PEAK, col2 = PEAK2, snow = hgt > 300 and SNOW or nil, peak = k }
    local sa = a + (hash(k, 6, 45) - 0.5) * 0.5
    out[#out + 1] = { cone = true, x = px + cos(sa + 1.4) * base * 0.8, z = pz + sin(sa + 1.4) * base * 0.8, y0 = drop, y1 = drop + (hgt - drop) * (0.55 + hash(k, 7, 47) * 0.25),
      r = base * 0.7, sides = 6, seed = k + 50, col = PEAK2, col2 = PEAK, peak = k }
  end
  return out
end

-- the room's dressing (pure): poles + pennant lines, cairns, krummholz, the shrine
local function line(out, a, b)
  local ax, az, ay, ah = a[1], a[2], a[3] or 0, a[4] or 26
  local bx, bz, by, bh = b[1], b[2], b[3] or ay, b[4] or ah
  out[#out + 1] = { ax, az, ay, ay + ah, 0.9, 0.9, WOOD, 0, pole = true }
  out[#out + 1] = { bx, bz, by, by + bh, 0.9, 0.9, WOOD, 0, pole = true }
  local L = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
  local yaw = atan2(-(bz - az), bx - ax)
  local n = math.max(3, floor(L / 6))
  for k = 1, n - 1 do
    local t = k / n
    local x, z = ax + (bx - ax) * t, az + (bz - az) * t
    local yTop = (ay + ah) + ((by + bh) - (ay + ah)) * t - 6 * sin(math.pi * t)   -- the line sags
    out[#out + 1] = { x, z, yTop - 0.2, yTop, L / n / 2, 0.15, { 70, 60, 50 }, yaw, cord = true }
    out[#out + 1] = { x, z, yTop - 4.2, yTop - 0.3, 1.7, 0.12, CLOTH[(k - 1) % 5 + 1], yaw + (hash(k, 1, 51) - 0.5) * 0.4, cloth = true }
  end
end
local function cairn(out, c, seed)
  local x, z, y, s = c[1], c[2], c[3] or 0, c[4] or 1
  local h = y
  for k = 1, 5 do
    local r = (5.5 - k * 0.8) * s
    local t = (2.2 - k * 0.15) * s
    out[#out + 1] = { x + (hash(seed, k, 61) - 0.5) * 1.2 * s, z + (hash(seed, k, 63) - 0.5) * 1.2 * s, h, h + t, r, r * (0.7 + hash(seed, k, 65) * 0.3), (k % 2 == 0) and STONE or STONE2, hash(seed, k, 67) * 3, cairn = true }
    h = h + t
  end
end
local function shrub(out, s, seed)
  local x, z, y, sc = s[1], s[2], s[3] or 0, s[4] or 1
  local wind = s.wind or 0                          -- the side the wind comes from (radians); the shrub leans away
  local dx, dz = cos(wind), -sin(wind)
  local h = y
  for k = 1, 3 do                                   -- the crooked trunk: three short pieces, each leaning further
    local lean = k * 1.4 * sc
    out[#out + 1] = { x + dx * lean, z + dz * lean, h, h + 2.6 * sc, 0.7 * sc, 0.7 * sc, WOOD, wind, trunk = true }
    h = h + 2.4 * sc
  end
  for k = 1, 3 do                                   -- the canopy: low tufts swept downwind (their tips lean with the wind)
    local d = (1.5 + k * 2.4) * sc
    local r = (5.2 - k * 0.9) * sc
    out[#out + 1] = { cone = true, x = x + dx * d, z = z + dz * d + (hash(seed, k, 71) - 0.5) * 2 * sc, y0 = h - 2.2 * sc + k * 0.6 * sc, y1 = h + (2.6 - k * 0.4) * sc,
      r = r, sides = 6, seed = seed * 7 + k, col = (k % 2 == 0) and NEEDLE or NEEDLE2, col2 = NEEDLE, lean = { dx * r * 0.9, dz * r * 0.9 }, canopy = true }
  end
end
M._shrub = shrub
local function shrine(out, s)
  local x, z, y = s[1], s[2], s[3] or 0
  local yaw = math.rad(s.f or 0)
  local function at(lx, lz) local c, sn = cos(yaw), sin(yaw); return x + lx * c + lz * sn, z - lx * sn + lz * c end
  local function put(lx, lz, y0, y1, hw, hd, col, tag) local px, pz = at(lx, lz); out[#out + 1] = { px, pz, y + y0, y + y1, hw, hd, col, yaw, [tag or "shrine"] = true } end
  put(0, 0, 0, 2.4, 17, 13, STONE2)               -- the plinth (two steps)
  put(0, -2, 2.4, 4.4, 14, 9, STONE)
  put(-10, -4, 4.4, 26, 1.6, 1.6, STONE2)          -- the two posts
  put(10, -4, 4.4, 26, 1.6, 1.6, STONE2)
  put(0, -4, 26, 28.5, 15, 6, { 88, 84, 80 })       -- the lintel roof (heavy, overhanging)
  put(0, -4, 28.5, 30, 11, 4.4, { 74, 70, 66 })
  put(0, -6, 4.4, 16, 5, 1.2, { 168, 162, 150 })    -- the tablet
  put(-5, 2, 4.4, 6.2, 1.4, 1.4, CLOTH[1], "offer") -- offerings: berries, a bowl, a folded cloth
  put(0, 2.5, 4.4, 5.6, 2, 1.6, { 150, 120, 80 }, "offer")
  put(5, 2, 4.4, 5.0, 2.2, 1.6, CLOTH[2], "offer")
end
function M.dressing(spec)
  local out = {}
  for _, p in ipairs(spec.poles or {}) do line(out, p[1], p[2]) end
  for k, c in ipairs(spec.cairns or {}) do cairn(out, c, k) end
  for k, s in ipairs(spec.shrubs or {}) do shrub(out, s, k) end
  if spec.shrine then shrine(out, spec.shrine) end
  return out
end

function M.boxes(spec)
  local all = {}
  -- the valley floor far below (wide: the zoomed-out camera, the fog takes its far edge)
  local cx, cz = ((spec.x0 or -200) + (spec.x1 or 200)) / 2, ((spec.z0 or -200) + (spec.z1 or 200)) / 2
  local drop = spec.drop or M.KIND.y0
  all[#all + 1] = { cx, cz, drop - 4, drop, 2600, 2600, M.KIND.floor, 0, valley = true }
  for _, list in ipairs({ M.flank(spec), M.range(spec), M.dressing(spec) }) do for _, b in ipairs(list) do all[#all + 1] = b end end
  return all
end

-- a jagged cone into the vertex buffer: a base ring, a jittered shoulder ring, the apex (leaning by c.lean); colour
-- c.col at the foot, c.col2 at the shoulder, c.snow over the top part (flat-shaded triangles, the RoadGate vertex layout)
local function tri(B, a, b, c, ca, cb, cc)
  local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local L = sqrt(nx * nx + ny * ny + nz * nz)
  if L < 1e-9 then return end
  nx, ny, nz = nx / L, ny / L, nz / L
  if ny < 0 then nx, ny, nz = -nx, -ny, -nz end
  local shade = 0.72 + 0.28 * max(0, 0.35 * nx + 0.8 * ny + 0.45 * nz)
  local v = B.v
  for i, p in ipairs({ a, b, c }) do
    local col = (i == 1 and ca) or (i == 2 and cb) or cc
    local n = B.n
    v[n + 1], v[n + 2], v[n + 3] = p[1], p[2], p[3]
    v[n + 4], v[n + 5] = 0, 0
    v[n + 6], v[n + 7], v[n + 8], v[n + 9] = min(255, col[1] * shade), min(255, col[2] * shade), min(255, col[3] * shade), 255
    v[n + 10], v[n + 11], v[n + 12] = nx, ny, nz
    B.n = n + 12
  end
end
function M.cone(B, c)
  local N, s = c.sides or 7, c.seed or 1
  local foot, mid = {}, {}
  local hm = c.y0 + (c.y1 - c.y0) * (0.5 + hash(s, 1, 81) * 0.15)
  local lx, lz = (c.lean and c.lean[1] or 0), (c.lean and c.lean[2] or 0)
  for i = 1, N do
    local a = (i - 1) / N * 2 * math.pi + hash(s, i, 83) * 0.5
    local r0 = c.r * (0.8 + hash(s, i, 85) * 0.35)
    local r1 = c.r * (0.32 + hash(s, i, 87) * 0.22)
    foot[i] = { c.x + cos(a) * r0, c.y0, c.z + sin(a) * r0 }
    mid[i] = { c.x + lx * 0.5 + cos(a) * r1, hm + (hash(s, i, 89) - 0.5) * (c.y1 - c.y0) * 0.12, c.z + lz * 0.5 + sin(a) * r1 }
  end
  local top = { c.x + lx + (hash(s, 2, 91) - 0.5) * c.r * 0.15, c.y1, c.z + lz + (hash(s, 3, 93) - 0.5) * c.r * 0.15 }
  local c1, c2, c3 = c.col, c.col2 or c.col, c.snow or c.col2 or c.col
  for i = 1, N do
    local j = i % N + 1
    tri(B, foot[i], foot[j], mid[j], c1, c1, c2); tri(B, foot[i], mid[j], mid[i], c1, c2, c2)
    tri(B, mid[i], mid[j], top, c2, c2, c3)
  end
end

function M.build(spec)
  local RG = require("src.colosseum.plus.road.RoadGate")
  local fr = require("src.colosseum.plus.road.RoadFrame").new(0)
  local B = { v = {}, n = 0 }
  local list = M.boxes(spec)
  for _, b in ipairs(list) do if b.cone then M.cone(B, b) else RG.box(B, fr, b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8] or 0) end end
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = B.v, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0 } } }, function() return nil end)
  local ok, mesh = pcall(require("src.colosseum.render.CmdlMesh").fromBytes, bytes)
  M.stats.builds = M.stats.builds + 1
  M.stats.boxes = #list
  return ok and mesh or nil
end

-- P1Backdrop answers kind "summit" through M.build (once)
function M.install()
  local ok, P = pcall(require, "src.colosseum.plus.prologue.P1Backdrop")
  if not ok or type(P) ~= "table" then return false end
  P.KINDS.summit = P.KINDS.summit or M.KIND
  if rawget(P, "_pg5summit") then return true end
  local orig = P.build
  P.build = function(spec)
    if type(spec) == "table" and spec.kind == "summit" then return M.build(spec) end
    return orig(spec)
  end
  rawset(P, "_pg5summit", true)
  M.stats.installed = M.stats.installed + 1
  return true
end
M.install()

return M
