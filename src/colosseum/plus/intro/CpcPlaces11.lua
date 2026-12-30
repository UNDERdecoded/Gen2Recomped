-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: THE CUTSCENE KIT, PASS 11 (cpcmod3). USER 2026-12-29: "also lets make sure the models in the cutscene are
-- revamped as well". What CpcWorld's places draw with library_cpcmod3's models (lib_*_cpw7.glb,
-- tools/colosseum_plus/assets/make_library_models_cpcmod3.py), and the lava that lies on GROUDON's ground:
--   * river / pool: banks of cooled crust round a glowing bed, brighter in the middle, with ragged edges and drifting plates
--     (they were flat orange strips and discs with straight edges, right at the lens);
--   * put: one kit model at an old piece's spot; false -> CpcWorld draws the old piece.
-- Built once with its place (two meshes as before: no draw more). No random draws in here: the seeded layout stays put.
-- Off: CpcWorld.CUT11 = false (env CPCMOD3OFF=1).

local M = {}
local sin, cos, abs, max, min, pi, sqrt, floor = math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.sqrt, math.floor
local UP = { 0, 1, 0 }
M.stats = { put = 0, miss = 0, rivers = 0, pools = 0 }

local function W() return require("src.colosseum.plus.intro.CpcWorld") end
function M.on() return W().CUT11 == true end

-- a kit model at an old piece's spot (its LOD on phones, its lit faces into e)
function M.put(g, e, id, x, y, z, yaw, k, ky, tint, low, em)
  local w = W()
  if not w.CUT11 then return false end
  local ok = w.set3(g, e, id .. "_cpw7", x, y, z, yaw, k, ky, tint, low, em)
  M.stats[ok and "put" or "miss"] = M.stats[ok and "put" or "miss"] + 1
  return ok
end

