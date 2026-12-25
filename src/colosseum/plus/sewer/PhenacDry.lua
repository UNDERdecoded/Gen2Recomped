-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SEWER round 1 (user 2026-12-22: "in the sewer quest phenac still has water when you're working on
-- restoring it ... remove the water until the quest is done"): PHENAC RUNS DRY while chapter I2's Waterworks are broken.
--
-- From I2's start (ILKA asks: `i2.asked`) until its end (`i2.done`) the disc room M1_out (Phenac City, by reference) is
-- drawn WITHOUT its water: every material of the room that wears the pools' ripple texture (the canals, the plaza pools,
-- the fountain bowls, the terrace falls) and the room's untextured additive foam / spout sheens are taken out of the
-- room mesh's draw list (CmdlMesh parts - the mesh is this room load's own, nothing shared). In their place, built here
-- from the room's own triangles at load (nothing stored):
--   * DAMP BEDS: a dark, mottled film laid on the pool floors under every water surface (the bed height found from the
--     room's opaque floor triangles under each corner), darker towards the old waterline;
--   * WET WALLS / RING MARKS: a dark band on the basin sides from the bed up to the old waterline, a darker ring at the
--     top (where the water stood for a century);
--   * PUDDLES: the deepest corners of the larger basins keep a little standing water (the disc's own water material,
--     animated, plus/water/DiscWater), a few u across;
--   * the room's ambient water loop (the fountains' sound, the script's native 105) is stopped while dry.
-- THE CHANGE (draining at the ask, refilling at the end) is animated: a sheet of the disc's water over the same
-- footprint sinks from the waterline into the beds (or rises back up), the room's own water (with its falls) fading
-- out first / in last; the quest's scenes (quests/i2.lua) frame it with the scene camera.
-- Vanilla Phenac outside COLOSSEUM+ is never touched (this runs from PlusField's update only). Ticked from
-- PlusField.update (one "-- sewer1" line). Pure helpers (`wantDry`, `levelStep`, `discAlpha`, `sheetAlpha`) are exported
-- for the tests.

local M = {}
M.ROOM = "M1_out"
M.WATER_MAT = 3       -- (1-based) Phenac's pool / canal water material; every material sharing its texture is water
M.SECS = 4.2          -- the level's change (drain / refill), seconds
M.DISC_FROM = 0.62    -- the room's own water shows above this share of the level (fades in over the rest)
M.DELAY = 0.5         -- a change starts this long after its flag (the scene's first shot in place)
M.FLAT = 0.85         -- a water triangle whose normal's y is above this is a SURFACE (the rest: falls)
M.OFF = false
M.stats = { builds = 0, hidden = 0, surf = 0, falls = 0, puddles = 0, ring = 0, ambientStopped = 0, changes = 0, errors = 0 }
M.state = nil
M.force = nil         -- (tests / the harness) true = dry, false = wet, nil = the flags

local sqrt, max, min, abs, floor, sin = math.sqrt, math.max, math.min, math.abs, math.floor, math.sin

-- ---- pure ---------------------------------------------------------------------------------------------------------
-- dry while I2's Waterworks are broken: from ILKA's ask until the water is back (ILKA's refill scene sets `i2.restored`
-- just before the chapter's `i2.done`; either one ends the dry spell)
function M.wantDry(flag)
  if M.force ~= nil then return M.force end
  return (flag("i2.asked") and not (flag("i2.restored") or flag("i2.done"))) and true or false
end
-- the level (1 = full, 0 = dry) moved toward the target over M.SECS
function M.levelStep(level, target, dt, secs)
  local s = dt / (secs or M.SECS)
  if level < target then return min(target, level + s) end
  if level > target then return max(target, level - s) end
  return level
end
-- the room's own water (falls included): hidden below DISC_FROM, fading in above it
function M.discAlpha(level)
  if level >= 1 then return 1 end
  if level <= M.DISC_FROM then return 0 end
  return (level - M.DISC_FROM) / (1 - M.DISC_FROM)
end
-- the moving sheet: only while the level changes, fading where the room's water takes over
function M.sheetAlpha(level, moving)
  if not moving then return 0 end
  return 1 - M.discAlpha(level)
end
local function hash(a, b, c)
  local n = sin(a * 12.9898 + b * 78.233 + (c or 0) * 37.719) * 43758.5453
  return n - floor(n)
end
M.hash = hash

-- ---- the room's triangles -----------------------------------------------------------------------------------------
-- { water = { tris }, floorGrid } from the room's cmdl (bytes); a tri = { {x,y,z} x3, ny }
local CELL = 16
local function readRoom(bytes)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local m = Cmdl.parse(bytes)
  if not m then return nil, "no model" end
  local ffi = require("ffi")
  local base = ffi.cast("const uint8_t*", bytes)
  local vf = ffi.cast("const float*", base + m.vertexOffset)
  local i16 = ffi.cast("const uint16_t*", base + m.indexOffset)
  local i32 = ffi.cast("const uint32_t*", base + m.indexOffset)
  local function V(k)
    local v = m.indexSize == 2 and i16[k] or i32[k]
    return { vf[v * 7], vf[v * 7 + 1], vf[v * 7 + 2] }
  end
  local wm = m.materials[M.WATER_MAT]
  local wtex = wm and wm.texture
  if wtex == nil then return nil, "no water material" end
  local isWater, extra = {}, {}
  for i, mat in ipairs(m.materials) do
    if mat.texture == wtex then isWater[i] = true end
    if M.EXTRA_MATS[i] then extra[i] = true end -- sewer2b: hidden only (the building's own pipe holes show behind it)
    -- the untextured additive sheens next to the water (the spout's white, the falls' foam): pe ONE + ONE, no texture
    if mat.texture == nil and mat.pe and mat.pe.type == 1 and mat.pe.src == 1 and mat.pe.dst == 1 then extra[i] = true end
  end
  local water, grid, firsts, vgrid = {}, {}, {}, {}
  for i, mat in ipairs(m.materials) do
    if isWater[i] or extra[i] then firsts[mat.first + 1] = i end
    local opaque = not mat.translucent and not isWater[i]
    for k = mat.first, mat.first + mat.count - 3, 3 do
      if isWater[i] or opaque then
        local a, b, c = V(k), V(k + 1), V(k + 2)
        local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
        local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
        local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        local l = sqrt(nx * nx + ny * ny + nz * nz)
        if l > 1e-6 then
          nx, ny, nz = nx / l, ny / l, nz / l
          if isWater[i] then
            water[#water + 1] = { a, b, c, ny = ny, nx = nx, nz = nz, mat = i }
          elseif abs(ny) <= 0.6 then
            -- sewer2: the walls / risers (the dry falls' stains are laid on them)
            local t = { a, b, c, n = { nx, ny, nz } }
            for gx = floor(min(a[1], b[1], c[1]) / CELL), floor(max(a[1], b[1], c[1]) / CELL) do
              for gz = floor(min(a[3], b[3], c[3]) / CELL), floor(max(a[3], b[3], c[3]) / CELL) do
                local key = gx * 4096 + gz
                local cl = vgrid[key]
                if not cl then cl = {}; vgrid[key] = cl end
                cl[#cl + 1] = t
              end
            end
          elseif abs(ny) > 0.6 then
            local t = { a, b, c }
            local x0, x1 = min(a[1], b[1], c[1]), max(a[1], b[1], c[1])
            local z0, z1 = min(a[3], b[3], c[3]), max(a[3], b[3], c[3])
            for gx = floor(x0 / CELL), floor(x1 / CELL) do
              for gz = floor(z0 / CELL), floor(z1 / CELL) do
                local key = gx * 4096 + gz
                local cl = grid[key]
                if not cl then cl = {}; grid[key] = cl end
                cl[#cl + 1] = t
              end
            end
          end
        end
      end
    end
  end
  return { water = water, grid = grid, firsts = firsts, vgrid = vgrid }
end
M.readRoom = readRoom

-- the highest opaque floor under (x, z) strictly below y (nil = none)
local function bedAt(grid, x, z, y)
  local cl = grid[floor(x / CELL) * 4096 + floor(z / CELL)]
  if not cl then return nil end
  local best
  for _, t in ipairs(cl) do
    local a, b, c = t[1], t[2], t[3]
    local d = (b[3] - c[3]) * (a[1] - c[1]) + (c[1] - b[1]) * (a[3] - c[3])
    if abs(d) > 1e-6 then
      local l1 = ((b[3] - c[3]) * (x - c[1]) + (c[1] - b[1]) * (z - c[3])) / d
      local l2 = ((c[3] - a[3]) * (x - c[1]) + (a[1] - c[1]) * (z - c[3])) / d
      local l3 = 1 - l1 - l2
      if l1 >= -1e-3 and l2 >= -1e-3 and l3 >= -1e-3 then
        local h = l1 * a[2] + l2 * b[2] + l3 * c[2]
        if h < y - 0.15 and (not best or h > best) then best = h end
      end
    end
  end
  return best
end
M.bedAt = bedAt

-- smooth value noise 0..1 (lattice `cell` u)
function M.noise(x, z, cell, seed)
  local gx, gz = x / cell, z / cell
  local ix, iz = floor(gx), floor(gz)
  local fx, fz = gx - ix, gz - iz
  fx, fz = fx * fx * (3 - 2 * fx), fz * fz * (3 - 2 * fz)
  local a, b = hash(ix, iz, seed), hash(ix + 1, iz, seed)
  local c, d = hash(ix, iz + 1, seed), hash(ix + 1, iz + 1, seed)
  return (a + (b - a) * fx) + ((c + (d - c) * fx) - (a + (b - a) * fx)) * fz
end
M.FILM_EDGE = 7
-- the bed's colour at (x, z): { r, g, b, a } - pale dried silt in patches, damp dark stone elsewhere, fine grain over it
function M.filmColour(x, z)
  local n = M.noise(x, z, 22, 5) * 0.7 + M.noise(x, z, 7, 6) * 0.3
  local g = 0.85 + 0.3 * hash(floor(x / 3), floor(z / 3), 7)
  if n > 0.58 then
    local k = min(1, (n - 0.58) / 0.25)
    return { 190 * g, 174 * g, 138 * g, 60 + 100 * k }
  end
  local k = min(1, (0.58 - n) / 0.4)
  return { 52 * g, 60 * g, 60 * g, 40 + 95 * k }
end
-- a triangle cut in four until its longest edge is under `edge` (fn(a, b, c) per piece)
function M.subdivide(a, b, c, edge, fn, depth)
  depth = depth or 0
  local function d2(p, q) return (p[1] - q[1]) ^ 2 + (p[3] - q[3]) ^ 2 end
  if depth >= 6 or max(d2(a, b), d2(b, c), d2(c, a)) <= edge * edge then fn(a, b, c); return end
  local function mid(p, q) return { (p[1] + q[1]) / 2, (p[2] + q[2]) / 2, (p[3] + q[3]) / 2 } end
  local ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
  M.subdivide(a, ab, ca, edge, fn, depth + 1); M.subdivide(ab, b, bc, edge, fn, depth + 1)
  M.subdivide(ca, bc, c, edge, fn, depth + 1); M.subdivide(ab, bc, ca, edge, fn, depth + 1)
end

-- ---- building -----------------------------------------------------------------------------------------------------
local function put(v, x, y, z, u, w, c, nx, ny, nz)
  local i = #v
  v[i + 1], v[i + 2], v[i + 3] = x, y, z
  v[i + 4], v[i + 5] = u, w
  v[i + 6], v[i + 7], v[i + 8], v[i + 9] = c[1], c[2], c[3], c[4]
  v[i + 10], v[i + 11], v[i + 12] = nx or 0, ny or 1, nz or 0
end

-- sewer2 (coordinator: "the DRY Phenac still reads nearly like water"): the beds read DRY - sandy, dusty silt with
-- cracked-mud plates (a generated texture, M.texture), damp darker only round the drains (the puddles), a rim shadow along
-- every old waterline (the drop shows), the basin sides revealed (pale dried-algae stains, a dark tide line, sun-bleached
-- stone just above it), litter (leaves, paper, pebbles), coins stuck in the fountain bowl, a dropped bucket, the jets'
-- nozzles dry and bare, and the falls' steps stained where the water ran.
M.EXTRA_MATS = { [27] = true, [28] = true, [29] = true, [30] = true } -- sewer2b: the west outflow's water (the atlas texture, additive): it fed the canal and stayed blue when dry
M.BOWL_MAT = 10       -- (1-based) the south fountain's bowl water (the coins lie there)
M.LITTER_AREA = 140   -- one leaf / scrap / pebble per this many square units of bed
M.LITTER_MAX = 700
M.COINS = 46
M.RIM_W = 5           -- the rim shadow's width on the bed
M.DAMP_R = 16         -- damp round a drain (a puddle)

-- the bed's tint at a point: d = distance to the old waterline, damp = 0..1 near a drain, bowl = in the fountain bowl
function M.bedColour(x, z, d, damp, bowl)
  local n = M.noise(x, z, 18, 5) * 0.6 + M.noise(x, z, 5, 6) * 0.4
  local g = 0.9 + 0.2 * hash(floor(x / 2), floor(z / 2), 7)
  -- dry silt: pale sand-brown (bowl: a thinner grey dust film, the tiles still faintly under it)
  local r, gg, b, a = 250 * g, 212 * g, 150 * g, bowl and 190 or 242 -- (warm: the room's light greys a paler sand)
  if n < 0.42 then local k = (0.42 - n) / 0.42; r, gg, b = r * (1 - 0.18 * k), gg * (1 - 0.2 * k), b * (1 - 0.22 * k) end -- dirtier patches
  if damp > 0 then r, gg, b = r * (1 - 0.55 * damp), gg * (1 - 0.5 * damp), b * (1 - 0.45 * damp); a = math.min(255, a + 20 * damp) end
  if d < M.RIM_W then local k = 1 - d / M.RIM_W; r, gg, b = r * (1 - 0.5 * k), gg * (1 - 0.5 * k), b * (1 - 0.48 * k) end
  return { r, gg, b, a }
end

-- the generated bed texture (128 x 128, tiles): silt grain + cracked-mud plates (Voronoi edges); nil without love.image
function M.texture()
  if M._tex ~= nil then return M._tex or nil end
  M._tex = false
  if not (love and love.image and love.graphics and love.graphics.newImage) then return nil end
  local N = 128
  local id = love.image.newImageData(N, N)
  local pts = {}
  for i = 1, 22 do pts[i] = { hash(i, 1, 31) * N, hash(i, 2, 31) * N } end
  for y = 0, N - 1 do
    for x = 0, N - 1 do
      local d1, d2 = 1e9, 1e9
      for _, p in ipairs(pts) do
        for oy = -1, 1 do for ox = -1, 1 do
          local dx, dy = x - (p[1] + ox * N), y - (p[2] + oy * N)
          local d = dx * dx + dy * dy
          if d < d1 then d2 = d1; d1 = d elseif d < d2 then d2 = d end
        end end
      end
      local edge = math.sqrt(d2) - math.sqrt(d1)          -- 0 on a crack
      local grain = 0.86 + 0.14 * hash(x, y, 11)
      local v = grain
      if edge < 1.3 then v = v * 0.42 elseif edge < 2.6 then v = v * 0.78 end -- the crack and its shaded lip
      local curl = math.min(1, math.sqrt(d1) / 18)            -- plates lighter in the middle, curled darker at the rims
      v = v * (0.9 + 0.1 * (1 - curl))
      id:setPixel(x, y, v, v, v, 1)
    end
  end
  local ok, img = pcall(love.graphics.newImage, id)
  if ok and img then pcall(img.setWrap, img, "repeat", "repeat"); pcall(img.setFilter, img, "linear", "linear"); M._tex = img end
  return M._tex or nil
end

local function tri3(v, a, b, c, col, nx, ny, nz, uv)
  for _, p in ipairs({ a, b, c }) do
    put(v, p[1], p[2], p[3], uv and p[1] / 24 or 0, uv and p[3] / 24 or 0, col, nx or 0, ny or 1, nz or 0)
  end
end
-- a small flat quad lying on the bed (leaf / scrap): centre, half size, turn
local function flake(v, x, y, z, hw, hd, ang, col)
  local c, s = math.cos(ang), math.sin(ang)
  local function P(u, w) return { x + c * u - s * w, y, z + s * u + c * w } end
  local a, b, cc, d = P(-hw, -hd), P(hw, -hd), P(hw, hd), P(-hw, hd)
  tri3(v, a, b, cc, col); tri3(v, a, cc, d, col)
end
-- a coin: a small gold octagon with a darker rim
local function coin(v, x, y, z, r, seed)
  local n = 8
  local tint = 0.85 + 0.3 * hash(x, z, seed)
  for k = 0, n - 1 do
    local a0, a1 = k / n * 2 * math.pi, (k + 1) / n * 2 * math.pi
    tri3(v, { x, y + 0.05, z }, { x + math.cos(a0) * r, y, z + math.sin(a0) * r }, { x + math.cos(a1) * r, y, z + math.sin(a1) * r },
      { 236 * tint, 196 * tint, 92 * tint, 255 })
  end
end
-- a tin bucket lying on its side (axis along `ang`), with its rim and wire handle
local function bucket(v, x, y, z, ang)
  local ax, az = math.cos(ang), math.sin(ang)    -- the bucket's axis (bottom -> mouth)
  local px, pz = -az, ax
  local n, L = 10, 3.2
  local function ring(t, r) -- the circle at axial t (radius r), lying: centre at height r
    local out = {}
    for k = 0, n do
      local a = k / n * 2 * math.pi
      local cy, cs = math.cos(a), math.sin(a)
      out[k] = { x + ax * t + px * cs * r, y + r + cy * r, z + az * t + pz * cs * r, cs, cy }
    end
    return out
  end
  local b0, b1 = ring(-L / 2, 1.45), ring(L / 2, 1.85)
  for k = 0, n - 1 do
    local sh = 0.7 + 0.3 * math.max(0, b0[k][5])
    local col = { 150 * sh, 160 * sh, 166 * sh, 255 }
    tri3(v, b0[k], b1[k], b1[k + 1], col, px * b0[k][4], b0[k][5], pz * b0[k][4]); tri3(v, b0[k], b1[k + 1], b0[k + 1], col, px * b0[k][4], b0[k][5], pz * b0[k][4])
    local cb = { 120, 128, 132, 255 }
    tri3(v, { x - ax * L / 2, y + 1.45, z - az * L / 2 }, b0[k + 1], b0[k], cb, -ax, 0, -az) -- the bottom
    -- the rim: a thin rolled band at the mouth
    local r2 = ring(L / 2 + 0.25, 1.95)
    local cr = { 186, 192, 196, 255 }
    tri3(v, b1[k], r2[k], r2[k + 1], cr); tri3(v, b1[k], r2[k + 1], b1[k + 1], cr)
  end
  -- the handle: a wire arc over the mouth, lying on the ground beside it
  local hc = { 90, 90, 92, 255 }
  for k = 0, 7 do
    local a0, a1 = k / 8 * math.pi, (k + 1) / 8 * math.pi
    local function H(a) return { x + ax * (L / 2 - 0.2) + px * math.cos(a) * 2.1 + ax * math.sin(a) * 1.6, y + 0.12, z + az * (L / 2 - 0.2) + pz * math.cos(a) * 2.1 + az * math.sin(a) * 1.6 } end
    local p0, p1 = H(a0), H(a1)
    flake(v, (p0[1] + p1[1]) / 2, y + 0.12, (p0[3] + p1[3]) / 2, 0.55, 0.12, math.atan2(p1[3] - p0[3], p1[1] - p0[1]), hc)
  end
end
-- a fountain nozzle: a brass stem with a flared, dark-mouthed head
local function nozzle(v, x, y, z)
  local n = 10
  local function circ(h, r) local o = {}; for k = 0, n do local a = k / n * 2 * math.pi; o[k] = { x + math.cos(a) * r, y + h, z + math.sin(a) * r, math.cos(a), math.sin(a) } end; return o end
  local rings = { circ(0, 1.1), circ(2.2, 0.75), circ(3.0, 1.25), circ(3.3, 1.25) }
  local cols = { { 150, 118, 64, 255 }, { 196, 160, 88, 255 }, { 210, 176, 100, 255 } }
  for j = 1, 3 do
    local A, B = rings[j], rings[j + 1]
    for k = 0, n - 1 do tri3(v, A[k], B[k], B[k + 1], cols[j], A[k][4], 0.2, A[k][5]); tri3(v, A[k], B[k + 1], A[k + 1], cols[j], A[k][4], 0.2, A[k][5]) end
  end
  local top = rings[4]
  for k = 0, n - 1 do tri3(v, { x, y + 3.1, z }, top[k + 1], top[k], { 34, 30, 26, 255 }) end -- the dry mouth
end

-- sewer2b: a dry pipe mouth at a canal head: a short iron pipe out of the wall along (nx, nz), its bore dark
local function pipeMouth(v, x, y, z, nx, nz)
  local l = sqrt(nx * nx + nz * nz); if l < 1e-4 then return end
  nx, nz = nx / l, nz / l
  local px, pz = -nz, nx
  local n, r, L = 10, 1.8, 2.6
  local function C(t, rr) local o = {}; for k = 0, n do local a = k / n * 2 * math.pi; o[k] = { x + nx * t + px * math.cos(a) * rr, y + math.sin(a) * rr, z + nz * t + pz * math.cos(a) * rr, math.cos(a), math.sin(a) } end; return o end
  local A, B, R2 = C(-0.5, r), C(L, r), C(L, r * 0.72)
  for k = 0, n - 1 do
    local sh = 0.65 + 0.35 * math.max(0, B[k][5])
    local col = { 110 * sh, 96 * sh, 82 * sh, 255 }
    tri3(v, A[k], B[k], B[k + 1], col, px * A[k][4], A[k][5], pz * A[k][4]); tri3(v, A[k], B[k + 1], A[k + 1], col, px * A[k][4], A[k][5], pz * A[k][4])
    local lip = { 140, 124, 104, 255 }
    tri3(v, B[k], R2[k], R2[k + 1], lip, nx, 0, nz); tri3(v, B[k], R2[k + 1], B[k + 1], lip, nx, 0, nz)
    tri3(v, { x + nx * (L - 0.4), y, z + nz * (L - 0.4) }, R2[k + 1], R2[k], { 22, 20, 18, 255 }, nx, 0, nz) -- the dry bore
    local st = { 70, 66, 52, 200 } -- a rust streak under the mouth
  end
end

-- a ray from p along d: the nearest wall triangle (vgrid) within maxT -> t or nil
local function wallHit(R, p, d, maxT)
  local best
  local cl = R.vgrid and R.vgrid[floor(p[1] / CELL) * 4096 + floor(p[3] / CELL)]
  for _, t in ipairs(cl or {}) do
    local a, b, c = t[1], t[2], t[3]
    local e1 = { b[1] - a[1], b[2] - a[2], b[3] - a[3] }
    local e2 = { c[1] - a[1], c[2] - a[2], c[3] - a[3] }
    local q = { d[2] * e2[3] - d[3] * e2[2], d[3] * e2[1] - d[1] * e2[3], d[1] * e2[2] - d[2] * e2[1] }
    local det = e1[1] * q[1] + e1[2] * q[2] + e1[3] * q[3]
    if abs(det) > 1e-8 then
      local inv = 1 / det
      local s = { p[1] - a[1], p[2] - a[2], p[3] - a[3] }
      local u = (s[1] * q[1] + s[2] * q[2] + s[3] * q[3]) * inv
      if u >= -0.02 and u <= 1.02 then
        local r = { s[2] * e1[3] - s[3] * e1[2], s[3] * e1[1] - s[1] * e1[3], s[1] * e1[2] - s[2] * e1[1] }
        local w = (d[1] * r[1] + d[2] * r[2] + d[3] * r[3]) * inv
        if w >= -0.02 and u + w <= 1.04 then
          local tt = (e2[1] * r[1] + e2[2] * r[2] + e2[3] * r[3]) * inv
          if tt > 0.02 and tt < maxT and (not best or tt < best) then best = tt end
        end
      end
    end
  end
  return best
end
M.wallHit = wallHit

-- everything drawn in place of the water, from the room's triangles
function M.geometry(R)
  local film, ring, sheet, litter, stains = {}, {}, {}, {}, {}
  local edges = {}
  local depthSum, depthN = 0, 0
  local bedOf = {}
  local function bed(p)
    local key = ("%.1f,%.1f,%.1f"):format(p[1], p[2], p[3])
    local b = bedOf[key]
    if b == nil then
      b = bedAt(R.grid, p[1], p[3], p[2]) or (p[2] - 3)
      if p[2] - b > 14 then b = p[2] - 3 end -- (no floor near: a shallow bed)
      bedOf[key] = b
    end
    return b
  end
  local surf, falls = 0, 0
  local spots, surfs, fallTris = {}, {}, {}
  for _, t in ipairs(R.water) do
    if t.ny > M.FLAT or t.ny < -M.FLAT then
      surf = surf + 1
      surfs[#surfs + 1] = t
      local da = 0
      for k = 1, 3 do
        local p = t[k]
        local d = p[2] - bed(p)
        depthSum, depthN = depthSum + d, depthN + 1
        da = da + d
        put(sheet, p[1], p[2], p[3], p[1] / 24, p[3] / 24, { 255, 255, 255, 255 }, 0, 1, 0)
      end
      for k = 1, 3 do
        local a, b = t[k], t[k % 3 + 1]
        local ka = ("%.1f,%.1f"):format(a[1], a[3])
        local kb = ("%.1f,%.1f"):format(b[1], b[3])
        local key = ka < kb and (ka .. "|" .. kb) or (kb .. "|" .. ka)
        local e = edges[key]
        if e then e.n = e.n + 1 else edges[key] = { n = 1, a = a, b = b, t = t } end
      end
      local cx, cz = (t[1][1] + t[2][1] + t[3][1]) / 3, (t[1][3] + t[2][3] + t[3][3]) / 3
      spots[#spots + 1] = { cx, cz, da / 3, t }
    else
      falls = falls + 1
      fallTris[#fallTris + 1] = t
    end
  end
  -- the old waterline: the outer edges, in a grid for the distance queries
  local outer, egrid = {}, {}
  for _, e in pairs(edges) do
    if e.n == 1 then
      outer[#outer + 1] = e
      local x0, x1 = min(e.a[1], e.b[1]) - M.RIM_W, max(e.a[1], e.b[1]) + M.RIM_W
      local z0, z1 = min(e.a[3], e.b[3]) - M.RIM_W, max(e.a[3], e.b[3]) + M.RIM_W
      for gx = floor(x0 / CELL), floor(x1 / CELL) do for gz = floor(z0 / CELL), floor(z1 / CELL) do
        local k = gx * 4096 + gz; egrid[k] = egrid[k] or {}; table.insert(egrid[k], e)
      end end
    end
  end
  local function edgeDist(x, z)
    local best = 1e9
    for _, e in ipairs(egrid[floor(x / CELL) * 4096 + floor(z / CELL)] or {}) do
      local ax, az, bx, bz = e.a[1], e.a[3], e.b[1], e.b[3]
      local dx, dz = bx - ax, bz - az
      local l2 = dx * dx + dz * dz
      local t = l2 > 1e-9 and math.max(0, math.min(1, ((x - ax) * dx + (z - az) * dz) / l2)) or 0
      local qx, qz = ax + dx * t - x, az + dz * t - z
      local d = sqrt(qx * qx + qz * qz)
      if d < best then best = d end
    end
    return best
  end
  -- the drains: the deepest spots, spaced apart (a puddle stays in each; damp round them)
  table.sort(spots, function(p, q) return p[3] > q[3] end)
  local chosen = {}
  for _, s in ipairs(spots) do
    if #chosen >= (M.PUDDLES or 7) then break end
    local ok = s[3] > 1.2
    for _, c in ipairs(chosen) do if (c[1] - s[1]) ^ 2 + (c[2] - s[2]) ^ 2 < 60 * 60 then ok = false end end
    if ok then chosen[#chosen + 1] = s end
  end
  local function damp(x, z)
    local best = 0
    for _, c in ipairs(chosen) do
      local d = sqrt((c[1] - x) ^ 2 + (c[2] - z) ^ 2)
      if d < M.DAMP_R then best = math.max(best, 1 - d / M.DAMP_R) end
    end
    return best
  end
  -- the bed film (textured: silt + cracked mud), 0.3 u over the bed
  local area = 0
  for _, t in ipairs(surfs) do
    local bowl = t.mat == M.BOWL_MAT
    M.subdivide(t[1], t[2], t[3], M.FILM_EDGE, function(a, b, c)
      for _, p in ipairs({ a, b, c }) do
        local by = bedAt(R.grid, p[1], p[3], p[2]) or bed(p)
        if p[2] - by > 14 then by = p[2] - 3 end
        put(film, p[1], by + 0.3, p[3], p[1] / 22, p[3] / 22, M.bedColour(p[1], p[3], edgeDist(p[1], p[3]), damp(p[1], p[3]), bowl), 0, 1, 0)
      end
    end)
    local ux, uz, vx, vz = t[2][1] - t[1][1], t[2][3] - t[1][3], t[3][1] - t[1][1], t[3][3] - t[1][3]
    t.area = abs(ux * vz - uz * vx) / 2
    area = area + t.area
  end
  -- the basin sides revealed: from the bed up to the old line (pale dried algae stains, streaky), the dark tide line,
  -- a sun-bleached band just above it; nudged 0.25 into the basin
  local nring = 0
  for _, e in ipairs(outer) do
    local a, b, t = e.a, e.b, e.t
    local cx, cz = (t[1][1] + t[2][1] + t[3][1]) / 3, (t[1][3] + t[2][3] + t[3][3]) / 3
    local mx, mz = (a[1] + b[1]) / 2, (a[3] + b[3]) / 2
    local dx, dz = cx - mx, cz - mz
    local l = sqrt(dx * dx + dz * dz)
    if l > 1e-4 then
      dx, dz = dx / l * 0.25, dz / l * 0.25
      local ba, bb = bed(a), bed(b)
      local top_a, top_b = a[2] - 0.05, b[2] - 0.05
      if top_a - ba > 0.4 or top_b - bb > 0.4 then
        local ax, az, bx, bz = a[1] + dx, a[3] + dz, b[1] + dx, b[3] + dz
        local nx, nz = dx * 4, dz * 4
        local s1 = hash(floor(a[1]), floor(a[3]), 3)
        local cw = { 150 + 30 * s1, 150 + 20 * s1, 112, 150 }      -- dried algae / silt stain on the side
        local cw2 = { 112, 118, 88, 120 }                           -- greener low down
        local cr = { 58, 52, 40, 220 }                              -- the tide line
        local cb = { 250, 244, 226, 90 }                            -- sun-bleached just above
        local function band(y0a, y0b, y1a, y1b, c0, c1)
          put(ring, ax, y0a, az, 0, 0, c0, nx, 0, nz); put(ring, bx, y0b, bz, 0, 0, c0, nx, 0, nz); put(ring, bx, y1b, bz, 0, 0, c1, nx, 0, nz)
          put(ring, ax, y0a, az, 0, 0, c0, nx, 0, nz); put(ring, bx, y1b, bz, 0, 0, c1, nx, 0, nz); put(ring, ax, y1a, az, 0, 0, c1, nx, 0, nz)
        end
        band(ba + 0.2, bb + 0.2, top_a - 0.7, top_b - 0.7, cw2, cw)
        band(top_a - 0.7, top_b - 0.7, top_a, top_b, cr, cr)
        band(top_a, top_b, top_a + 1.6, top_b + 1.6, cb, { cb[1], cb[2], cb[3], 0 })
        nring = nring + 1
      end
    end
  end
  -- litter: leaves, paper scraps, pebbles over the beds (area-weighted, seeded); coins in the fountain bowl
  local function randomPoint(t, i)
    local u, w = hash(i, 1, 17), hash(i, 2, 17)
    if u + w > 1 then u, w = 1 - u, 1 - w end
    local x = t[1][1] + (t[2][1] - t[1][1]) * u + (t[3][1] - t[1][1]) * w
    local z = t[1][3] + (t[2][3] - t[1][3]) * u + (t[3][3] - t[1][3]) * w
    local y = t[1][2] + (t[2][2] - t[1][2]) * u + (t[3][2] - t[1][2]) * w
    local by = bedAt(R.grid, x, z, y)
    if not by or y - by > 14 then return nil end
    return x, by + 0.42, z
  end
  local want = math.min(M.LITTER_MAX, floor(area / M.LITTER_AREA))
  local cum, acc = {}, 0
  for i, t in ipairs(surfs) do acc = acc + t.area; cum[i] = acc end
  local function pick(r) local lo, hi = 1, #cum; while lo < hi do local m = floor((lo + hi) / 2); if cum[m] < r then lo = m + 1 else hi = m end end; return surfs[lo] end
  local nl = 0
  for i = 1, want do
    local t = #cum > 0 and pick(hash(i, 5, 23) * acc)
    local x, y, z
    if t then x, y, z = randomPoint(t, i) end
    if x and edgeDist(x, z) > 1.2 then
      local kind = hash(i, 9, 29)
      local ang = hash(i, 4, 29) * 6.283
      if kind < 0.5 then
        local leaf = ({ { 150, 112, 52 }, { 128, 92, 46 }, { 170, 140, 70 }, { 112, 118, 60 } })[1 + floor(hash(i, 6, 1) * 4)]
        flake(litter, x, y, z, 0.9, 0.45, ang, { leaf[1], leaf[2], leaf[3], 255 })
      elseif kind < 0.72 then
        flake(litter, x, y, z, 1.0, 0.7, ang, { 226, 222, 206, 255 })                  -- a paper scrap
      else
        flake(litter, x, y + 0.05, z, 0.45, 0.4, ang, { 96, 88, 76, 255 })              -- a pebble
      end
      nl = nl + 1
    end
  end
  local bowlTris = {}
  for _, t in ipairs(surfs) do if t.mat == M.BOWL_MAT then bowlTris[#bowlTris + 1] = t end end
  local ncoins = 0
  for i = 1, (#bowlTris > 0 and M.COINS or 0) do
    local t = bowlTris[1 + floor(hash(i, 3, 41) * #bowlTris)]
    local x, y, z = randomPoint(t, i + 1000)
    if x then coin(litter, x, y + 0.02, z, 0.55, i); ncoins = ncoins + 1 end
  end
  -- the dropped bucket: by the second drain (in a canal), on its side
  local bk = chosen[2] or chosen[1]
  if bk then
    local bx, bz = bk[1] + 7, bk[2] + 3
    local by = bedAt(R.grid, bx, bz, bk[4][1][2]) or (bk[4][1][2] - 3)
    bucket(litter, bx, by + 0.3, bz, hash(bx, bz, 2) * 6.283)
    M.bucketAt = { bx, by, bz }
  end
  -- the falls: a JET (a tall, narrow cluster) gets its nozzle; a FALL down steps leaves its stain on the wall behind it
  local cl = {}
  for _, t in ipairs(fallTris) do
    local cx, cz = (t[1][1] + t[2][1] + t[3][1]) / 3, (t[1][3] + t[2][3] + t[3][3]) / 3
    local k = floor(cx / 16) * 4096 + floor(cz / 16)
    local c = cl[k]
    if not c then c = { tris = {}, x0 = 1e9, x1 = -1e9, z0 = 1e9, z1 = -1e9, y0 = 1e9, y1 = -1e9 }; cl[k] = c end
    c.tris[#c.tris + 1] = t
    for j = 1, 3 do local p = t[j]
      c.x0, c.x1, c.z0, c.z1 = min(c.x0, p[1]), max(c.x1, p[1]), min(c.z0, p[3]), max(c.z1, p[3])
      c.y0, c.y1 = min(c.y0, p[2]), max(c.y1, p[2])
    end
  end
  local nnoz, nstain = 0, 0
  M.pipes = 0
  for _, c in pairs(cl) do
    local jet = (c.x1 - c.x0) < 12 and (c.z1 - c.z0) < 12 and (c.y1 - c.y0) > 4
    if jet then
      local jx, jz = (c.x0 + c.x1) / 2, (c.z0 + c.z1) / 2
      local by = bedAt(R.grid, jx, jz, c.y0 + 1) or c.y0
      nozzle(litter, jx, math.max(by, c.y0 - 0.5), jz)
      nnoz = nnoz + 1
    else
      -- sewer2b: the canal head - a dry pipe mouth where the fall left the wall (its top, along its outward normal)
      if #c.tris >= 6 then
        local sx, sz, sn, nx, nz = 0, 0, 0, 0, 0
        for _, t in ipairs(c.tris) do
          nx, nz = nx + (t.nx or 0), nz + (t.nz or 0)
          for j = 1, 3 do if t[j][2] >= c.y1 - 1 then sx, sz, sn = sx + t[j][1], sz + t[j][3], sn + 1 end end
        end
        if sn > 0 and (nx * nx + nz * nz) > 0.01 then
          local tx, tz = sx / sn, sz / sn
          local l = sqrt(nx * nx + nz * nz)
          local h = wallHit(R, { tx, c.y1 - 2, tz }, { -nx / l, 0, -nz / l }, 8)
          local back = h and (h - 0.3) or 0
          pipeMouth(litter, tx - nx / l * back, c.y1 - 2, tz - nz / l * back, nx, nz)
          M.pipes = (M.pipes or 0) + 1
        end
      end
      for _, t in ipairs(c.tris) do
        local d = { -(t.nx or 0), -(t.ny or 0), -(t.nz or 0) }
        local hits = {}
        for j = 1, 3 do
          local p = t[j]
          local h = wallHit(R, p, d, 6) or wallHit(R, p, { -d[1], -d[2], -d[3] }, 6)
          if not h then break end
          local back = wallHit(R, p, d, 6) and 1 or -1
          hits[j] = { p[1] + back * d[1] * (h - 0.15), p[2] + back * d[2] * (h - 0.15), p[3] + back * d[3] * (h - 0.15) }
        end
        if #hits == 3 then
          local function sc(p) local s = 0.55 + 0.45 * M.noise(p[1] + p[3], 0, 2.5, 8); return { 54, 48, 40, floor(150 * s) } end
          put(stains, hits[1][1], hits[1][2], hits[1][3], 0, 0, sc(hits[1]), -d[1], -d[2], -d[3])
          put(stains, hits[2][1], hits[2][2], hits[2][3], 0, 0, sc(hits[2]), -d[1], -d[2], -d[3])
          put(stains, hits[3][1], hits[3][2], hits[3][3], 0, 0, sc(hits[3]), -d[1], -d[2], -d[3])
          nstain = nstain + 1
        end
      end
    end
  end
  -- puddles: a small fan of the disc's water in each drain
  local puddles = {}
  for i, s in ipairs(chosen) do
    local b = bedAt(R.grid, s[1], s[2], s[4][1][2]) or (s[4][1][2] - 3)
    local r = 2.5 + 2 * hash(s[1], s[2], 9)
    local n = 12
    for k = 0, n - 1 do
      local a0, a1 = k / n * 2 * math.pi, (k + 1) / n * 2 * math.pi
      local r0 = r * (0.75 + 0.4 * hash(s[1] + k, s[2], 4))
      local r1 = r * (0.75 + 0.4 * hash(s[1] + (k + 1) % n, s[2], 4))
      local x0, z0 = s[1] + math.cos(a0) * r0, s[2] + math.sin(a0) * r0
      local x1, z1 = s[1] + math.cos(a1) * r1, s[2] + math.sin(a1) * r1
      local y = b + 0.5
      local c = { 255, 255, 255, 255 }
      put(puddles, s[1], y, s[2], s[1] / 24, s[2] / 24, c); put(puddles, x0, y, z0, x0 / 24, z0 / 24, c); put(puddles, x1, y, z1, x1 / 24, z1 / 24, c)
    end
  end
  return { film = film, ring = ring, sheet = sheet, puddles = puddles, litter = litter, stains = stains, surf = surf, falls = falls,
    rings = nring, nPuddles = #chosen, nLitter = nl, nCoins = ncoins, nNozzles = nnoz, nStains = nstain,
    depth = depthN > 0 and depthSum / depthN or 3 }
end

local function model(key, mesh, verts)
  local lo, hi = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
  for i = 1, #verts, 12 do
    for k = 1, 3 do local x = verts[i + k - 1]; if x < lo[k] then lo[k] = x end; if x > hi[k] then hi[k] = x end end
  end
  return { rec = { file = "plus_sewer:" .. key, name = "plus_sewer:" .. key, archive = "plus", plus = true, bmin = lo, bmax = hi,
    lights = require("src.colosseum.plus.hm.HmModels").LIGHTS }, mesh = mesh, clips = {}, speeds = {}, tris = #verts / 36 }
end
local function plainMesh(verts, image, opaque)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local bytes = Cmdl.build({ meshes = { { verts = verts, diffuse = { 255, 255, 255, 255 }, renderMode = 4, cull = 0, translucent = not opaque or nil } } }, function() return nil end)
  local cm = require("src.colosseum.render.CmdlMesh").fromBytes(bytes)
  if cm then for _, q in ipairs(cm.parts) do q.zBias = 2 * require("src.colosseum.plus.zfight.ZBias").UNIT; if image then q.image = image; q.wrapS, q.wrapT = "repeat", "repeat" end end end -- sewer2: the generated bed texture
  return cm
end

local function newActor(f, m)
  if not (m and m.mesh) then return nil end
  local FA = require("src.colosseum.field.FieldActor")
  local a = FA.new(m, nil, 0, 0, 0, 0)
  a.radius = -((f.player and f.player.radius) or 4)
  a.sewer1 = true
  a.noShadow = true
  return a
end

function M.build(f)
  local bytes = require("src.colosseum.CmdlFormat").decompress(f.cache:read(f.rec.file) or "")
  if not bytes then return nil, "no room bytes" end
  local R, why = readRoom(bytes)
  if not R then return nil, why end
  local g = M.geometry(R)
  local st = { room = f.room, firsts = R.firsts, parts = {}, geo = g, actors = {} }
  for _, p in ipairs(f.room.parts or {}) do
    if R.firsts[p.first] then st.parts[#st.parts + 1] = { p = p, diffuse = { p.diffuse[1], p.diffuse[2], p.diffuse[3], p.diffuse[4] } } end
  end
  local tex = M.texture()
  if #g.film > 0 then st.film = newActor(f, model("film", plainMesh(g.film, tex), g.film)) end
  if #g.ring > 0 then st.ring = newActor(f, model("ring", plainMesh(g.ring), g.ring)) end
  if #g.litter > 0 then st.litter = newActor(f, model("litter", plainMesh(g.litter, nil, true), g.litter)) end -- sewer2
  if #g.stains > 0 then st.stains = newActor(f, model("stains", plainMesh(g.stains), g.stains)) end -- sewer2
  local DW = require("src.colosseum.plus.water.DiscWater")
  if #g.sheet > 0 then
    local cm = DW.build(f, { { verts = g.sheet, water = "pool" } })
    if cm then st.sheet = newActor(f, model("sheet", cm, g.sheet)); st.sheetDiffuse = {}; for i, q in ipairs(cm.parts) do st.sheetDiffuse[i] = { q.diffuse[1], q.diffuse[2], q.diffuse[3], q.diffuse[4] } end end
  end
  if #g.puddles > 0 then
    local cm = DW.build(f, { { verts = g.puddles, water = "pool" } })
    if cm then st.puddles = newActor(f, model("puddles", cm, g.puddles)) end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.surf, M.stats.falls, M.stats.ring, M.stats.puddles = g.surf, g.falls, g.rings, g.nPuddles
  M.stats.litter, M.stats.coins, M.stats.nozzles, M.stats.stains, M.stats.pipes = g.nLitter, g.nCoins, g.nNozzles, g.nStains, M.pipes
  return st
end

-- ---- applying a level ---------------------------------------------------------------------------------------------
local function setDisc(st, a)
  local room = st.room
  if not room then return end
  if a <= 0 then
    -- out of the draw list
    if not st.removed then
      local keep = {}
      for _, p in ipairs(room.parts) do if not st.firsts[p.first] then keep[#keep + 1] = p end end
      st.saved = room.parts
      room.parts = keep
      st.removed = true
      room._gxList, room._maVisible = nil, nil -- town1: the lists cached per draw list (render/gfx/GfxMaterial.with, models/Ambient.visible) - rebuilt
      M.stats.hidden = #st.saved - #keep
    end
    return
  end
  -- town1 (user 2026-12-23: "after restoring the water to the town the water didn't reappear until I went into a building and
  -- came back out"): two lists are cached per mesh from its draw list - models/Ambient.visible (room._maVisible: Phenac's
  -- animated fountain sets are drawn by their own models, the room draws the rest - THIS list) and GfxMaterial.with
  -- (room._gxList: the game-material colours). A room first drawn DRY cached both without the water, so the refilled draw
  -- list was never used until a reload. Both are dropped whenever the draw list changes.
  if st.removed then room.parts = st.saved; st.saved = nil; st.removed = false; room._gxList, room._maVisible = nil, nil end -- town1
  for _, e in ipairs(st.parts) do
    local d = e.diffuse
    e.p.diffuse = { d[1] * a, d[2] * a, d[3] * a, d[4] * a }
  end
end

local function listed(f, a)
  if not a then return end
  for _, x in ipairs(f.npcs or {}) do if x == a then return end end
  f.npcs[#f.npcs + 1] = a
end

function M.apply(st, f, level, moving)
  setDisc(st, M.discAlpha(level))
  local dry = 1 - level
  if st.film then st.film.hidden = dry <= 0.01; st.film.y = 0 end
  if st.ring then st.ring.hidden = dry <= 0.01 end
  if st.litter then st.litter.hidden = level > 0.35 end -- sewer2: the litter shows once the water is down
  if st.stains then st.stains.hidden = dry <= 0.01 end
  if st.puddles then st.puddles.hidden = level > 0.05 end
  local sa = M.sheetAlpha(level, moving)
  if st.sheet then
    st.sheet.hidden = sa <= 0.01
    st.sheet.y = -(st.geo.depth + 0.6) * (1 - level)
    for i, q in ipairs(st.sheet.m.mesh.parts or {}) do
      local d = st.sheetDiffuse[i]
      if d then q.diffuse = { d[1] * sa, d[2] * sa, d[3] * sa, d[4] * sa } end
    end
  end
  for _, k in ipairs({ "film", "ring", "puddles", "sheet", "litter", "stains" }) do
    local a = st[k]
    if a then
      -- the film and ring fade with the dryness (one shared mesh each: the part's diffuse)
      if (k == "film" or k == "ring" or k == "stains") and a.m.mesh.parts then
        for _, q in ipairs(a.m.mesh.parts) do q.diffuse = { 1, 1, 1, min(1, dry * 1.4) } end
      end
      if not a.hidden then listed(f, a) end
    end
  end
end

-- the room's ambient loop (the fountains): stopped while dry, started again when the water is back
local function ambient(st, f, dry)
  local okS, S15 = pcall(require, "src.colosseum.field.FieldSound15")
  if not okS then return end
  local Audio = require("src.colosseum.ColosseumAudio")
  -- (the room's own loop: the last ambient the scripts started, if it is playing now - a stale id from another room is not)
  if st.ambientId == nil then local id0 = S15.lastAmbient; st.ambientId = (id0 and Audio.isPlaying(id0)) and id0 or false; st.ambientWas = st.ambientId and true or false end
  local id = st.ambientId
  if not id then return end
  if dry then
    if Audio.isPlaying(id) then pcall(Audio.stop, id); M.stats.ambientStopped = M.stats.ambientStopped + 1 end
  elseif not Audio.isPlaying(id) and st.ambientWas then
    pcall(Audio.play, id, f.cache)
  end
end

-- PlusField.update: P = the + field (P.s.store), f = the field
function M.tick(P, f, dt)
  if M.OFF or not (f and f.rec and f.room) then return end
  if f.rec.name ~= M.ROOM or f.rec.plusRoom then M.state = nil; return end
  local store = P and P.s and P.s.store
  if not store then return end
  local want = M.wantDry(function(k) return store:flag(k) end)
  -- the first look at this room load: was Phenac dry when Wes arrived?
  if M.seenRoom ~= f.room then M.seenRoom, M.want0, M.failedRoom = f.room, want, nil end
  local st = M.state
  if st and st.room ~= f.room then st = nil; M.state = nil end
  if not st then
    if not want or M.failedRoom == f.room then return end -- (wet: the disc's room as it is - nothing built)
    local okB, s = pcall(M.build, f)
    if not okB or not s then M.stats.errors = M.stats.errors + 1; M.err = tostring(s); M.failedRoom = f.room; return end
    st = s
    -- dry on arrival: dry at once; dried while Wes is here (ILKA's ask): the water drains before his eyes
    st.level = M.want0 and 0 or 1
    st.target = st.level
    if not M.want0 then st.delay = M.DELAY end
    M.state = st
  end
  local target = want and 0 or 1
  if target ~= st.target then st.target = target; st.delay = M.DELAY; M.stats.changes = M.stats.changes + 1 end
  local before = st.level
  -- (a change waits M.DELAY s: the quest's scene cuts to the fountain first)
  if st.delay and st.delay > 0 then st.delay = st.delay - (dt or 0) else st.level = M.levelStep(st.level, st.target, dt or 0) end
  local moving = st.level ~= st.target or before ~= st.level
  M.apply(st, f, st.level, moving)
  st.tAmb = (st.tAmb or 0) + (dt or 0)
  if st.tAmb > 0.25 then st.tAmb = 0; ambient(st, f, st.level < 0.5) end
end

-- (the harness / scenes) how far along the water is: 0 dry .. 1 full; nil = not in Phenac
function M.level() return M.state and M.state.level or nil end

return M
