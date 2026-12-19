-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POLISH round 5: SNOW ON RIMEHOLD'S BUILDINGS (COLOSSEUM_PLUS.md 17.22).
--
-- The coordinator's critique of the Northreach outpost: "plain white boxes with no snow on roofs". The outpost's kit
-- buildings (assets/Buildings, style "north") get ORIGINAL snow, made at run time into the ice region's solid mesh
-- (plus/ice/IceRegion.buildVerts, one "-- polish5" line; its ice shader lights it like the drifts and the glaciers):
--   * a thick CAP on every roof slope - a lip with depth hanging over the eaves, the slab's ends showing its thickness at
--     the gables, lumps along the ridge; a blanket on a flat roof inside the parapet;
--   * thin caps on the door canopies, the shop awnings and the porch roofs;
--   * ICICLES along the eaves (and off the canopies);
--   * BANKS drifted against the wall feet - the back and the sides, the front only clear of the door.
-- Visual only: the buildings keep their own collision. The shell's numbers are read the way assets/BuildKit builds it
-- (the top floor's rectangle, the gable's rise, the overhang); a building's frame is assets/Buildings.toWorld, the road's
-- frame turns it into the world. Pure helpers (`shellOf`, `verts`) are exported for the tests. No disc data.

local M = {}
M.SNOW = { 0.95, 0.97, 1.0, 0.15 }    -- (IceRegion.SNOW: alpha = the shader's gloss)
M.ICICLE = { 0.82, 0.9, 0.98, 0.85 }
M.stats = { buildings = 0, tris = 0 }

local sin, sqrt, floor, min, max, pi = math.sin, math.sqrt, math.floor, math.min, math.max, math.pi

local function hash(i, seed)
  local h = (i * 73856093 + (seed or 1) * 19349663 + 83492791) % 2147483647
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
local function tri(V, a, b, c) V[#V + 1] = a; V[#V + 1] = b; V[#V + 1] = c end
-- flat-shaded triangle: { x, y, z, nx, ny, nz, r, g, b, a } x 3 (IceRegion's vertex format)
local function facet(V, p1, p2, p3, col)
  local ux, uy, uz = p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3]
  local vx, vy, vz = p3[1] - p1[1], p3[2] - p1[2], p3[3] - p1[3]
  local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local l = sqrt(nx * nx + ny * ny + nz * nz)
  if l < 1e-9 then return end
  nx, ny, nz = nx / l, ny / l, nz / l
  if ny < -0.2 then nx, ny, nz = -nx, -ny, -nz end
  local c1, c2, c3 = p1.c or col, p2.c or col, p3.c or col
  tri(V, { p1[1], p1[2], p1[3], nx, ny, nz, c1[1], c1[2], c1[3], c1[4] or 1 },
    { p2[1], p2[2], p2[3], nx, ny, nz, c2[1], c2[2], c2[3], c2[4] or 1 },
    { p3[1], p3[2], p3[3], nx, ny, nz, c3[1], c3[2], c3[3], c3[4] or 1 })
end
local function grid(V, P, col)
  for i = 1, #P - 1 do
    local r0, r1 = P[i], P[i + 1]
    for j = 1, #r0 - 1 do
      facet(V, r0[j], r1[j], r1[j + 1], col)
      facet(V, r0[j], r1[j + 1], r0[j + 1], col)
    end
  end
end

-- the shell of a building record as BuildKit makes it -> { p (merged kit), w, d, fh, floors, x0..z1 (top floor), ry, roof,
-- rise, td, tw, door (x of the door or nil) } | nil
function M.shellOf(b)
  local okC, Cat = pcall(require, "src.colosseum.plus.assets.Catalog")
  local okB, Bl = pcall(require, "src.colosseum.plus.assets.Buildings")
  if not (okC and okB) then return nil end
  local def = Cat.get("bk_" .. tostring(b.style or "phenac") .. "." .. tostring(b.kit or "shell_house"))
  if not (def and def.kit) then return nil end
  local p = {}
  for k, v in pairs(def.kit) do p[k] = v end
  for k, v in pairs(Bl.shellKit(b, Bl.style(b.style or "phenac"))) do p[k] = v end
  local w, d, floors, fh = p.w or 64, p.d or 48, p.floors or 1, p.fh or 28
  local s = (p.setback or 0) * (floors - 1)
  local front = floors > 1 and (p.terrace or 0) or 0
  local over = floors > 1 and (p.overhang or 0) or 0
  local x0, z0, x1, z1 = -w / 2 + s, -d / 2 + s, w / 2 - s, d / 2 - s - front + over
  local td = z1 - z0
  local door = nil
  if p.door ~= false then door = (type(p.door) == "table" and p.door.at) or 0 end
  return { p = p, w = w, d = d, fh = fh, floors = floors, x0 = x0, z0 = z0, x1 = x1, z1 = z1, cx = (x0 + x1) / 2, cz = (z0 + z1) / 2,
    ry = floors * fh + 1.4, roof = p.roof or "flat", rise = p.rise or min(18, td * 0.32), td = td, tw = x1 - x0, door = door }
end

-- the snow of one building into V (world vertices). W(lx, ly, lz) -> { x, y, z } maps the building's own frame to the world.
function M.verts(V, b, W, seed)
  local sh = M.shellOf(b)
  if not sh then return V, 0 end
  local n0 = seed or 1
  local SN, IC = M.SNOW, M.ICICLE
  local start = #V
  local function Wc(lx, ly, lz, c) local q = W(lx, ly, lz); q.c = c; return q end
  -- a cap along a slope: from the eave (z = ze, y = ye) up to (z = zr, y = yr) across x0..x1, th thick; the lip below the eave
  local function slopeCap(x0, x1, ze, ye, zr, yr, th, ridgeLumps)
    local nx = max(2, floor((x1 - x0) / 7))
    local rows = {}
    for j = 0, 4 do
      local t = j / 4
      local row = {}
      for i = 0, nx do
        local x = x0 + (x1 - x0) * i / nx
        local bump = 0.5 * th * (hash(i * 31 + j * 7 + n0, 401) - 0.5)
        if j == 4 and ridgeLumps then bump = bump + th * 0.6 * hash(i + n0 * 13, 403) end
        local y = ye + (yr - ye) * t + th * (0.75 + 0.25 * sin(pi * t)) + bump
        row[#row + 1] = Wc(x, y, ze + (zr - ze) * t, SN)
      end
      rows[#rows + 1] = row
    end
    grid(V, rows, SN)
    local dir = ze >= zr and 1 or -1
    local low = {}
    for i = 0, nx do
      local x = x0 + (x1 - x0) * i / nx
      low[#low + 1] = Wc(x, ye - (0.6 + 1.4 * hash(i * 17 + n0, 405)), ze + dir * 1.0, SN)
    end
    grid(V, { rows[1], low }, SN)
    for _, i in ipairs({ 0, nx }) do
      local x = x0 + (x1 - x0) * i / nx
      for j = 1, 4 do
        local t0, t1 = (j - 1) / 4, j / 4
        local a2 = Wc(x, ye + (yr - ye) * t0 - 0.2, ze + (zr - ze) * t0, SN)
        local c2 = Wc(x, ye + (yr - ye) * t1 - 0.2, ze + (zr - ze) * t1, SN)
        facet(V, rows[j][i + 1], rows[j + 1][i + 1], c2, SN)
        facet(V, rows[j][i + 1], c2, a2, SN)
      end
    end
  end
  local function icicles(x0, x1, z, y, k)
    local x, i = x0 + 1.5, 0
    while x < x1 - 1 do
      i = i + 1
      local h = hash(i * 13 + k * 101 + n0, 407)
      if h > 0.28 then
        local L = 1.6 + 6.5 * hash(i * 7 + k * 59 + n0, 409) ^ 1.6
        local r = 0.35 + 0.35 * h
        local tip = Wc(x, y - L, z, IC)
        local a1, a2, a3 = Wc(x - r, y, z - r, IC), Wc(x + r, y, z - r, IC), Wc(x, y, z + r, IC)
        facet(V, a1, a2, tip, IC); facet(V, a2, a3, tip, IC); facet(V, a3, a1, tip, IC)
      end
      x = x + 2.2 + 2.6 * hash(i * 3 + k + n0, 411)
    end
  end
  local cz = sh.cz
  if sh.roof == "gable" then
    local hd, o = sh.td / 2 + 3, 3
    slopeCap(sh.x0 - o - 0.8, sh.x1 + o + 0.8, cz + hd + 0.6, sh.ry - 0.2, cz, sh.ry + sh.rise, 2.0, true)
    slopeCap(sh.x0 - o - 0.8, sh.x1 + o + 0.8, cz - hd - 0.6, sh.ry - 0.2, cz, sh.ry + sh.rise, 2.0, true)
    icicles(sh.x0 - o, sh.x1 + o, cz + hd + 0.4, sh.ry - 1.4, 1)
    icicles(sh.x0 - o, sh.x1 + o, cz - hd - 0.4, sh.ry - 1.4, 2)
  elseif sh.roof == "shed" then
    local o = 2
    slopeCap(sh.x0 - o - 0.6, sh.x1 + o + 0.6, sh.z1 + o + 0.6, sh.ry - 0.2, sh.z0 - o, sh.ry + (sh.p.rise or 8), 1.8, false)
    icicles(sh.x0 - o, sh.x1 + o, sh.z1 + o + 0.4, sh.ry - 1.4, 1)
  else
    local rows = {}
    for j = 0, 4 do
      local row = {}
      for i = 0, 6 do
        local x = sh.x0 + 1.6 + (sh.tw - 3.2) * i / 6
        local z = sh.z0 + 1.6 + (sh.td - 3.2) * j / 4
        local edge = (i == 0 or i == 6 or j == 0 or j == 4) and 0.3 or 1
        row[#row + 1] = Wc(x, sh.ry + 0.4 + 2.4 * edge + 0.6 * hash(i + j * 7 + n0, 413), z, SN)
      end
      rows[#rows + 1] = row
    end
    grid(V, rows, SN)
    icicles(sh.x0, sh.x1, sh.z1 + 1.2, sh.ry, 3)
  end
  local p, fh, d = sh.p, sh.fh, sh.d
  if sh.door then
    if (p.porch or 0) > 0 then
      local pw = min(sh.w - 6, p.porchW or 34)
      slopeCap(sh.door - pw / 2 - 2, sh.door + pw / 2 + 2, d / 2 + p.porch + 1, fh - 3, d / 2, fh, 1.1, false)
      icicles(sh.door - pw / 2 - 2, sh.door + pw / 2 + 2, d / 2 + p.porch + 1.4, fh - 3.6, 4)
    elseif p.canopy ~= false then
      local y = min(fh - 1, 29)
      slopeCap(sh.door - 11, sh.door + 11, d / 2 + 6, y - 2, d / 2, y, 0.9, false)
      icicles(sh.door - 11, sh.door + 11, d / 2 + 6.3, y - 2.5, 5)
    end
  end
  if p.awning then
    local aw = min(sh.w - 8, 36)
    slopeCap(-aw / 2, aw / 2, d / 2 + 12, fh - 7, d / 2, fh - 2, 1.0, false)
  end
  local function bank(ax, az, bx, bz, ox, oz, k)
    local len = sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
    local n = max(2, floor(len / 6))
    local rows = { {}, {}, {} }
    for i = 0, n do
      local t = i / n
      local x, z = ax + (bx - ax) * t, az + (bz - az) * t
      local h = 3 + 4.5 * hash(i * 11 + k * 37 + n0, 415)
      local reach = 9 + 6 * hash(i * 5 + k * 41 + n0, 417)
      local endk = min(1, min(t, 1 - t) * 6 + 0.25)
      rows[1][#rows[1] + 1] = Wc(x + ox * 0.3, h * endk, z + oz * 0.3, SN)
      rows[2][#rows[2] + 1] = Wc(x + ox * reach * 0.45, h * 0.55 * endk, z + oz * reach * 0.45, SN)
      rows[3][#rows[3] + 1] = Wc(x + ox * reach, -0.6, z + oz * reach, SN)
    end
    grid(V, rows, SN)
  end
  local hw, hd2 = sh.w / 2, d / 2
  bank(hw, -hd2, -hw, -hd2, 0, -1, 1)
  bank(-hw, -hd2, -hw, hd2, -1, 0, 2)
  bank(hw, hd2, hw, -hd2, 1, 0, 3)
  if sh.door then
    local clear = (p.porch or 0) > 0 and (min(sh.w - 6, p.porchW or 34) / 2 + 4) or 14
    if sh.door - clear > -hw + 6 then bank(-hw, hd2, sh.door - clear, hd2, 0, 1, 4) end
    if sh.door + clear < hw - 6 then bank(sh.door + clear, hd2, hw, hd2, 0, 1, 5) end
  else
    bank(-hw, hd2, hw, hd2, 0, 1, 4)
  end
  local tris = (#V - start) / 3
  M.stats.buildings = M.stats.buildings + 1
  M.stats.tris = M.stats.tris + tris
  return V, tris
end

-- a wind-sculpted DRIFT (road units): { x, z, rx, rz, h, a (deg: the long axis), seed } - a soft dome, steeper on its lee
function M.driftVerts(V, d, fr, landY)
  local rx, rz, h = d.rx or d[3] or 40, d.rz or d[4] or 20, d.h or d[5] or 8
  local x0, z0 = d.x or d[1], d.z or d[2]
  local a = math.rad(d.a or d[6] or 0)
  local ca, sa = math.cos(a), math.sin(a)
  local sd = d.seed or d[7] or 1
  local rows = {}
  for _, t in ipairs({ 1.0, 0.8, 0.55, 0.3, 0.0 }) do
    local row = {}
    for k = 0, 16 do
      local ang = k / 16 * 2 * pi
      local lee = 0.85 + 0.3 * math.cos(ang) -- (longer tail on one side)
      local wob = 0.9 + 0.2 * hash((k % 16) + floor(t * 10) * 17 + sd * 31, 419)
      local ex, ez = math.cos(ang) * rx * t * lee * wob, math.sin(ang) * rz * t * wob
      local lx, lz = x0 + ex * ca - ez * sa, z0 + ex * sa + ez * ca
      local gy = landY and landY(lx, lz) or 0
      local wx, wz = fr:toWorld(lx, lz)
      local q = { wx, gy - 0.8 + h * (1 - t * t), wz }
      q.c = M.SNOW
      row[#row + 1] = q
    end
    rows[#rows + 1] = row
  end
  grid(V, rows, M.SNOW)
  return V
end

-- every building of a road room's record (road units -> the world through the road frame `fr`; landY(x, z) = the ground)
function M.roadVerts(V, def, fr, landY)
  if type(def) ~= "table" then return V end
  for _, d in ipairs(def.ice and def.ice.snowDrifts or {}) do pcall(M.driftVerts, V, d, fr, landY) end -- polish5: placed drifts (the outpost's)
  if type(def.buildings) ~= "table" then return V end
  local Bl = require("src.colosseum.plus.assets.Buildings")
  for i, b in ipairs(def.buildings) do
    if type(b) == "table" and b.snow ~= false then
      local gy = b.y or (landY and landY(b.x, b.z)) or 0
      pcall(M.verts, V, b, function(lx, ly, lz)
        local rx, rz = Bl.toWorld(b, lx, lz)
        local wx, wz = fr:toWorld(rx, rz)
        return { wx, gy + ly, wz }
      end, i * 7)
    end
  end
  return V
end

return M
