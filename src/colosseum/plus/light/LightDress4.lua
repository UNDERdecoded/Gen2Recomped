-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 4: ROOM FULLNESS for the Relic Hollow / Relic Depths rooms (user standard: "look like the
-- actual Colosseum game or better" - the disc's areas are dense: props clustered at the walls, layered relief, pools of
-- light, life). ORIGINAL geometry built into the room's dressed mesh (appended from LightCave.extend, so the room's own
-- light set lights it); every picture a disc atlas rectangle BY REFERENCE (hm/HmDress records):
--
--   look.flags = { x0, z0, x1, z1, size = u, gap = u?, h = u?, tilt = u?, crack = 0..1?, missing = 0..1?, tex = <rec>, cell = 0..1? (the share of the picture one flag shows: a
--                  paving sheet's single stone),
--                  keep = { { x, z, r } }?, annulus = { x, z, r, w }?, tint = { r, g, b }?, seed? }
--       WORN, CRACKED FLAGSTONES laid over the floor: each flag a low slab of its own height and tilt, some split by a
--       crack, some missing (the floor under it - moss / earth - shows), darker toward the walls; `keep` = spots left
--       bare (the ring, the stones' plinths, doorways).
--   look.ring = { x, z, r, w = u, h = u?, tex = <rec>, kerb = <rec>?, gaps = { { a0, a1 } }? (deg) }
--       a CARVED RING laid round a group (the Echo Hall's three stones): a band of pale fitted stones with a kerb on
--       both edges.
--   look.plinths = { { x, z, r, h? } }, plinthTex = <rec>     -- round worn bases under standing stones / statues
--   look.alcoves = { { x, z, f, w, h, d?, sill?, open?, dark? } }, alcoveTex = <rec>
--       CARVED ALCOVES cut into a wall (f = the way the alcove opens, deg, 0 = +z): two jambs, a lintel, a dark back,
--       a sill (pair a `glows` entry or a prop with it for a lamp / an offering); the sculpted rock stays flat behind
--       them (LightCave.flats reads them).
--   look.rubble = { { x, z, r, n, s? } }, rubbleTex = <rec>   -- clustered fallen stones (at wall feet, corners)
--   look.basins = { { water = <obstacle id>, w = u?, h = u?, inner = u? } }, basinTex = <rec>
--       a CUT-STONE BASIN round a pool: a coping ring standing `h` over the ground with its inner face going down
--       under the waterline, so the water sits sunk below the rim and above the bed (pair it with a relief hollow,
--       not a `shore`, for that pool).
--   look.roots = { { pts, r0, r1?, sink?, lift? } }, rootTex = <rec>   -- SURFACE ROOTS: tapered tubes half sunk in the floor
--   look.steps = { { pts, every?, size?, h?, wide? } }, stepTex = <rec> -- STEPPING STONES along a path
--   look.wells = { { x, z, r, y?, depth?, when = "<+ flag>"? } }, wellTex = <rec> -- an opened shaft with a spiral stair
--   look.walls = { { x0, z0, x1, z1, h } }, wallTex = <rec>          -- low cut-stone screens inside a hall
-- Pure helpers are exported for the tests.

local M = {}
M.stats = { builds = 0, flags = 0, cracked = 0, missing = 0, ring = 0, alcoves = 0, rubble = 0, basins = 0, plinths = 0, verts = 0 }
local sin, cos, sqrt, floor, min, max, abs, pi = math.sin, math.cos, math.sqrt, math.floor, math.min, math.max, math.abs, math.pi

local function hash(i, j, s)
  local n = sin(i * 127.1 + j * 311.7 + (s or 0) * 74.7) * 43758.5453
  return n - floor(n)
end
M.hash = hash

local function put(v, p, u, vv, c, n)
  v[#v + 1] = p[1]; v[#v + 1] = p[2]; v[#v + 1] = p[3]; v[#v + 1] = u; v[#v + 1] = vv
  v[#v + 1] = c[1]; v[#v + 1] = c[2]; v[#v + 1] = c[3]; v[#v + 1] = c[4] or 255
  v[#v + 1] = n[1]; v[#v + 1] = n[2]; v[#v + 1] = n[3]
end
local function nrm(a, b, c)
  local ax, ay, az = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  local bx, by, bz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
  local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
  local l = sqrt(nx * nx + ny * ny + nz * nz)
  if l < 1e-9 then return { 0, 1, 0 } end
  return { nx / l, ny / l, nz / l }
end
-- a quad a b c d (counter-clockwise seen from outside), uv = { u0, v0, u1, v1 } in atlas units, normal toward `want`
local function quad(v, a, b, c, d, uv, col, want)
  local n = nrm(a, b, c)
  if want and n[1] * want[1] + n[2] * want[2] + n[3] * want[3] < 0 then n = { -n[1], -n[2], -n[3] } end
  local u0, v0, u1, v1 = uv[1], uv[2], uv[3], uv[4]
  put(v, a, u0, v0, col, n); put(v, b, u1, v0, col, n); put(v, c, u1, v1, col, n)
  put(v, a, u0, v0, col, n); put(v, c, u1, v1, col, n); put(v, d, u0, v1, col, n)
end
M.quad = quad
local function shade(c, k) return { min(255, floor(c[1] * k)), min(255, floor(c[2] * k)), min(255, floor(c[3] * k)), 255 } end
-- a sub-rectangle of an atlas rect: fractions fu0..fu1, fv0..fv1
local function sub(rect, fu0, fv0, fu1, fv1)
  return { rect[1] + (rect[2] - rect[1]) * fu0, rect[4] - (rect[4] - rect[3]) * fv0, rect[1] + (rect[2] - rect[1]) * fu1, rect[4] - (rect[4] - rect[3]) * fv1 }
end
M.sub = sub

-- a slab: the top's four corners (each { x, y, z }) and a depth down to `y0`; returns nothing (appends)
local function slab(v, top, y0, rect, col, sideK, seed)
  local up = { 0, 1, 0 }
  local cell = M._cell or 0.5
  local cells = max(1, floor(1 / cell + 1e-6))
  local fu, fv = floor(hash(seed, 1, 3) * cells) * cell, floor(hash(seed, 2, 3) * cells) * cell
  if cells == 1 then fu, fv = hash(seed, 1, 3) * (1 - cell), hash(seed, 2, 3) * (1 - cell) end
  quad(v, top[1], top[2], top[3], top[4], sub(rect, fu, fv, fu + cell, fv + cell), col, up)
  local sc = shade(col, sideK or 0.62)
  for i = 1, 4 do
    local a, b = top[i], top[i % 4 + 1]
    local mx, mz = (a[1] + b[1]) / 2, (a[3] + b[3]) / 2
    local cx = (top[1][1] + top[2][1] + top[3][1] + top[4][1]) / 4
    local cz = (top[1][3] + top[2][3] + top[3][3] + top[4][3]) / 4
    quad(v, a, b, { b[1], y0, b[3] }, { a[1], y0, a[3] }, sub(rect, fu, fv, fu + 0.5, fv + 0.08), sc, { mx - cx, 0, mz - cz })
  end
end
M.slab = slab

-- ---- the flagstones (pure layout: the tests read it) ----------------------------------------------------------------
-- returns { { x0, z0, x1, z1, h, tx, tz, crack = 0|1|2, k } } (tilt tx / tz = height change per unit across the flag)
function M.flagLayout(fl)
  local out = {}
  local size, gap = fl.size or 16, fl.gap or 1.2
  local seed = fl.seed or 3
  local row = 0
  local z = fl.z0
  while z < fl.z1 - 2 do
    row = row + 1
    local dz = size * (0.8 + 0.4 * hash(row, 0, seed))
    local z1 = min(fl.z1, z + dz)
    local x = fl.x0 - size * hash(row, 9, seed) -- (each row starts offset: a running bond)
    local col = 0
    while x < fl.x1 - 2 do
      col = col + 1
      local dx = size * (0.7 + 0.7 * hash(row, col, seed))
      local x0c, x1c = max(fl.x0, x), min(fl.x1, x + dx)
      if x1c - x0c > 3 then
        local cx, cz = (x0c + x1c) / 2, (z + z1) / 2
        local bare = false
        for _, k in ipairs(fl.keep or {}) do
          local ddx, ddz = cx - k[1], cz - k[2]
          if ddx * ddx + ddz * ddz < (k[3] + size * 0.5) ^ 2 then bare = true break end
        end
        local an = fl.annulus
        if an and not bare then
          local ddx, ddz = cx - an[1], cz - an[2]
          if abs(sqrt(ddx * ddx + ddz * ddz) - an[3]) < an[4] / 2 + size * 0.35 then bare = true end
        end
        local mis = hash(row, col, seed + 11) < (fl.missing or 0.06)
        if not bare and not mis then
          local h = (fl.h or 0.6) * (0.5 + hash(row, col, seed + 5))
          local t = fl.tilt or 0.04
          local tx, tz = (hash(row, col, seed + 7) - 0.5) * 2 * t, (hash(row, col, seed + 8) - 0.5) * 2 * t
          local cr = 0
          if hash(row, col, seed + 13) < (fl.crack or 0.2) then cr = hash(row, col, seed + 14) < 0.5 and 1 or 2 end
          out[#out + 1] = { x0c + gap / 2, z + gap / 2, x1c - gap / 2, z1 - gap / 2, h, tx, tz, crack = cr, k = 0.82 + 0.3 * hash(row, col, seed + 2) }
        elseif mis then M.stats.missing = M.stats.missing + 1 end
      end
      x = x + dx
    end
    z = z1
  end
  return out
end

local function flagVerts(v, fl, rect, g, tint)
  local L = M.flagLayout(fl)
  local nb = 0
  for i, q in ipairs(L) do
    local x0, z0, x1, z1, h, tx, tz = q[1], q[2], q[3], q[4], q[5], q[6], q[7]
    local cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    -- darker toward the room's edges (the walls' shade)
    local ex = min(cx - fl.x0, fl.x1 - cx, cz - fl.z0, fl.z1 - cz)
    local ao = 0.6 + 0.4 * min(1, max(0, ex / 50))
    local col = shade(tint, q.k * ao)
    -- some flags greened by moss creeping in from the walls / the gaps
    local mz = fl.moss and hash(i, 21, 5) < (fl.moss + (1 - ao) * 0.8) and fl.mossTint
    if mz then col = { floor(col[1] * mz[1] / 255), floor(col[2] * mz[2] / 255), floor(col[3] * mz[3] / 255), 255 } end
    local base = g(cx, cz)
    local function y(x, z) return base + h + (x - cx) * tx + (z - cz) * tz end
    local function pt(x, z) return { x, y(x, z), z } end
    local yb = base - 1.5
    local function piece(ax0, az0, ax1, az1, s)
      slab(v, { pt(ax0, az1), pt(ax1, az1), pt(ax1, az0), pt(ax0, az0) }, yb, rect, col, 0.55, i * 7 + s)
    end
    if q.crack == 1 and x1 - x0 > 8 then
      local m = x0 + (x1 - x0) * (0.35 + 0.3 * hash(i, 3, 5))
      piece(x0, z0, m - 0.5, z1, 1); piece(m + 0.5, z0, x1, z1, 2)
      M.stats.cracked = M.stats.cracked + 1
    elseif q.crack == 2 and z1 - z0 > 8 then
      local m = z0 + (z1 - z0) * (0.35 + 0.3 * hash(i, 4, 5))
      piece(x0, z0, x1, m - 0.5, 1); piece(x0, m + 0.5, x1, z1, 2)
      M.stats.cracked = M.stats.cracked + 1
    else piece(x0, z0, x1, z1, 0) end
    nb = nb + 1
  end
  M.stats.flags = M.stats.flags + nb
  return nb
end

-- ---- the carved ring --------------------------------------------------------------------------------------------------
local function inGap(a, gaps)
  local d = math.deg(a) % 360
  for _, gp in ipairs(gaps or {}) do
    local a0, a1 = gp[1] % 360, gp[2] % 360
    if a0 <= a1 then if d >= a0 and d <= a1 then return true end
    elseif d >= a0 or d <= a1 then return true end
  end
  return false
end
M.inGap = inGap
local function ringVerts(v, rg, rect, kerbRect, g, tint)
  local cx, cz, r, w = rg.x or 0, rg.z or 0, rg.r or 80, rg.w or 10
  local n = rg.n or max(24, floor(2 * pi * r / 9))
  local h = rg.h or 0.7
  local cnt = 0
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * pi + 0.004, (i + 1) / n * 2 * pi - 0.004
    if not inGap((a0 + a1) / 2, rg.gaps) then
      local function P(rr, a, dy) local x, z = cx + cos(a) * rr, cz + sin(a) * rr; return { x, g(x, z) + dy, z } end
      local hh = h * (0.8 + 0.4 * hash(i, 1, 41))
      local col = shade(tint, 0.9 + 0.2 * hash(i, 2, 41))
      -- the band's fitted stone
      slab(v, { P(r - w / 2 + 1.2, a0, hh), P(r - w / 2 + 1.2, a1, hh), P(r + w / 2 - 1.2, a1, hh), P(r + w / 2 - 1.2, a0, hh) }, g(cx + cos(a0) * r, cz + sin(a0) * r) - 1.5, rect, col, 0.6, i)
      -- the kerbs (a touch higher, darker)
      local kc = shade(tint, 0.7)
      for _, e in ipairs({ { r - w / 2, r - w / 2 + 1.2 }, { r + w / 2 - 1.2, r + w / 2 } }) do
        slab(v, { P(e[1], a0, hh + 0.6), P(e[1], a1, hh + 0.6), P(e[2], a1, hh + 0.6), P(e[2], a0, hh + 0.6) }, g(cx + cos(a0) * r, cz + sin(a0) * r) - 1.5, kerbRect or rect, kc, 0.5, i + 500)
      end
      cnt = cnt + 1
    end
  end
  M.stats.ring = M.stats.ring + cnt
  return cnt
end

-- round worn plinths (a short drum and a chamfer)
local function plinthVerts(v, p, rect, g, tint)
  local n = 14
  local r, h = p.r or p[3] or 10, p.h or 1.2
  local cx, cz = p.x or p[1], p.z or p[2]
  local y0 = g(cx, cz)
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
    local function P(rr, a, y) return { cx + cos(a) * rr, y, cz + sin(a) * rr } end
    local col = shade(tint, 0.85 + 0.15 * hash(i, 3, 7))
    quad(v, P(r, a0, y0 + h), P(r, a1, y0 + h), P(r, a1, y0 - 1.5), P(r, a0, y0 - 1.5), sub(rect, i / n, 0, (i + 1) / n, 0.15), shade(col, 0.6), { cos((a0 + a1) / 2), 0, sin((a0 + a1) / 2) })
    quad(v, P(r, a0, y0 + h), P(r * 0.82, a0, y0 + h + 0.8), P(r * 0.82, a1, y0 + h + 0.8), P(r, a1, y0 + h), sub(rect, i / n, 0.15, (i + 1) / n, 0.3), shade(col, 0.8), { cos((a0 + a1) / 2), 1, sin((a0 + a1) / 2) })
    -- the top (a fan to the middle)
    local m = { cx, y0 + h + 0.8, cz }
    local A, B = P(r * 0.82, a0, y0 + h + 0.8), P(r * 0.82, a1, y0 + h + 0.8)
    local up = { 0, 1, 0 }
    put(v, m, (rect[1] + rect[2]) / 2, (rect[3] + rect[4]) / 2, col, up)
    put(v, A, rect[1] + (rect[2] - rect[1]) * (0.5 + 0.5 * cos(a0)), rect[3] + (rect[4] - rect[3]) * (0.5 + 0.5 * sin(a0)), col, up)
    put(v, B, rect[1] + (rect[2] - rect[1]) * (0.5 + 0.5 * cos(a1)), rect[3] + (rect[4] - rect[3]) * (0.5 + 0.5 * sin(a1)), col, up)
  end
  M.stats.plinths = M.stats.plinths + 1
end

-- ---- alcoves -----------------------------------------------------------------------------------------------------------
-- local frame: forward (out of the wall, into the room) = (sin f, cos f); right = (cos f, -sin f)
function M.alcoveFrame(a)
  local f = math.rad(a.f or 0)
  return sin(f), cos(f), cos(f), -sin(f)
end
local function box(v, o, fx, fz, rx, rz, x0, x1, y0, y1, d0, d1, rect, col)
  -- a box in the alcove frame: right x0..x1, up y0..y1, forward d0..d1 (o = the wall point)
  local function P(r, y, d) return { o[1] + rx * r + fx * d, y, o[3] + rz * r + fz * d } end
  local faces = {
    { P(x0, y1, d1), P(x1, y1, d1), P(x1, y0, d1), P(x0, y0, d1), { fx, 0, fz }, 1.0 },  -- front
    { P(x0, y1, d0), P(x1, y1, d0), P(x1, y1, d1), P(x0, y1, d1), { 0, 1, 0 }, 1.08 },   -- top
    { P(x0, y0, d1), P(x1, y0, d1), P(x1, y0, d0), P(x0, y0, d0), { 0, -1, 0 }, 0.5 },   -- bottom
    { P(x0, y1, d0), P(x0, y1, d1), P(x0, y0, d1), P(x0, y0, d0), { -rx, 0, -rz }, 0.75 }, -- left
    { P(x1, y1, d1), P(x1, y1, d0), P(x1, y0, d0), P(x1, y0, d1), { rx, 0, rz }, 0.75 },   -- right
  }
  for i, q in ipairs(faces) do
    quad(v, q[1], q[2], q[3], q[4], sub(rect, 0.1 * i, 0, 0.1 * i + 0.4, 0.5), shade(col, q[6]), q[5])
  end
end
M._box = box
local function alcoveVerts(v, a, rect, g, tint)
  local fx, fz, rx, rz = M.alcoveFrame(a)
  local w, h, d = a.w or 18, a.h or 26, a.d or 6
  local y0 = (a.y or g(a.x, a.z)) + (a.sill or 6)
  local o = { a.x, 0, a.z }
  local col = shade(tint, 0.95)
  local jw = 3.2
  -- the dark back (the recess)
  if not a.open then box(v, o, fx, fz, rx, rz, -w / 2, w / 2, y0, y0 + h, -1.0, 0.2, rect, shade(tint, a.dark or 0.22)) end -- (open = an arch: no back)
  -- the jambs (cut stone, standing proud of the rock)
  box(v, o, fx, fz, rx, rz, -w / 2 - jw, -w / 2, y0 - (a.sill or 6) - 1, y0 + h, -1, d, rect, col)
  box(v, o, fx, fz, rx, rz, w / 2, w / 2 + jw, y0 - (a.sill or 6) - 1, y0 + h, -1, d, rect, col)
  -- the lintel (a stepped head) and the sill
  box(v, o, fx, fz, rx, rz, -w / 2 - jw - 1.5, w / 2 + jw + 1.5, y0 + h, y0 + h + 4, -1, d + 1, rect, shade(tint, 1.05))
  box(v, o, fx, fz, rx, rz, -w / 2 - jw + 0.5, w / 2 + jw - 0.5, y0 + h + 4, y0 + h + 6, -1, d - 1, rect, shade(tint, 0.9))
  box(v, o, fx, fz, rx, rz, -w / 2, w / 2, y0 - 1.4, y0, -1, d + 0.8, rect, shade(tint, 1.0))
  M.stats.alcoves = M.stats.alcoves + 1
end

-- ---- rubble (clustered fallen stones) ------------------------------------------------------------------------------
function M.rubbleLayout(rb, ci)
  local out = {}
  local n = rb.n or rb[4] or 6
  local R = rb.r or rb[3] or 14
  local s = rb.s or 3.5
  for i = 1, n do
    local a = hash(i, ci, 17) * 2 * pi
    local d = R * sqrt(hash(i, ci, 19))
    local sz = s * (0.45 + 0.9 * hash(i, ci, 23)) * (1.25 - 0.5 * d / R)
    out[#out + 1] = { (rb.x or rb[1]) + cos(a) * d, (rb.z or rb[2]) + sin(a) * d, sz, sz * (0.55 + 0.5 * hash(i, ci, 29)) }
  end
  return out
end

-- ---- basins ----------------------------------------------------------------------------------------------------------
local function basinVerts(v, w, b, rect, g, tint)
  local r = w.r
  local wid = b.w or 5
  local h = b.h or 1.4
  local inner = b.inner or 4      -- how far the inner face goes down under the waterline
  local wy = w.y or 0
  local n = b.n or max(18, floor(2 * pi * r / 7))
  local up = { 0, 1, 0 }
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * pi + 0.01, (i + 1) / n * 2 * pi - 0.01
    local am = (a0 + a1) / 2
    local hh = h * (0.85 + 0.3 * hash(i, 1, 61))
    local r0, r1 = r - 1.5, r - 1.5 + wid
    local function P(rr, a, y) return { w.x + cos(a) * rr, y, w.z + sin(a) * rr } end
    local gx, gz = w.x + cos(am) * (r1 + 1), w.z + sin(am) * (r1 + 1)
    local top = max(wy + hh, g(gx, gz) + hh * 0.7)
    local col = shade(tint, 0.85 + 0.25 * hash(i, 2, 61))
    quad(v, P(r0, a0, top), P(r0, a1, top), P(r1, a1, top), P(r1, a0, top), sub(rect, hash(i, 3, 61) * 0.5, 0, hash(i, 3, 61) * 0.5 + 0.5, 0.3), col, up)
    -- the inner face, down under the water (the waterline wets it)
    quad(v, P(r0, a1, top), P(r0, a0, top), P(r0, a0, wy - inner), P(r0, a1, wy - inner), sub(rect, 0, 0.3, 0.5, 0.6), shade(col, 0.55), { -cos(am), 0, -sin(am) })
    -- the outer face, down into the ground
    quad(v, P(r1, a0, top), P(r1, a1, top), P(r1, a1, g(gx, gz) - 2), P(r1, a0, g(gx, gz) - 2), sub(rect, 0.5, 0.3, 1, 0.6), shade(col, 0.7), { cos(am), 0, sin(am) })
    -- the joint face between stones (a thin dark side)
    quad(v, P(r0, a0, top), P(r1, a0, top), P(r1, a0, wy - inner), P(r0, a0, wy - inner), sub(rect, 0, 0.6, 0.2, 0.7), shade(col, 0.45), { sin(a0), 0, -cos(a0) })
  end
  M.stats.basins = M.stats.basins + 1
end

-- ---- surface roots (tapered tubes along a polyline, half sunk in the floor) -----------------------------------------
-- rt = { pts = { { x, z } }, r0 = u, r1 = u?, sink = 0..1? (how much of the girth is under the ground), lift = u? }
function M.rootPath(rt)
  local out = {}
  local pts = rt.pts or {}
  local L = 0
  for i = 1, #pts - 1 do local dx, dz = pts[i + 1][1] - pts[i][1], pts[i + 1][2] - pts[i][2]; L = L + sqrt(dx * dx + dz * dz) end
  local n = max(2, floor(L / 5))
  local s, seg, acc = 0, 1, 0
  for i = 0, n do
    local want = L * i / n
    while seg < #pts - 1 do
      local dx, dz = pts[seg + 1][1] - pts[seg][1], pts[seg + 1][2] - pts[seg][2]
      local l = sqrt(dx * dx + dz * dz)
      if acc + l >= want then break end
      acc = acc + l; seg = seg + 1
    end
    local a, b = pts[seg], pts[min(#pts, seg + 1)]
    local dx, dz = b[1] - a[1], b[2] - a[2]
    local l = max(1e-6, sqrt(dx * dx + dz * dz))
    local t = min(1, max(0, (want - acc) / l))
    local wob = (hash(i, 3, rt.seed or 1) - 0.5) * 1.6
    out[#out + 1] = { a[1] + dx * t - dz / l * wob, a[2] + dz * t + dx / l * wob, i / n, dx / l, dz / l }
    s = want
  end
  return out, L
end
local function rootVerts(v, rt, rect, g, tint)
  local P = M.rootPath(rt)
  local N = 7
  local r0, r1 = rt.r0 or 4, rt.r1 or 1.2
  local sink = rt.sink or 0.45
  local ring = {}
  for i, p in ipairs(P) do
    local r = r0 + (r1 - r0) * p[3] ^ 0.8
    local cy = g(p[1], p[2]) + r * (1 - 2 * sink) + (rt.lift or 0) * sin(p[3] * pi)
    local sx, sz = -p[5], p[4] -- the side (perpendicular in the ground plane)
    ring[i] = {}
    for k = 0, N do
      local a = k / N * 2 * pi
      ring[i][k] = { p[1] + sx * cos(a) * r, cy + sin(a) * r, p[2] + sz * cos(a) * r, cos(a) * sx, sin(a), cos(a) * sz }
    end
  end
  for i = 1, #ring - 1 do
    for k = 0, N - 1 do
      local A, B, C, D = ring[i][k], ring[i][k + 1], ring[i + 1][k + 1], ring[i + 1][k]
      local m = 0.55 + 0.45 * max(0, (A[5] + 1) / 2) -- darker underneath
      local col = shade(tint, m)
      local u0, u1 = rect[1] + (rect[2] - rect[1]) * (k / N), rect[1] + (rect[2] - rect[1]) * ((k + 1) / N)
      local v0, v1 = rect[3] + (rect[4] - rect[3]) * ((i % 4) / 4), rect[3] + (rect[4] - rect[3]) * ((i % 4 + 1) / 4)
      local n = { A[4], A[5], A[6] }
      put(v, A, u0, v0, col, n); put(v, B, u1, v0, col, n); put(v, C, u1, v1, col, n)
      put(v, A, u0, v0, col, n); put(v, C, u1, v1, col, n); put(v, D, u0, v1, col, n)
    end
  end
  M.stats.roots = (M.stats.roots or 0) + 1
end

-- ---- stepping stones along a path ---------------------------------------------------------------------------------
-- st = { pts = { { x, z } }, every = u?, size = u?, h = u?, wide = u? }  (irregular slabs, alternating either side)
function M.stepLayout(st)
  local out = {}
  local P = M.rootPath({ pts = st.pts, seed = st.seed or 5 })
  local every = st.every or 13
  local acc, last = 0, nil
  for i, p in ipairs(P) do
    if last then local dx, dz = p[1] - last[1], p[2] - last[2]; acc = acc + sqrt(dx * dx + dz * dz) end
    last = p
    if i == 1 or acc >= every then
      acc = 0
      local k = #out + 1
      local side = (k % 2 == 0 and 1 or -1) * (st.wide or 4) * hash(k, 1, 7)
      local sz = (st.size or 8) * (0.8 + 0.4 * hash(k, 2, 7))
      out[#out + 1] = { p[1] - p[5] * side, p[2] + p[4] * side, sz, hash(k, 3, 7) * pi }
    end
  end
  return out
end
local function stepVerts(v, st, rect, g, tint)
  for k, q in ipairs(M.stepLayout(st)) do
    local n = 7
    local top = {}
    local cy = g(q[1], q[2]) + (st.h or 0.6)
    local pts = {}
    for i = 0, n - 1 do
      local a = q[4] + i / n * 2 * pi
      local rr = q[3] * 0.5 * (0.75 + 0.35 * hash(k, i, 9))
      pts[#pts + 1] = { q[1] + cos(a) * rr, cy + (hash(k, i, 11) - 0.5) * 0.4, q[2] + sin(a) * rr * 0.85 }
    end
    local col = shade(tint, 0.8 + 0.3 * hash(k, 4, 9))
    local up = { 0, 1, 0 }
    local mid = { q[1], cy + 0.1, q[2] }
    for i = 1, n do
      local A, B = pts[i], pts[i % n + 1]
      put(v, mid, (rect[1] + rect[2]) / 2, (rect[3] + rect[4]) / 2, col, up)
      put(v, A, rect[1] + (rect[2] - rect[1]) * (0.5 + 0.45 * (A[1] - q[1]) / q[3]), rect[3] + (rect[4] - rect[3]) * (0.5 + 0.45 * (A[3] - q[2]) / q[3]), col, up)
      put(v, B, rect[1] + (rect[2] - rect[1]) * (0.5 + 0.45 * (B[1] - q[1]) / q[3]), rect[3] + (rect[4] - rect[3]) * (0.5 + 0.45 * (B[3] - q[2]) / q[3]), col, up)
      quad(v, A, B, { B[1], cy - 2, B[3] }, { A[1], cy - 2, A[3] }, sub(rect, 0, 0, 0.3, 0.1), shade(col, 0.55), { (A[1] + B[1]) / 2 - q[1], 0, (A[3] + B[3]) / 2 - q[2] })
    end
  end
  M.stats.steps = (M.stats.steps or 0) + 1
end

-- ---- low cut-stone walls (screens inside a hall) ------------------------------------------------------------------
-- w = { x0, z0, x1, z1, h } : laid courses of block, a coping on top, the top edge weathered
local function wallVerts(v, w, rect, g, tint)
  local x0, z0, x1, z1, h = w[1], w[2], w[3], w[4], w[5] or 12
  local along = (x1 - x0) >= (z1 - z0)
  local L = along and (x1 - x0) or (z1 - z0)
  local n = max(1, floor(L / 10))
  for i = 0, n - 1 do
    local t0, t1 = i / n, (i + 1) / n
    local bx0, bx1, bz0, bz1
    if along then bx0, bx1, bz0, bz1 = x0 + (x1 - x0) * t0, x0 + (x1 - x0) * t1, z0, z1
    else bx0, bx1, bz0, bz1 = x0, x1, z0 + (z1 - z0) * t0, z0 + (z1 - z0) * t1 end
    local cx, cz = (bx0 + bx1) / 2, (bz0 + bz1) / 2
    local y0 = g(cx, cz) - 1.5
    local top = y0 + 1.5 + h * (0.9 + 0.14 * hash(i, 1, 81))
    local col = shade(tint, 0.82 + 0.25 * hash(i, 2, 81))
    local o = { cx, 0, cz }
    local fx, fz, rx, rz = 0, 1, 1, 0
    local hw, hd = (bx1 - bx0) / 2 - 0.15, (bz1 - bz0) / 2
    if not along then fx, fz, rx, rz = 1, 0, 0, -1; hw, hd = (bz1 - bz0) / 2 - 0.15, (bx1 - bx0) / 2 end
    -- reuse the alcove frame box: right -hw..hw, up y0..top, forward -hd..hd
    local B = M._box
    B(v, o, fx, fz, rx, rz, -hw, hw, y0, top, -hd, hd, rect, col)
    -- the coping (a touch wider, paler)
    B(v, o, fx, fz, rx, rz, -hw - 0.2, hw + 0.2, top, top + 1.4, -hd - 0.8, hd + 0.8, rect, shade(tint, 1.08))
  end
  M.stats.walls = (M.stats.walls or 0) + 1
end
-- ---- a well / shaft opening (E9: the sun-dais's drum opened) --------------------------------------------------------
-- w = { x, z, r, y?, when = "<+ flag>"? } - built only when the flag is set at the room's load. Drawn ON the ground (it
-- cannot cut the floor under it): a cut-stone COPING ring standing 1.8 u, a black mouth just over the floor inside it,
-- and the first turns of a spiral stair stepping down into it (wedges darkening round the turn: the eye reads depth)
local function wellVerts(v, w, rect, g, tint)
  local n = 24
  local r, y = w.r or 7, w.y or g(w.x, w.z)
  local ch = w.rim or 1.8
  local up = { 0, 1, 0 }
  local function P(rr, a, yy) return { w.x + cos(a) * rr, yy, w.z + sin(a) * rr } end
  for i = 0, n - 1 do
    local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
    local am = (a0 + a1) / 2
    local col = shade(tint, 0.9 + 0.2 * hash(i, 1, 91))
    -- the coping: outer face, top, inner face (dark)
    quad(v, P(r + 2.4, a0, y + ch), P(r + 2.4, a1, y + ch), P(r + 2.4, a1, y - 0.5), P(r + 2.4, a0, y - 0.5), sub(rect, i / n, 0, (i + 1) / n, 0.15), shade(col, 0.7), { cos(am), 0, sin(am) })
    quad(v, P(r, a0, y + ch), P(r, a1, y + ch), P(r + 2.4, a1, y + ch), P(r + 2.4, a0, y + ch), sub(rect, i / n, 0.15, (i + 1) / n, 0.3), col, up)
    quad(v, P(r, a1, y + ch), P(r, a0, y + ch), P(r, a0, y + 0.06), P(r, a1, y + 0.06), sub(rect, i / n, 0.3, (i + 1) / n, 0.45), shade(col, 0.35), { -cos(am), 0, -sin(am) })
    -- the black mouth
    local c = { 3, 3, 5, 255 }
    put(v, { w.x, y + 0.05, w.z }, rect[1], rect[3], c, up)
    put(v, P(r, a0, y + 0.05), rect[1], rect[3], c, up)
    put(v, P(r, a1, y + 0.05), rect[1], rect[3], c, up)
  end
  -- the spiral's first turn: wedges from the rim inward, each lower-lit than the last, the top one at the coping
  local steps = 10
  for k = 0, steps - 1 do
    local a0 = (w.a or 0) + k / steps * 1.6 * pi
    local a1 = a0 + 1.6 * pi / steps * 0.92
    local yy = y + ch - 0.3 - k * (ch - 0.2) / steps
    local m = max(0.06, 0.95 * (1 - k / steps) ^ 1.6)
    local col = shade(tint, m)
    quad(v, P(r, a0, yy), P(r, a1, yy), P(r * 0.42, a1, yy), P(r * 0.42, a0, yy), sub(rect, 0.3, 0.3, 0.6, 0.6), col, up)
    quad(v, P(r * 0.42, a0, yy), P(r, a0, yy), P(r, a0, yy - 0.6), P(r * 0.42, a0, yy - 0.6), sub(rect, 0.3, 0.6, 0.6, 0.66), shade(col, 0.6), { sin(a0), 0, -cos(a0) })
  end
  M.stats.wells = (M.stats.wells or 0) + 1
end
local function flagOn(name)
  if not name then return true end
  local ok, on = pcall(function()
    local LF = package.loaded["src.colosseum.plus.light.LightField"]
    local st = LF and LF.session and LF.session.store
    return st and st:flag(name)
  end)
  return ok and on and true or false
end
M.flagOn = flagOn

-- ---- the room hook (called from LightCave.extend) ----------------------------------------------------------------------
function M.wants(look)
  return type(look) == "table" and (look.flags or look.ring or look.alcoves or look.rubble or look.basins or look.plinths or look.roots or look.steps or look.wells or look.walls) ~= nil
end

function M.extend(f, def, parts, look, g, res, wallS)
  if not M.wants(look) then return parts end
  local LL = require("src.colosseum.plus.legends.LegendLook")
  local function add(v, S, name) if #v > 0 then parts[#parts + 1] = { verts = v, tex = S.tex, surface = name }; M.stats.verts = M.stats.verts + #v / 12 end end
  if look.flags then
    -- one field, or a list of fields (look.flags = { { x0 = ... }, { x0 = ... } })
    local list = look.flags.x0 and { look.flags } or look.flags
    for _, fl in ipairs(list) do
      local S = res(fl.tex, wallS)
      if S then local v = {}; M._cell = fl.cell; flagVerts(v, fl, S.rect, g, fl.tint or { 236, 232, 220 }); M._cell = nil; add(v, S, "light_flags") end
    end
  end
  if look.ring then
    local S = res(look.ring.tex, wallS)
    local K = res(look.ring.kerb, S)
    if S then local v = {}; ringVerts(v, look.ring, S.rect, K and K.rect, g, look.ring.tint or { 240, 236, 222 }); add(v, S, "light_ring") end
  end
  if look.plinths then
    local S = res(look.plinthTex, wallS)
    if S then local v = {}; for _, p in ipairs(look.plinths) do plinthVerts(v, p, S.rect, g, { 226, 222, 208 }) end; add(v, S, "light_plinth") end
  end
  if look.alcoves then
    local S = res(look.alcoveTex, wallS)
    if S then local v = {}; for _, a in ipairs(look.alcoves) do alcoveVerts(v, a, S.rect, g, a.tint or { 214, 206, 188 }) end; add(v, S, "light_alcove") end
  end
  if look.rubble then
    local S = res(look.rubbleTex, wallS)
    if S then
      local v = {}
      for ci, rb in ipairs(look.rubble) do
        for k, q in ipairs(M.rubbleLayout(rb, ci)) do
          for _, x in ipairs(LL.rockMesh({ q[1], q[2], q[3], q[4], y = g(q[1], q[2]) - 0.6 }, S.rect, ci * 50 + k)) do v[#v + 1] = x end
          M.stats.rubble = M.stats.rubble + 1
        end
      end
      add(v, S, "light_rubble")
    end
  end
  if look.basins then
    local S = res(look.basinTex, wallS)
    local room = f and f.rec and f.rec.plusRoom
    if S and room then
      local v = {}
      for _, b in ipairs(look.basins) do
        for _, o in ipairs(room.obstacles or {}) do if o.id == b.water and o.r then basinVerts(v, o, b, S.rect, g, { 214, 210, 196 }) end end
      end
      add(v, S, "light_basin")
    end
  end
  if look.roots then
    local S = res(look.rootTex, wallS)
    if S then local v = {}; for _, rt in ipairs(look.roots) do rootVerts(v, rt, S.rect, g, rt.tint or { 200, 190, 170 }) end; add(v, S, "light_roots") end
  end
  if look.steps then
    local S = res(look.stepTex, wallS)
    if S then local v = {}; for _, st in ipairs(look.steps) do stepVerts(v, st, S.rect, g, st.tint or { 220, 218, 204 }) end; add(v, S, "light_steps") end
  end
  if look.walls then
    local S = res(look.wallTex, wallS)
    if S then local v = {}; for _, w in ipairs(look.walls) do wallVerts(v, w, S.rect, g, w.tint or { 214, 210, 200 }) end; add(v, S, "light_walls") end
  end
  if look.wells then
    local S = res(look.wellTex, wallS)
    if S then
      local v = {}
      for _, w in ipairs(look.wells) do if flagOn(w.when) then wellVerts(v, w, S.rect, g, { 200, 196, 184 }) end end
      add(v, S, "light_well")
    end
  end
  M.stats.builds = M.stats.builds + 1
  return parts
end

-- the flat spots of the sculpted rock behind the alcoves (LightCave.flats adds these)
function M.flats(look)
  local out = {}
  for _, a in ipairs(type(look) == "table" and look.alcoves or {}) do
    out[#out + 1] = { x = a.x, y = (a.sill or 6) + (a.h or 26) / 2, z = a.z, r = ((a.w or 18) / 2 + 6) * 1.3 }
  end
  return out
end

return M