local function push(g, p, n, c, em) g.v[#g.v + 1] = { p[1], p[2], p[3], n[1], n[2], n[3], c[1], c[2], c[3], em or 0 } end
local function quad(g, a, b, c, d, n, ca, cb, cc, cd, em)
  push(g, a, n, ca, em); push(g, b, n, cb, em); push(g, c, n, cc, em)
  push(g, a, n, ca, em); push(g, c, n, cc, em); push(g, d, n, cd, em)
end
-- a fixed ripple in -1..1 (no random state, the same with and without love)
local function wob(a, b) return 0.55 * sin(a * 1.31 + b * 2.17) + 0.3 * sin(a * 2.93 - b * 1.7 + 1.1) + 0.15 * sin(a * 6.1 + b * 4.3) end
local function heat(q, n) -- q = 0 at the edge .. 1 in the middle; n = the ripple
  local t = max(0, min(1, q * 1.05 + n * 0.25))
  return { 0.5 + 0.5 * t, 0.07 + 0.55 * t * t, 0.015 + 0.13 * t * t * t }
end
local CRUST, BANK, FOOT = { 0.085, 0.05, 0.045 }, { 0.15, 0.09, 0.075 }, { 0.12, 0.075, 0.065 }

-- a plate of crust afloat: a crooked five-sided slab
local function plate(g, x, y, z, r, seed)
  local P = {}
  for i = 0, 4 do
    local a = i / 5 * 2 * pi + seed
    local q = r * (0.72 + 0.28 * wob(i * 2.3, seed))
    P[i + 1] = { x + cos(a) * q, y + 0.1 * wob(seed, i), z + sin(a) * q * 0.75 }
  end
  local c = { x, y + 0.12, z }
  for i = 1, 5 do push(g, c, UP, BANK); push(g, P[i], UP, CRUST); push(g, P[i % 5 + 1], UP, CRUST) end
end

-- the river's bed across: share of the half width; the banks beyond it
local BED = { -1, -0.5, 0.08, 0.55, 1 }
local BED_LOW = { -1, 0, 1 }
-- pts = { x, z, half width } along the old strip's own line; at(x, z) = the ground
function M.river(g, e, at, pts, low)
  if not M.on() or #pts < 3 then return false end
  local sub, bed = low and 1 or 2, low and BED_LOW or BED
  local line = {}
  for i = 1, #pts - 1 do -- (a smooth curve through the old corners)
    local a, b, c, d = pts[max(1, i - 1)], pts[i], pts[i + 1], pts[min(#pts, i + 2)]
    for s = 0, sub - 1 do
      local t = s / sub
      local t2, t3 = t * t, t * t * t
      local q = {}
      for k = 1, 3 do q[k] = 0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t2 + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t3) end
      line[#line + 1] = q
    end
  end
  line[#line + 1] = pts[#pts]
  local prev
  local n = #line
  for i = 1, n do
    local p, a, b = line[i], line[max(1, i - 1)], line[min(n, i + 1)]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local l = max(1e-4, sqrt(dx * dx + dz * dz))
    local nx, nz = -dz / l, dx / l
    local t = (i - 1) / (n - 1)
    local taper = min(1, 0.25 + t * 9, 0.12 + (1 - t) * 6) -- (it wells up narrow and dies out in the crust)
    local wl = p[3] * taper * (1.02 + 0.34 * wob(i * 0.62, 1.7))
    local wr = p[3] * taper * (1.02 + 0.34 * wob(i * 0.55, 6.1))
    local mid = at(p[1], p[2]) + 0.3
    local cur = { bed = {}, c = {} }
    for k, q in ipairs(bed) do
      local w = q < 0 and wl or wr
      local x, z = p[1] + nx * q * w, p[2] + nz * q * w
      cur.bed[k] = { x, max(mid, at(x, z) + 0.12) + 0.12 * (1 - abs(q)), z }
      cur.c[k] = heat((1 - abs(q)) * min(1, 0.55 + taper * 0.5), wob(i * 0.8 + k, k * 1.9))
    end
    for s = -1, 1, 2 do -- the banks: a rolled lip, then down to the ground
      local w = s < 0 and wl or wr
      local lip = 1.6 + 0.7 * wob(i * 0.9, s * 3)
      local x1, z1 = p[1] + nx * s * (w + lip * 0.5), p[2] + nz * s * (w + lip * 0.5)
      local x2, z2 = p[1] + nx * s * (w + lip * 1.9), p[2] + nz * s * (w + lip * 1.9)
      cur[s] = { cur.bed[s < 0 and 1 or #bed], { x1, max(mid, at(x1, z1)) + 0.45 + 0.4 * wob(i * 1.3, s * 5), z1 }, { x2, at(x2, z2) - 0.15, z2 } }
    end
    if prev then
      for k = 1, #bed - 1 do quad(e, prev.bed[k], prev.bed[k + 1], cur.bed[k + 1], cur.bed[k], UP, prev.c[k], prev.c[k + 1], cur.c[k + 1], cur.c[k], 0.9) end
      for s = -1, 1, 2 do
        local A, B = prev[s], cur[s]
        local inn, out = { -nx * s * 0.7, 0.7, -nz * s * 0.7 }, { nx * s * 0.5, 0.86, nz * s * 0.5 }
        local hot = { 0.34, 0.09, 0.04 }
        quad(g, A[1], A[2], B[2], B[1], inn, hot, BANK, BANK, hot)
        quad(g, A[2], A[3], B[3], B[2], out, BANK, FOOT, FOOT, BANK)
      end
      if not low and i % 4 == 2 and t > 0.08 and t < 0.95 then
        local q = 0.55 * wob(i * 2.1, 4)
        local w = q < 0 and wl or wr
        plate(g, p[1] + nx * q * w, mid + 0.22, p[2] + nz * q * w, min(wl, wr) * (0.3 + 0.12 * wob(i, 9)), i * 1.7)
      end
    end
    prev = cur
  end
  M.stats.rivers = M.stats.rivers + 1
  return true
end

-- a pool of it: rx / rz radii
function M.pool(g, e, at, x, z, rx, rz, low)
  if not M.on() then return false end
  local n = low and 10 or 20
  local fr = low and { 0.6, 1 } or { 0.4, 0.75, 1 }
  local sd = (x * 0.37 + z * 0.11) % 6.283
  local y0 = at(x, z) + 0.3
  local function edge(a) return 0.9 + 0.2 * wob(cos(a) * 2.1 + sd, sin(a) * 2.1) + 0.05 * wob(a * 0 + cos(a) * 5, sin(a) * 5 + sd) end
  local rows = {}
  for i = 0, n - 1 do
    local a = i / n * 2 * pi
    local q = edge(a)
    local r = { p = {}, c = {} }
    for k, f in ipairs(fr) do
      r.p[k] = { x + cos(a) * rx * q * f, y0 + 0.1 * (1 - f), z + sin(a) * rz * q * f }
      r.c[k] = heat(1 - f * 0.95, wob(i * 1.1 + k + sd, k * 2.3))
    end
    local lip = 1.7 + 0.8 * wob(cos(a) * 3 + sd, sin(a) * 3)
    local ax, az = x + cos(a) * (rx * q + lip * 0.5), z + sin(a) * (rz * q + lip * 0.5)
    local bx, bz = x + cos(a) * (rx * q + lip * 2.1), z + sin(a) * (rz * q + lip * 2.1)
    r.lip, r.foot = { ax, max(y0, at(ax, az)) + 0.5 + 0.4 * wob(i * 1.9, sd), az }, { bx, at(bx, bz) - 0.15, bz }
    r.inn, r.out = { -cos(a) * 0.7, 0.7, -sin(a) * 0.7 }, { cos(a) * 0.5, 0.86, sin(a) * 0.5 }
    rows[i + 1] = r
  end
  local c0, cc = { x, y0 + 0.12, z }, heat(1, 0.3)
  local hot = { 0.34, 0.09, 0.04 }
  for i = 1, n do
    local A, B = rows[i], rows[i % n + 1]
    push(e, c0, UP, cc, 0.9); push(e, A.p[1], UP, A.c[1], 0.9); push(e, B.p[1], UP, B.c[1], 0.9)
    for k = 1, #fr - 1 do quad(e, A.p[k], A.p[k + 1], B.p[k + 1], B.p[k], UP, A.c[k], A.c[k + 1], B.c[k + 1], B.c[k], 0.9) end
    local m = #fr
    quad(g, A.p[m], A.lip, B.lip, B.p[m], A.inn, hot, BANK, BANK, hot)
    quad(g, A.lip, A.foot, B.foot, B.lip, A.out, BANK, FOOT, FOOT, BANK)
  end
  if not low then
    for k = 1, 4 do local a = sd + k * 1.7; local q = 0.35 + 0.12 * (k % 3); plate(g, x + cos(a) * rx * q, y0 + 0.24, z + sin(a) * rz * q, min(rx, rz) * (0.15 + 0.04 * (k % 3)), a * 3) end
  end
  M.stats.pools = M.stats.pools + 1
  return true
end

return M
