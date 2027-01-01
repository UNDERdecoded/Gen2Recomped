-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 11: ROOM LIFE for the legends rooms - the things that make the disc's areas read as lived-in
-- places and that a + room assembled from pieces lacks: wear on the ground, pools of lamp light, birds overhead, dust
-- in the air, flags and banners moving in the wind. Driven by legends/LegendLook (build / update / draw3d / release),
-- from the room's `look` table:
--
--   look = {
--     decals = { { x, z, rx, rz, rot?, kind?, c = { r, g, b }?, a? } },  -- GROUND WEAR: soft stains / pebble scatter /
--                                                  -- cracks / cart ruts / oil (kind = "blot"|"pebbles"|"cracks"|"ruts"|"oil"),
--                                                  -- a grid that follows the relief, no depth write (under everything)
--     pools  = { { x, z, r, c = { r, g, b }?, a?, when? } },  -- LIGHT POOLS: the lamps' light on the ground (additive)
--     birds  = { { x, z, y, r, n?, speed?, c? } },  -- a FLOCK circling over (x, z) at height y, radius r (dark shapes
--                                                  -- with beating wings; LOW / phones: half the birds)
--     dust   = { rate, x0, z0, x1, z1, h?, c?, wind? },   -- DUST MOTES drifting in the air near the camera
--     flags  = { { x, y, z, w, h, f, c = { r, g, b }, c2 = { r, g, b }?, wind? } },  -- FLAGS / BANNERS: cloth hung from
--                                                  -- (x, y, z) at facing f, w wide, h tall, waving (a stripe in c2)
--   }
-- Everything here is ORIGINAL (generated textures and geometry); no disc data. Pure helpers (decal verts, a bird's
-- position, the flag's cloth) are exported for the tests.

local M = {}
M.stats = { decals = 0, pools = 0, birds = 0, dust = 0, flags = 0 }
local sin, cos, floor, min, max, sqrt, pi, abs = math.sin, math.cos, math.floor, math.min, math.max, math.sqrt, math.pi, math.abs

M.KINDS = { blot = 0, pebbles = 1, cracks = 2, ruts = 3, oil = 0 }

local function hash(x, y, s)
  local n = sin(x * 127.1 + y * 311.7 + (s or 0) * 74.7) * 43758.5453
  return n - floor(n)
end

-- ---- pure helpers -------------------------------------------------------------------------------------------
-- decal quads on a 4 x 4 grid over the ground (gy(x, z) = the floor height); verts in LegendLook's mesh format
function M.decalVerts(look, gy)
  local v = {}
  gy = gy or function() return 0 end
  local function tri(a, b, c) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c end
  for i, d in ipairs(look and look.decals or {}) do
    local x, z, rx, rz = d[1], d[2], d[3] or 10, d[4] or d[3] or 10
    local ang = math.rad(d[5] or (hash(x, z, 8) * 360))
    local cell = M.KINDS[d.kind or "blot"] or 0
    local u0, v0 = (cell % 2) * 0.5, floor(cell / 2) * 0.5
    local c = d.c or (d.kind == "oil" and { 30, 26, 24 } or { 70, 52, 36 })
    local a = d.a or (d.kind == "oil" and 0.55 or 0.4)
    local ca, sa = cos(ang), sin(ang)
    local lift = 0.12 + (i % 16) * 0.006
    local N = (rx > 30 or rz > 30) and 4 or 2
    local P = {}
    for j = 0, N do
      P[j] = {}
      for k = 0, N do
        local uu, ww = k / N, j / N
        local lx, lz = (2 * uu - 1) * rx, (2 * ww - 1) * rz
        local px, pz = x + lx * ca - lz * sa, z + lx * sa + lz * ca
        P[j][k] = { px, gy(px, pz) + lift, pz, u0 + uu * 0.5, v0 + ww * 0.5, c[1] / 255, c[2] / 255, c[3] / 255, a } -- (LOVE takes 0..1 vertex colours)
      end
    end
    for j = 0, N - 1 do for k = 0, N - 1 do
      tri(P[j][k], P[j][k + 1], P[j + 1][k + 1]); tri(P[j][k], P[j + 1][k + 1], P[j + 1][k])
    end end
  end
  return v
end

-- a bird of a flock at time t: x, y, z, heading (radians), wing phase (-1..1)
function M.birdPos(b, i, t)
  local n = b.n or 3
  local r = (b[4] or 60) * (0.75 + 0.5 * hash(i, n, 3))
  local sp = (b.speed or 0.35) * (0.85 + 0.3 * hash(i, 7, 5))
  local a = t * sp + i * (2 * pi / n) + hash(i, 1, 9) * 0.8
  local x = b[1] + cos(a) * r
  local z = b[2] + sin(a) * r * 0.7
  local y = (b[3] or 120) + sin(t * 0.7 + i) * 6 + hash(i, 2, 2) * 14
  local head = a + pi / 2 * (sp >= 0 and 1 or -1)
  local flap = sin(t * (5 + hash(i, 3, 4) * 3) + i * 1.7)
  return x, y, z, head, flap
end

-- the flag's cloth: (cols + 1) x (rows + 1) points (local u along the width, v down), z offset by the wave
function M.flagPoint(fl, u, w, t)
  local W, Hh = fl.w or fl[4] or 20, fl.h or fl[5] or 10
  local wind = fl.wind or 1
  local wave = sin(t * 3.1 * wind + u * 5.2) * 0.12 * W * u + sin(t * 1.7 + u * 2.3 + w) * 0.05 * W * u
  local droop = -w * Hh - u * u * 0.18 * Hh * (1.2 - wind * 0.5)
  return u * W, droop, wave
end

-- ---- textures ---------------------------------------------------------------------------------------------------
local imgs = {}
-- a 2 x 2 atlas: blot (irregular soft stain), pebbles (speckle), cracks (dry-mud web), ruts (two worn streaks)
local function decalAtlas()
  if imgs.decal then return imgs.decal end
  local N = 128
  local h2 = N / 2
  local d = love.image.newImageData(N, N)
  d:mapPixel(function(px, py)
    local cell = (px >= h2 and 1 or 0) + (py >= h2 and 2 or 0)
    local x, y = (px % h2 + 0.5) / h2 * 2 - 1, (py % h2 + 0.5) / h2 * 2 - 1
    local r = sqrt(x * x + y * y)
    local edge = max(0, 1 - r)
    local n = hash(floor(px / 3), floor(py / 3), 2) * 0.5 + hash(floor(px / 7), floor(py / 7), 5) * 0.5
    local a = 0
    if cell == 0 then
      local rr = r + (n - 0.5) * 0.45
      a = max(0, min(1, (1 - rr) * 2.2)) * (0.55 + 0.45 * n)
    elseif cell == 1 then
      local s = hash(px, py, 7)
      a = (s > 0.86 and 0.9 or (s > 0.7 and 0.35 or 0)) * min(1, edge * 2.5)
    elseif cell == 2 then
      -- a cell web: distance to the nearest cell border of a jittered grid
      local gx, gy_ = (px % h2) / 13, (py % h2) / 13
      local ix, iy = floor(gx), floor(gy_)
      local f1, f2 = 9, 9
      for j = -1, 1 do for i = -1, 1 do
        local cx, cy = ix + i + hash(ix + i, iy + j, 1), iy + j + hash(ix + i, iy + j, 3)
        local dd = sqrt((gx - cx) ^ 2 + (gy_ - cy) ^ 2)
        if dd < f1 then f2 = f1; f1 = dd elseif dd < f2 then f2 = dd end
      end end
      a = max(0, 1 - (f2 - f1) * 9) * min(1, edge * 2.2) * 0.9
    else
      local lane = min(abs(x - 0.42), abs(x + 0.42))
      a = max(0, 1 - lane * 7) * min(1, (1 - abs(y)) * 3) * (0.6 + 0.4 * n)
    end
    return 1, 1, 1, min(1, a)
  end)
  imgs.decal = love.graphics.newImage(d)
  imgs.decal:setFilter("linear", "linear")
  return imgs.decal
end
local function whiteImage()
  if imgs.white then return imgs.white end
  local d = love.image.newImageData(2, 2)
  d:mapPixel(function() return 1, 1, 1, 1 end)
  imgs.white = love.graphics.newImage(d)
  return imgs.white
end

-- ---- build / update / release -------------------------------------------------------------------------------
function M.build(lk, look, U)
  if not look or not U then return end
  local has = look.decals or look.pools or look.birds or look.dust or look.flags
  if not has then return end
  local life = { t = 0, dust = {} }
  life.decals = U.mesh(M.decalVerts(look, U.gy))
  M.stats.decals = #(look.decals or {})
  M.stats.pools = #(look.pools or {})
  M.stats.flags = #(look.flags or {})
  local nb = 0
  for _, b in ipairs(look.birds or {}) do nb = nb + (b.n or 3) end
  M.stats.birds = nb
  lk.life = life
end

function M.release(lk)
  local life = lk and lk.life
  if not life then return end
  if life.decals and life.decals.release then pcall(life.decals.release, life.decals) end
  lk.life = nil
end

function M.update(lk, look, f, dt, U)
  local life = lk and lk.life
  if not life then return end
  life.t = life.t + dt
  local du = look.dust
  if du then
    local rate = (du.rate or du[1] or 12) * (lk.low and 0.4 or 1)
    life.acc = (life.acc or 0) + dt * rate
    local cap = lk.low and 50 or 140
    while life.acc >= 1 do
      life.acc = life.acc - 1
      if #life.dust < cap then
        local c = f.camTarget or { 0, 0, 0 }
        local x0, z0, x1, z1 = max(du.x0 or du[2] or -200, c[1] - 120), max(du.z0 or du[3] or -300, c[3] - 120), min(du.x1 or du[4] or 200, c[1] + 120), min(du.z1 or du[5] or 300, c[3] + 90)
        if x1 > x0 and z1 > z0 then
          local x, z = x0 + (x1 - x0) * math.random(), z0 + (z1 - z0) * math.random()
          life.dust[#life.dust + 1] = { x = x, y = (U and U.gy(x, z) or 0) + 2 + math.random() * (du.h or 30), z = z, ph = math.random() * 6,
            age = 0, life = 3 + math.random() * 4, s = 0.25 + math.random() * 0.5 }
        end
      end
    end
    local wind = du.wind or 5
    for i = #life.dust, 1, -1 do
      local p = life.dust[i]
      p.age = p.age + dt
      p.x = p.x + (wind + sin(life.t * 0.8 + p.ph) * 3) * dt
      p.y = p.y + sin(life.t * 1.1 + p.ph) * 1.5 * dt
      p.z = p.z + cos(life.t * 0.6 + p.ph) * 2 * dt
      if p.age > p.life then table.remove(life.dust, i) end
    end
    M.stats.dust = #life.dust
  end
end

-- ---- drawing (inside LegendLook.draw3d's push; `tex` = its texture shader, already bound with viewProj) -------
-- gfxperf3 (phone proxy GC audit, grove: M.draw made ~58 KB of vertex tables a frame - 4 new 9-number tables per light
-- pool / dust mote / flag cell / bird): the vertices come from a pool reused every frame (U.stream copies them into its
-- stream mesh at once - setVertices - and keeps none), the three vertex lists are reused too.
local vpool, vpn = {}, 0 -- gfxperf3
local function V(x, y, z, u, w, r, g, b, a) -- gfxperf3: a pooled vertex
  vpn = vpn + 1
  local t = vpool[vpn]
  if not t then t = {}; vpool[vpn] = t end
  t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8], t[9] = x, y, z, u, w, r, g, b, a
  return t
end
local vlists = { {}, {}, {} } -- gfxperf3
local function vlist(i) local l = vlists[i]; for n = #l, 1, -1 do l[n] = nil end; return l end -- gfxperf3
local flagP = {} -- gfxperf3: the flag grid rows, reused
-- im1: the light a leaded sun window lays on the floor: { x, z = the window's foot on the wall, glass = { nx, nz } = into the room }: a
-- slanted pane of sea green in lozenges, a red border, the gold sun at its far end
local GL = { { 0.85, 0.08, 0.04 }, { 0.05, 0.62, 0.70 }, { 0.02, 0.36, 0.52 }, { 1.00, 0.50, 0.06 } }
function M.glassLight(q, V, x, y, z, n, a)
  local nx, nz = n[1], n[2]; local tx, tz = -nz, nx
  local function P(u, d, c, k) local s = u + d * 0.28; return V(x + nx * d + tx * s, y, z + nz * d + tz * s, 0.5, 0.5, c[1], c[2], c[3], k) end
  local function pane(u0, u1, d0, d1, c, k, k2) q(P(u0, d0, c, k), P(u1, d0, c, k), P(u1, d1, c, k2 or k), P(u0, d1, c, k2 or k)) end
  pane(-8, 8, 8, 50, GL[1], a * 0.55)
  for i = 0, 5 do for j = 0, 2 do pane(-6 + j * 4, -2 + j * 4, 10 + i * 6.4, 16.4 + i * 6.4, GL[(i + j) % 2 == 0 and 2 or 3], a) end end
  local s = 39 * 0.28; local cx, cz = x + nx * 39 + tx * s, z + nz * 39 + tz * s; local c = GL[4]
  q(V(cx - 11, y, cz - 11, 0, 0, c[1], c[2], c[3], a * 1.5), V(cx + 11, y, cz - 11, 1, 0, c[1], c[2], c[3], a * 1.5), V(cx + 11, y, cz + 11, 1, 1, c[1], c[2], c[3], a * 1.5), V(cx - 11, y, cz + 11, 0, 1, c[1], c[2], c[3], a * 1.5))
end
M._vpoolSize = function() return #vpool end -- gfxperf3 (tests)

function M.draw(lk, look, U, tex, view, amb, sun)
  local life = lk and lk.life
  if not life or not tex then return end
  vpn = 0 -- gfxperf3
  local g = love.graphics
  local rx, ry, rz = view[1], view[2], view[3]
  local ux, uy, uz = view[5], view[6], view[7]
  local t = life.t
  local k = { min(1.15, amb[1] + sun[4] * 0.6), min(1.15, amb[2] + sun[5] * 0.6), min(1.2, amb[3] + sun[6] * 0.6) }
  -- the ground wear (under everything, no depth write)
  if life.decals then
    tex:send("tint", k)
    g.setDepthMode("lequal", false); g.setBlendMode("alpha")
    life.decals:setTexture(decalAtlas())
    g.draw(life.decals)
  end
  -- the lamps' light pools (additive, flat on the ground)
  local v = vlist(1) -- gfxperf3 (was {})
  local function q(a, b, c, d) v[#v + 1] = a; v[#v + 1] = b; v[#v + 1] = c; v[#v + 1] = a; v[#v + 1] = c; v[#v + 1] = d end
  for _, pl in ipairs(look.pools or {}) do
    if not (lk.off and lk.off[pl]) then
      local x, z, r = pl[1], pl[2], pl[3] or 30
      local c = pl.c or { 1.0, 0.85, 0.55 }
      local a = (pl.a or 0.35) * (0.94 + 0.06 * sin(t * 2.3 + x))
      local y = U.gy(x, z) + 0.3
      local cr, cg, cb = c[1], c[2], c[3]
      if pl.glass then M.glassLight(q, V, x, y, z, pl.glass, a) else -- im1: coloured light through a leaded window
      q(V(x - r, y, z - r, 0, 0, cr, cg, cb, a), V(x + r, y, z - r, 1, 0, cr, cg, cb, a), V(x + r, y, z + r, 1, 1, cr, cg, cb, a), V(x - r, y, z + r, 0, 1, cr, cg, cb, a)) -- gfxperf3: pooled vertices
      end
    end
  end
  if #v > 0 then
    tex:send("tint", { 1, 1, 1 })
    g.setBlendMode("add")
    U.stream(lk, v, U.puff())
  end
  -- flags, birds (alpha, depth tested; double sided - the caller turned culling off)
  v = vlist(2) -- gfxperf3 (was {})
  local wt = { 1, 1, 1 }
  local MPB = package.loaded["src.colosseum.plus.modelsplus.MpBuild3"] -- modelsplus3: the rebuilt flags / birds (plus/modelsplus/MpBuild3)
  for _, fl in ipairs(look.flags or {}) do
    if not (MPB and MPB.flag(v, fl, t, M.flagPoint)) then -- modelsplus3
    local fx, fy, fz = fl[1], fl[2] or 30, fl[3]
    local fa = math.rad(fl.f or fl[6] or 0)
    local ca, sa = cos(fa), sin(fa)
    local c, c2 = fl.c or { 180, 40, 40 }, fl.c2
    local COLS, ROWS = 6, 3
    local P = flagP -- gfxperf3 (was {} + a new row table per row)
    for j = 0, ROWS do
      P[j] = P[j] or {}
      for i = 0, COLS do
        local lu, ly, lw = M.flagPoint(fl, i / COLS, j / ROWS, t + fx * 0.01)
        local shadeK = 0.78 + 0.22 * sin(t * 3.1 * (fl.wind or 1) + i / COLS * 5.2 + 1.2)
        local cc = (c2 and j >= ROWS / 2 - 0.5 and j < ROWS / 2 + 0.5) and c2 or c
        P[j][i] = V(fx + lu * ca + lw * sa, fy + ly, fz - lu * sa + lw * ca, 0.5, 0.5, cc[1] * shadeK / 255, cc[2] * shadeK / 255, cc[3] * shadeK / 255, 1) -- gfxperf3: pooled
      end
    end
    for j = 0, ROWS - 1 do for i = 0, COLS - 1 do q(P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]) end end
    end -- modelsplus3
  end
  local nb = 0
  for _, b in ipairs(look.birds or {}) do
    local n = b.n or 3
    if lk.low then n = max(1, floor(n / 2)) end
    local s = b.s or 3.2
    local col = b.c or { 46, 40, 40 }
    for i = 1, n do
      local x, y, z, head, flap = M.birdPos(b, i, t)
      local fx, fz = cos(head), sin(head)       -- forward
      local sx, sz = -fz, fx                     -- side
      local lift = flap * s * 0.55
      if not (MPB and MPB.bird(v, x, y, z, head, flap, s, col)) then -- modelsplus3
      -- gfxperf3: the flat bird's four vertices only when it is drawn (pooled; were 4 new tables per bird even when MpBuild3 drew it)
      local body = V(x + fx * s * 0.6, y, z + fz * s * 0.6, 0.5, 0.5, col[1] / 255, col[2] / 255, col[3] / 255, 1)
      local tail = V(x - fx * s * 0.7, y, z - fz * s * 0.7, 0.5, 0.5, col[1] / 255, col[2] / 255, col[3] / 255, 1)
      local wl = V(x + sx * s * 1.3 - fx * s * 0.2, y + lift, z + sz * s * 1.3 - fz * s * 0.2, 0.5, 0.5, col[1] / 255, col[2] / 255, col[3] / 255, 1)
      local wr = V(x - sx * s * 1.3 - fx * s * 0.2, y + lift, z - sz * s * 1.3 - fz * s * 0.2, 0.5, 0.5, col[1] / 255, col[2] / 255, col[3] / 255, 1)
      v[#v + 1] = body; v[#v + 1] = tail; v[#v + 1] = wl
      v[#v + 1] = body; v[#v + 1] = wr; v[#v + 1] = tail
      end -- modelsplus3
      nb = nb + 1
    end
  end
  if #v > 0 then
    tex:send("tint", { k[1] * 0.95, k[2] * 0.95, k[3] * 0.95 })
    g.setBlendMode("alpha"); g.setDepthMode("lequal", true)
    U.stream(lk, v, whiteImage())
  end
  -- dust motes (soft dots, no depth write)
  if #life.dust > 0 then
    v = vlist(3) -- gfxperf3 (was {})
    local c = look.dust.c or { 1.0, 0.92, 0.78 }
    for _, p in ipairs(life.dust) do
      local fade = min(1, p.age / 0.8, (p.life - p.age) / 0.8)
      local a = (look.dust.a or 0.45) * fade
      local s = p.s
      local cr, cg, cb = c[1], c[2], c[3]
      q(V(p.x - rx * s - ux * s, p.y - ry * s - uy * s, p.z - rz * s - uz * s, 0, 1, cr, cg, cb, a), -- gfxperf3: pooled vertices
        V(p.x + rx * s - ux * s, p.y + ry * s - uy * s, p.z + rz * s - uz * s, 1, 1, cr, cg, cb, a),
        V(p.x + rx * s + ux * s, p.y + ry * s + uy * s, p.z + rz * s + uz * s, 1, 0, cr, cg, cb, a),
        V(p.x - rx * s + ux * s, p.y - ry * s + uy * s, p.z - rz * s + uz * s, 0, 0, cr, cg, cb, a))
    end
    tex:send("tint", k)
    g.setDepthMode("lequal", false); g.setBlendMode("alpha")
    U.stream(lk, v, U.puff())
  end
  g.setDepthMode("lequal", false); g.setBlendMode("alpha")
end

return M
