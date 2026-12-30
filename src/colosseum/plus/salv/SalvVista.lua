-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CPLUS-SALVAGE-3C (cpsalv3c). USER 2026-12-27 (verbatim): "Keep skyfall camp make it more like a mountain your
-- climbing I guess" + "Skyfall needs a lot more polish as well no low poly models".
-- THE VIEW DOWN OVER ORRE from SKYFALL's mountain (rooms plus:salv_climb and plus:salv_camp): past the room's sides the
-- MOUNTAIN'S FLANK falls away (a smooth heightfield skirt: steep under the rim, easing out to the plain, wind-cut ridges and
-- gullies, sandstone strata by height, sand drifted into the hollows), and far below lies ORRE's DESERT (a wide dune field
-- with rock pans and the scorched, glass-glinting bowl where THE AERIE came down) with MESAS out on the plain (stepped,
-- strata-banded, flat tops) and a far ring of ridges, all under a warm distance haze that meets the room's sky colour.
-- Drawn with the cutscenes' lit shader (intro/CpiGfx, as plus/salv/SalvAerie) from hm/HmGround's draw3d hook, smooth
-- normals throughout. Phone (low preset): the same view at a coarser grid (fewer rows / mesa sides), still on.
-- Room data: salvVista = { x0, x1, z0, z1 (the room's box), rim (the flank's top at the box edge), drop (the plain's height),
--   sides = { "w", "e", "s", "n" }, seed, fogCol?, fogDen?, wreck = { x, z, r }? }.
-- Original geometry from code; nothing from any disc. -- cpsalv3c

local M = {}
local sin, cos, pi, rad, sqrt, max, min, floor, abs, exp = math.sin, math.cos, math.pi, math.rad, math.sqrt, math.max, math.min, math.floor, math.abs, math.exp
M.stats = { builds = 0, draws = 0, verts = 0, err = nil, low = nil }
M.state = nil
M.SUN = { 0.22, -0.92, 0.32 }
M.OUT = 900          -- u the flank runs out from the room's edge
M.PLAIN = 3600       -- the plain's half size round the room's centre (the field's far plane is 4000)

local function lowGfx()
  if M.FORCE_LOW ~= nil then return M.FORCE_LOW end
  local ok, TFX = pcall(require, "src.colosseum.plus.town.TownFx")
  return ok and TFX.lowGfx and TFX.lowGfx() or false
end
local function norm(v) local l = sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3]); if l < 1e-9 then return { 0, 1, 0 } end; return { v[1] / l, v[2] / l, v[3] / l } end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
local function h01(i, j) local x = sin(i * 127.1 + j * 311.7) * 43758.5453; return x - floor(x) end
local function vnoise(x, y)
  local xi, yi = floor(x), floor(y)
  local xf, yf = x - xi, y - yi
  local u, v = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf)
  local a, b, c, d = h01(xi, yi), h01(xi + 1, yi), h01(xi, yi + 1), h01(xi + 1, yi + 1)
  return (a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v) * 2 - 1
end
local function fbm(x, y) return vnoise(x, y) * 0.6 + vnoise(x * 2.1 + 5.3, y * 2.1 + 1.7) * 0.28 + vnoise(x * 4.3 + 9.1, y * 4.3 + 3.3) * 0.12 end
M.vnoise, M.fbm = vnoise, fbm

-- the desert's palette (warm sandstone strata, sand, the scorched bowl)
local STRATA = { { 0.62, 0.42, 0.3 }, { 0.74, 0.54, 0.38 }, { 0.56, 0.38, 0.28 }, { 0.8, 0.62, 0.44 }, { 0.66, 0.46, 0.33 }, { 0.7, 0.5, 0.36 } }
local SANDC, SAND2, PAN, SCORCH, GLASS = { 0.86, 0.7, 0.5 }, { 0.78, 0.62, 0.44 }, { 0.72, 0.6, 0.48 }, { 0.26, 0.2, 0.17 }, { 0.7, 0.86, 0.95 }
local function strata(y, a)
  local b = floor((y + vnoise(a * 0.013, y * 0.02) * 10) / 22)
  return STRATA[(b % #STRATA) + 1]
end
M.strata = strata
local function mix(a, b, t) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t } end

-- (pure) the flank's height d u out from the room's edge (0 at the edge = rim, M.OUT = the plain): steep under the rim, easing
-- out; `along` = the position along the edge (ridges and gullies run down the slope)
function M.flankY(spec, d, along)
  local rim, drop = spec.rim or 0, spec.drop or -520
  local K = 240
  local s = (1 - exp(-d / K)) / (1 - exp(-M.OUT / K))
  local y = rim + (drop - rim) * s
  local w = min(1, d / 120) * (1 - s * 0.6)
  y = y + (fbm(along * 0.006, d * 0.006) * 46 + sin(along * 0.018 + fbm(along * 0.002, 3.1) * 4) * 16) * w
  if d < 2 then y = rim end
  return y
end
-- (pure) the plain's height at (x, z): long dunes, low swells, the wreck's bowl
function M.plainY(spec, x, z)
  local drop = spec.drop or -520
  local y = drop + 12 * sin(x * 0.0035 + 0.8 * sin(z * 0.0021)) + 9 * fbm(x * 0.0016, z * 0.0016) + 4 * sin((x + z) * 0.011)
  local wk = spec.wreck
  if wk then
    local dd = sqrt((x - wk.x) ^ 2 + (z - wk.z) ^ 2) / (wk.r or 260)
    if dd < 1.4 then y = y - 40 * max(0, 1 - dd * dd) + (dd > 0.9 and 10 * (1.4 - dd) or 0) end
  end
  return y
end

-- a smooth grid into geo g: P(i, j) -> { x, y, z, c = colour }; normals from the neighbours, turned up (sky side)
local function grid(g, ni, nj, P)
  local G = {}
  for i = 0, ni do G[i] = {}; for j = 0, nj do G[i][j] = P(i, j) end end
  for i = 0, ni do
    for j = 0, nj do
      local a, b = G[max(0, i - 1)][j], G[min(ni, i + 1)][j]
      local c, d = G[i][max(0, j - 1)], G[i][min(nj, j + 1)]
      local n = norm(cross({ b[1] - a[1], b[2] - a[2], b[3] - a[3] }, { d[1] - c[1], d[2] - c[2], d[3] - c[3] }))
      if n[2] < 0 then n = { -n[1], -n[2], -n[3] } end
      G[i][j].n = n
    end
  end
  local function V(q) g:vert(q, q.n, q.c, q.e or 0) end
  for i = 0, ni - 1 do
    for j = 0, nj - 1 do
      local p00, p10, p11, p01 = G[i][j], G[i + 1][j], G[i + 1][j + 1], G[i][j + 1]
      V(p00); V(p10); V(p11); V(p00); V(p11); V(p01)
    end
  end
end

-- the flank skirt on one side: "w" / "e" run along z, "s" / "n" along x; out = away from the room
function M.buildFlank(Gfx, spec, side, low)
  local g = Gfx.geo()
  local x0, x1, z0, z1 = spec.x0 or -300, spec.x1 or 300, spec.z0 or -300, spec.z1 or 300
  local ext = M.OUT
  local alongN, outN = low and 30 or 64, low and 12 or 22
  local a0, a1, edge, dir, alongX
  if side == "w" then a0, a1, edge, dir, alongX = z0 - ext, z1 + ext, x0, -1, false
  elseif side == "e" then a0, a1, edge, dir, alongX = z0 - ext, z1 + ext, x1, 1, false
  elseif side == "s" then a0, a1, edge, dir, alongX = x0 - ext, x1 + ext, z1, 1, true
  else a0, a1, edge, dir, alongX = x0 - ext, x1 + ext, z0, -1, true end
  local seed = (spec.seed or 1) + (side == "w" and 0 or side == "e" and 500 or side == "s" and 1000 or 1500)
  grid(g, alongN, outN, function(i, j)
    local along = a0 + (a1 - a0) * i / alongN
    local d = ext * (j / outN) ^ 1.35                       -- rows crowd under the rim (where the slope bends)
    -- past the room's corners the skirt starts further out (it wraps round them, no wall standing in the open)
    local over = 0
    if alongX then over = max(0, x0 - along, along - x1) else over = max(0, z0 - along, along - z1) end
    local dd = d + over * 0.9
    local y = M.flankY(spec, dd, along + seed)
    local off = edge + dir * d
    local p = alongX and { along, y, off } or { off, y, along }
    -- strata on the steep part, sand in the hollows lower down
    local col = strata(y, along + seed)
    local hollow = fbm((along + seed) * 0.004, d * 0.004)
    local sandT = min(1, max(0, (dd / ext - 0.35) * 1.6)) * (0.55 + 0.45 * max(0, -hollow))
    col = mix(col, (h01(i, j) > 0.5) and SANDC or SAND2, sandT)
    local ao = 0.82 + 0.18 * min(1, dd / 160)
    p.c = { col[1] * ao, col[2] * ao, col[3] * ao }
    return p
  end)
  return g
end

-- the plain far below: dunes, rock pans, the wreck's scorched bowl with its glinting glass
function M.buildPlain(Gfx, spec, low)
  local g = Gfx.geo()
  local cx, cz = ((spec.x0 or -300) + (spec.x1 or 300)) / 2, ((spec.z0 or -300) + (spec.z1 or 300)) / 2
  local S = M.PLAIN
  local n = low and 40 or 72
  local wk = spec.wreck
  grid(g, n, n, function(i, j)
    local u, v = i / n * 2 - 1, j / n * 2 - 1
    -- cells crowd toward the middle (the view sees the near plain at a grazing angle)
    local x = cx + S * u * abs(u) ^ 0.35
    local z = cz + S * v * abs(v) ^ 0.35
    local y = M.plainY(spec, x, z)
    local t = fbm(x * 0.0011 + 3.3, z * 0.0011 + 7.7)
    local col = mix(SANDC, SAND2, max(0, min(1, 0.5 + t)))
    if t > 0.35 then col = mix(col, PAN, min(1, (t - 0.35) * 3)) end              -- rock pans / hardpan
    local e = 0
    if wk then
      local dd = sqrt((x - wk.x) ^ 2 + (z - wk.z) ^ 2) / (wk.r or 260)
      if dd < 1.25 then col = mix(col, SCORCH, min(1, (1.25 - dd) * 1.6)) end
      if dd < 0.9 and h01(i * 3, j * 7) > 0.86 then col = GLASS; e = 0.35 end        -- fused glass catching the sun
    end
    local p = { x, y, z, c = col, e = e }
    return p
  end)
  return g
end

-- the mesas on the plain (stepped, strata-banded frustums with flat tops) and the far ridge ring
function M.buildMesas(Gfx, spec, low)
  local g = Gfx.geo()
  local cx, cz = ((spec.x0 or -300) + (spec.x1 or 300)) / 2, ((spec.z0 or -300) + (spec.z1 or 300)) / 2
  local drop = spec.drop or -520
  local seed = spec.seed or 1
  local sides = low and 12 or 24
  local count = spec.mesas or 14
  local function frustum(mx, mz, y0, y1, r0, r1, k)
    local ring0, ring1 = {}, {}
    for s = 0, sides do
      local a = s / sides * 2 * pi
      local j0 = 1 + vnoise(a * 2.2 + k, 1.3) * 0.12
      local j1 = 1 + vnoise(a * 2.2 + k, 4.1) * 0.1
      ring0[s] = { mx + cos(a) * r0 * j0, y0, mz + sin(a) * r0 * j0, a = a }
      ring1[s] = { mx + cos(a) * r1 * j1, y1, mz + sin(a) * r1 * j1, a = a }
    end
    local bands = low and 2 or 4
    for s = 0, sides - 1 do
      for b = 0, bands - 1 do
        local t0, t1 = b / bands, (b + 1) / bands
        local function at(r, t)
          local q0, q1 = ring0[r], ring1[r]
          local p = { q0[1] + (q1[1] - q0[1]) * t, q0[2] + (q1[2] - q0[2]) * t, q0[3] + (q1[3] - q0[3]) * t }
          local n = norm({ cos(q0.a), (r0 - r1) / max(1, y1 - y0), sin(q0.a) })
          local c = strata(p[2] - drop, q0.a * 300 + k)
          local ao = 0.7 + 0.3 * t
          return p, n, { c[1] * ao, c[2] * ao, c[3] * ao }
        end
        local pA, nA, cA = at(s, t0)
        local pB, nB, cB = at(s + 1, t0)
        local pC, nC, cC = at(s + 1, t1)
        local pD, nD, cD = at(s, t1)
        g:vert(pA, nA, cA, 0); g:vert(pB, nB, cB, 0); g:vert(pC, nC, cC, 0)
        g:vert(pA, nA, cA, 0); g:vert(pC, nC, cC, 0); g:vert(pD, nD, cD, 0)
      end
    end
    return ring1
  end
  local function cap(ring, y, col)
    local mx, mz = 0, 0
    for s = 0, sides - 1 do mx = mx + ring[s][1]; mz = mz + ring[s][3] end
    mx, mz = mx / sides, mz / sides
    for s = 0, sides - 1 do
      g:vert({ mx, y, mz }, { 0, 1, 0 }, col, 0); g:vert(ring[s], { 0, 1, 0 }, col, 0); g:vert(ring[s + 1], { 0, 1, 0 }, col, 0)
    end
  end
  for k = 1, count do
    local a = (k - 1) / count * 2 * pi + h01(k, seed) * 0.35
    local r = 1300 + h01(k, seed + 2) * 1700
    local mx, mz = cx + cos(a) * r, cz + sin(a) * r
    local base = 110 + h01(k, seed + 4) * 200
    local hgt = 90 + h01(k, seed + 6) * 300
    local y0 = M.plainY(spec, mx, mz) - 8
    -- a talus skirt, the cliff body, a capstone step
    local r1 = frustum(mx, mz, y0, y0 + hgt * 0.3, base * 1.35, base * 1.02, k * 7)
    local r2 = frustum(mx, mz, y0 + hgt * 0.3, y0 + hgt * 0.92, base, base * 0.9, k * 7 + 1)
    local r3 = frustum(mx, mz, y0 + hgt * 0.92, y0 + hgt, base * 0.86, base * 0.8, k * 7 + 2)
    local top = strata(hgt + 40, k)
    cap(r3, y0 + hgt, { top[1] * 1.05, top[2] * 1.05, top[3] * 1.05 })
    local _ = r1, r2
  end
  -- the far ridge ring: low broken ridgelines at the haze's edge
  local nr = low and 48 or 96
  local R = 3300
  local prev
  for s = 0, nr do
    local a = s / nr * 2 * pi
    local hgt = 120 + 160 * max(0, fbm(a * 3.0, seed * 0.01)) + 60 * vnoise(a * 11, 2.2)
    local foot = { cx + cos(a) * (R + 200), drop - 10, cz + sin(a) * (R + 200) }
    local top = { cx + cos(a) * R, drop + hgt, cz + sin(a) * R }
    if prev then
      local n = norm({ -cos(a), 0.6, -sin(a) })
      local c1, c2 = { 0.6, 0.46, 0.38 }, { 0.72, 0.56, 0.44 }
      g:vert(prev.foot, n, c1, 0); g:vert(foot, n, c1, 0); g:vert(top, n, c2, 0)
      g:vert(prev.foot, n, c1, 0); g:vert(top, n, c2, 0); g:vert(prev.top, n, c2, 0)
    end
    prev = { foot = foot, top = top }
  end
  return g
end

function M.build(spec, low)
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local out, nv = { flanks = {} }, 0
  for _, side in ipairs(spec.sides or { "w", "e", "s" }) do
    local g = M.buildFlank(Gfx, spec, side, low)
    nv = nv + g:count()
    out.flanks[#out.flanks + 1] = g:mesh()
  end
  local plain = M.buildPlain(Gfx, spec, low)
  local mesas = M.buildMesas(Gfx, spec, low)
  nv = nv + plain:count() + mesas:count()
  out.plain, out.mesas = plain:mesh(), mesas:mesh()
  M.stats.verts = nv
  return out
end

local function release(st)
  local function rel(v) if type(v) == "userdata" and v.release then pcall(v.release, v) end end
  for _, v in pairs(st.parts or {}) do
    if type(v) == "table" then for _, w in pairs(v) do rel(w) end else rel(v) end
  end
  st.parts = nil
end

function M.tick(session, f, dt)
  local st = M.state
  local rec = f and f.rec
  local spec = rec and rec.plusRoom and rec.plusRoom.salvVista
  if st and (st.rec ~= rec or type(spec) ~= "table") then release(st); M.state = nil; st = nil end
  if not st and type(spec) == "table" then
    local low = lowGfx()
    local t0 = love and love.timer and love.timer.getTime() or 0
    local ok, parts = pcall(M.build, spec, low)
    if not ok then M.stats.err = tostring(parts); M.state = { rec = rec, spec = spec, parts = {}, low = low }; return end
    M.state = { rec = rec, spec = spec, parts = parts, low = low }
    M.stats.builds = M.stats.builds + 1
    M.stats.low = low
    M.stats.ms = ((love and love.timer and love.timer.getTime() or 0) - t0) * 1000
    pcall(function() require("src.core.Logger").info("colosseum+ salvage vista %s: %d verts, low %s, %.0f ms", tostring(rec.name), M.stats.verts, tostring(low), M.stats.ms) end)
  end
end

-- the env: the same sun as the dock, a warm haze that meets the room's own sky colour
function M.env(st, f, vp)
  local c = f.camTarget or { 0, 0, 0 }
  local cp, dist = cos(f.camPitch or 0.6), f.camDistEff or f.camDist or 200
  local eye = { c[1] + sin(f.camYaw or 0) * cp * dist, c[2] + sin(f.camPitch or 0.6) * dist, c[3] + cos(f.camYaw or 0) * cp * dist }
  if M.EYE then eye = M.EYE end
  local spec = st.spec
  local room = st.rec and st.rec.plusRoom
  local clr = spec.fogCol or (room and room.ground and room.ground.clear) or { 0.8, 0.7, 0.6 }
  return { cut = require("src.colosseum.render.CmdlMesh").cut, --[[ cptc1: polish/CutAway1 ]] vp = vp, eye = eye, flipY = -1, sunDir = norm(M.SUN), sunCol = spec.sunCol or { 1.0, 0.86, 0.66 }, ambTop = spec.ambTop or { 0.46, 0.46, 0.54 },
    ambBot = spec.ambBot or { 0.34, 0.26, 0.2 }, fogCol = { clr[1], clr[2], clr[3] }, fogDen = spec.fogDen or 0.00042, points = {}, clipY = -1e9 }
end

function M.draw3d(gst, f, vp, view, vw, vh)
  local st = M.state
  if M.OFF or not st or not st.parts or st.rec ~= (f and f.rec) then return end
  local L = st.parts
  local Gfx = require("src.colosseum.plus.intro.CpiGfx")
  local g = love.graphics
  g.push("all")
  g.setDepthMode("lequal", true)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setColor(1, 1, 1, 1)
  local sh = Gfx.beginLit(M.env(st, f, vp))
  if sh then
    Gfx.drawLit(sh, L.plain)
    Gfx.drawLit(sh, L.mesas)
    for _, m in ipairs(L.flanks or {}) do Gfx.drawLit(sh, m) end
    M.stats.draws = M.stats.draws + 1
  end
  g.setShader()
  g.pop()
end

return M
