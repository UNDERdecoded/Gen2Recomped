-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE ROCK SMASH ROCK (tag "-- smash2"; user 2026-12-30: "we need to polish, add more detail and remodel the rock smash rock its
-- very primitive still"). An ORIGINAL model built at run time, a different one at every spot, in the room's OWN stone (its dress,
-- BY REFERENCE: StrengthLook34.skin; where a place has none - the roads, the disc's towns - Pyrite's cliff rock by reference):
--   * the body: a weathered block - an ellipsoid cut by a dozen planes (broken faces with worn edges), two sizes of noise
--   * the CRACKS that say "smash me": two old blows, from each a star of branching cracks sunk into the stone, black inside, the
--     fresh rock pale along their lips
--   * dust on its upper faces, moss in its damp sides, dark at its foot; fallen chips and three half-buried stones round it
--   * broken, it bursts into tumbling pieces of the same stone that bounce, settle and crumble, and leaves its rubble
-- StrengthLook34.model keeps every model per room; nothing here runs per frame but the pieces in flight.

local L = require("src.colosseum.plus.hm.StrengthLook34")
local Models = require("src.colosseum.plus.hm.HmModels")

local M = { ON = true }
M.SKIN = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
M.AX, M.AY, M.AZ, M.CY = 10.4, 8.8, 9.8, 5.4 -- its half sizes and its middle over the ground
M.TILE = 27
M.SINK = 5 -- u its foot reaches into the ground
M.GRAVITY, M.LIFE = 170, 1.7
M.stats = { built = 0, broken = 0, err = nil }

local sin, cos, floor, abs, pi, sqrt, min, max = math.sin, math.cos, math.floor, math.abs, math.pi, math.sqrt, math.min, math.max
local hash = L.hash

-- smooth value noise in [0, 1]
local function vnoise(x, y, z, s)
  local xi, yi, zi = floor(x), floor(y), floor(z)
  local xf, yf, zf = x - xi, y - yi, z - zi
  xf, yf, zf = xf * xf * (3 - 2 * xf), yf * yf * (3 - 2 * yf), zf * zf * (3 - 2 * zf)
  local function h(i, j, k) return hash(xi + i + s * 7.1, yi + j + s * 3.3, zi + k) end
  local function mx(a, b, t) return a + (b - a) * t end
  return mx(mx(mx(h(0, 0, 0), h(1, 0, 0), xf), mx(h(0, 1, 0), h(1, 1, 0), xf), yf), mx(mx(h(0, 0, 1), h(1, 0, 1), xf), mx(h(0, 1, 1), h(1, 1, 1), xf), yf), zf)
end
M.vnoise = vnoise
local function unit(x, y, z) local l = sqrt(x * x + y * y + z * z); if l < 1e-9 then return 0, 1, 0 end; return x / l, y / l, z / l end

-- pure: the shape of one rock: planes, cracks -> { r(dx, dy, dz) -> share of the ellipsoid, crack distance }
function M.shape(seed, nPlanes, cracks, cut) -- cut: how deep the broken faces go (0.76 .. 0.93 of its size when nil)
  local S = { planes = {}, segs = {} }
  for i = 1, nPlanes do
    local y = 1 - (i - 0.5) / nPlanes * 1.7
    local a = i * 2.39996 + hash(seed, i) * 0.9
    local q = sqrt(max(0, 1 - y * y))
    local nx, ny, nz = unit(q * sin(a), y + (hash(seed, i, 2) - 0.5) * 0.3, q * cos(a))
    S.planes[i] = { nx, ny, nz, (cut or 0.76) + 0.17 * hash(seed, i, 3) }
  end
  if cracks then
    -- a crack walks over the unit sphere; now and then it forks
    local function walk(dx, dy, dz, tx, ty, tz, n, w, salt, fork)
      for k = 1, n do
        local t = (hash(seed, salt, k) - 0.5) * 1.3
        -- the tangent turned about the direction, then kept tangent
        local bx, by, bz = dy * tz - dz * ty, dz * tx - dx * tz, dx * ty - dy * tx
        tx, ty, tz = tx * cos(t) + bx * sin(t), ty * cos(t) + by * sin(t), tz * cos(t) + bz * sin(t)
        local st = 0.13 + 0.05 * hash(seed, salt, k + 40)
        local ex, ey, ez = unit(dx + tx * st, dy + ty * st, dz + tz * st)
        local w1 = w * (1 - 0.75 * k / n)
        S.segs[#S.segs + 1] = { dx, dy, dz, ex, ey, ez, w * (1 - 0.75 * (k - 1) / n), w1 }
        if fork > 0 and k > 1 and hash(seed, salt, k + 80) < 0.42 then
          local s = hash(seed, salt, k + 90) < 0.5 and 1 or -1
          local cx, cy, cz = dy * tz - dz * ty, dz * tx - dx * tz, dx * ty - dy * tx
          walk(ex, ey, ez, unit(tx * 0.55 + cx * s * 0.8, ty * 0.55 + cy * s * 0.8, tz * 0.55 + cz * s * 0.8))
        end
        dx, dy, dz = ex, ey, ez
        local d = tx * dx + ty * dy + tz * dz
        tx, ty, tz = unit(tx - d * dx, ty - d * dy, tz - d * dz)
      end
    end
    -- (a fork: shorter, thinner, no forks of its own)
    local full = walk
    local depth = 0
    walk = function(dx, dy, dz, tx, ty, tz, n, w, salt, fork)
      if n then return full(dx, dy, dz, tx, ty, tz, n, w, salt, fork) end
      if depth > 0 then return end
      depth = 1
      full(dx, dy, dz, tx, ty, tz, 3 + floor(hash(seed, #S.segs) * 3), 0.55, 500 + #S.segs, 0)
      depth = 0
    end
    for b = 0, 1 do
      local a = b * pi + (hash(seed, 11 + b) - 0.5) * 0.9
      local ix, iy, iz = unit(sin(a), 0.28 + 0.25 * hash(seed, 13 + b), cos(a))
      S.blow = S.blow or { ix, iy, iz }
      local ux, uy, uz = unit(cos(a), 0, -sin(a))
      local vx, vy, vz = iy * uz - iz * uy, iz * ux - ix * uz, ix * uy - iy * ux
      local arms = b == 0 and 5 or 4
      for k = 1, arms do
        local t = k / arms * 2 * pi + hash(seed, 20 + b, k) * 0.7
        walk(ix, iy, iz, ux * cos(t) + vx * sin(t), uy * cos(t) + vy * sin(t), uz * cos(t) + vz * sin(t), 6 + floor(hash(seed, 30 + b, k) * 5), 1, 100 * (b + 1) + k * 10, 1)
      end
    end
  end
  -- the distance of a direction to the nearest crack (in its width: < 1 = in it)
  function S.crack(dx, dy, dz)
    local best = 9
    for _, g in ipairs(S.segs) do
      local ex, ey, ez = g[4] - g[1], g[5] - g[2], g[6] - g[3]
      local px, py, pz = dx - g[1], dy - g[2], dz - g[3]
      if px * px + py * py + pz * pz < 0.12 then
        local t = max(0, min(1, (px * ex + py * ey + pz * ez) / (ex * ex + ey * ey + ez * ez)))
        local qx, qy, qz = px - ex * t, py - ey * t, pz - ez * t
        local d = sqrt(qx * qx + qy * qy + qz * qz) / (0.10 * (g[7] + (g[8] - g[7]) * t))
        if d < best then best = d end
      end
    end
    return best
  end
  function S.r(dx, dy, dz, noCrack)
    local r = 1
    for _, p in ipairs(S.planes) do
      local d = p[1] * dx + p[2] * dy + p[3] * dz
      if d > 0.05 then
        local q = p[4] / d
        if q < r + 0.05 then local h = max(0, 0.05 - abs(q - r)) / 0.05; r = min(r, q) - h * h * 0.0125 end -- (a worn edge)
      end
    end
    r = r + 0.055 * (vnoise(dx * 2.6 + 9, dy * 2.6 + 9, dz * 2.6 + 9, seed) - 0.5) + 0.030 * (vnoise(dx * 7 + 30, dy * 7 + 30, dz * 7 + 30, seed) - 0.5)
    if not noCrack and #S.segs > 0 then
      local c = S.crack(dx, dy, dz)
      if c < 1.4 then local k = 1 - c / 1.4; r = r - 0.075 * k * k * (3 - 2 * k) end
    end
    return r
  end
  return S
end

local function uvAt(sk, n, x, y, z, ts)
  if not sk then return 0, 0 end
  local a, b
  if abs(n[2]) > max(abs(n[1]), abs(n[3])) then a, b = x / ts, z / ts elseif abs(n[1]) > abs(n[3]) then a, b = z / ts, -y / ts else a, b = x / ts, -y / ts end
  local function tri(t) t = t % 2; if t > 1 then t = 2 - t end; return t end
  local r = sk.rect
  return r[1] + (r[2] - r[1]) * tri(a + 5), r[3] + (r[4] - r[3]) * tri(b + 5)
end
local function put(B, p, u, v, c, n)
  local V, k = B.v, B.n
  V[k + 1], V[k + 2], V[k + 3], V[k + 4], V[k + 5] = p[1], p[2], p[3], u, v
  V[k + 6], V[k + 7], V[k + 8], V[k + 9] = c[1], c[2], c[3], 255
  V[k + 10], V[k + 11], V[k + 12] = n[1], n[2], n[3]
  B.n = k + 12
end

-- pure-ish: a rock body into buffer B. g = { sx, sy, sz (half sizes), cy, lat, lon, floor?, moss, dust }
function M.body(B, sk, seed, S, g)
  local P, N = {}, {}
  local lat, lon = g.lat, g.lon
  local function dir(i, j) local th, ph = i / lat * pi, (j % lon) / lon * 2 * pi; return sin(th) * sin(ph), cos(th), sin(th) * cos(ph) end
  for i = 0, lat do
    P[i], N[i] = {}, {}
    for j = 0, lon do
      local dx, dy, dz = dir(i, j)
      local c = S.segs[1] and S.crack(dx, dy, dz) or 9
      local r = S.r(dx, dy, dz)
      local y = g.cy + dy * r * g.sy
      local hx, hz = dx * r * g.sx, dz * r * g.sz
      if g.floor and y < 1.2 then
        -- set INTO the ground: from its foot down the sides run on to M.SINK under it (a slope never shows its belly)
        local q = sqrt(dx * dx + dz * dz)
        local t = min(1, (1.2 - y) / max(0.5, 1.2 - (g.cy - g.sy)))
        local k = max(1, (g.foot or 0.93) / max(0.2, q)) -- (as wide as at the ground)
        if i < lat then hx, hz = hx * (1 + (k - 1) * min(1, t * 2)), hz * (1 + (k - 1) * min(1, t * 2)) end
        y = 1.2 - t * (1.2 + (g.sink or M.SINK))
      end
      P[i][j] = { hx, y, hz, c, dx, dy, dz }
      N[i][j] = { 0, 0, 0 }
    end
  end
  local faces = {}
  for i = 0, lat - 1 do for j = 0, lon - 1 do
    for _, t in ipairs({ { i, j, i + 1, j + 1, i, j + 1 }, { i, j, i + 1, j, i + 1, j + 1 } }) do
      local a, b, c = P[t[1]][t[2]], P[t[3]][t[4]], P[t[5]][t[6]]
      local ux, uy, uz, vx, vy, vz = b[1] - a[1], b[2] - a[2], b[3] - a[3], c[1] - a[1], c[2] - a[2], c[3] - a[3]
      local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
      local ar = sqrt(nx * nx + ny * ny + nz * nz)
      if ar > 1e-6 then
        if nx * a[5] + ny * a[6] + nz * a[7] < 0 then nx, ny, nz = -nx, -ny, -nz end
        faces[#faces + 1] = { t, { nx / ar, ny / ar, nz / ar }, { a[5] + b[5] + c[5], (a[6] + b[6] + c[6]) * 0.62, a[7] + b[7] + c[7] } }
        for k = 1, 5, 2 do
          local q = N[t[k]][t[k + 1] % lon]
          q[1], q[2], q[3] = q[1] + nx, q[2] + ny, q[3] + nz
        end
      end
    end
  end end
  local top = g.cy + g.sy
  for _, f in ipairs(faces) do
    local t, fn = f[1], f[2]
    local tone = 0.94 + 0.12 * hash(seed, floor(t[1] / 3), floor(t[2] / 4))
    for k = 1, 5, 2 do
      local p = P[t[k]][t[k + 1]]
      local q = N[t[k]][t[k + 1] % lon]
      local nx, ny, nz = unit(q[1], q[2], q[3])
      nx, ny, nz = unit(nx * 0.55 + fn[1] * 0.45, ny * 0.55 + fn[2] * 0.45, nz * 0.55 + fn[3] * 0.45)
      -- light and dirt: dark at the foot, pale dust on what faces up, moss in patches low on the sides, black in a crack
      local up = max(0, min(1, p[2] / top))
      local s = (g.loose and 0.86 or 0.50 + 0.42 * min(1, up * 1.5)) * tone
      local c = { 250 * s, 244 * s, 236 * s }
      local d = max(0, min(1, (ny - 0.45) / 0.4)) * (g.dust or 0)
      if d > 0 then d = d * (0.45 + 0.75 * vnoise(p[1] * 0.4 + 60, p[3] * 0.4 + 60, 3, seed)); for q2, w in ipairs({ 255, 246, 224 }) do c[q2] = c[q2] + (w - c[q2]) * min(0.62, d) end end
      local m = (g.moss or 0) * max(0, vnoise(p[1] * 0.28 + 20, p[2] * 0.33 + 20, p[3] * 0.28 + 20, seed + 5) - 0.56) * 3.2 * (1 - up * 0.55)
      if m > 0 then for q2, w in ipairs({ 128, 156, 84 }) do c[q2] = c[q2] + (w * s * 1.15 - c[q2]) * min(0.75, m) end end
      if p[4] < 2.2 then
        if p[4] < 0.9 then local z = 0.24 + 0.4 * p[4]; c = { c[1] * z, c[2] * z, c[3] * z }
        else local z = 1 + 0.34 * (1 - abs(p[4] - 1.5) / 0.7); c = { min(255, c[1] * z), min(255, c[2] * z), min(255, c[3] * z * 0.97) } end
      end
      -- (which way the stone's picture lies on: by the side of the rock the face is on, so it runs on over many faces)
      local u, v = uvAt(sk, f[3], p[1], p[2], p[3], g.tile or M.TILE)
      put(B, p, u, v, c, { nx, ny, nz })
    end
  end
end

-- the crack lines themselves: a black core and a pale lip each side, laid along the grooves
function M.lines(B, sk, S, g)
  local function at(dx, dy, dz, off)
    dx, dy, dz = unit(dx, dy, dz)
    local r = S.r(dx, dy, dz)
    local y = g.cy + dy * r * g.sy + dy * off
    if y < 0.2 then return nil end
    return { dx * r * g.sx + dx * off, y, dz * r * g.sz + dz * off }
  end
  local function quad(a, b, c, d, col, n)
    if not (a and b and c and d) then return end
    local u, v = 0, 0
    for _, t in ipairs({ { a, b, c }, { a, c, d } }) do for _, p in ipairs(t) do u, v = uvAt(sk, n, p[1], p[2], p[3], M.TILE); put(B, p, u, v, col, n) end end
  end
  for _, s in ipairs(S.segs) do
    local ex, ey, ez = unit(s[4] - s[1], s[5] - s[2], s[6] - s[3])
    local mx, my, mz = unit(s[1] + s[4], s[2] + s[5], s[3] + s[6])
    local sx, sy, sz = ey * mz - ez * my, ez * mx - ex * mz, ex * my - ey * mx
    local w0, w1 = 0.042 * s[7] + 0.006, 0.042 * s[8] + 0.006
    local n = { mx, my, mz }
    local function row(i, k) -- i: 0 = start, 1 = end; k: across
      local dx, dy, dz, w = i == 0 and s[1] or s[4], i == 0 and s[2] or s[5], i == 0 and s[3] or s[6], i == 0 and w0 or w1
      return at(dx + sx * w * k, dy + sy * w * k, dz + sz * w * k, abs(k) > 1.01 and 0.05 or 0.09)
    end
    quad(row(0, -1), row(1, -1), row(1, 1), row(0, 1), { 20, 15, 12 }, n)
    if s[7] > 0.3 then -- (the lit lip is the paler one)
      quad(row(0, -1.45), row(1, -1.45), row(1, -1), row(0, -1), { 112, 90, 68 }, n)
      quad(row(0, 1), row(1, 1), row(1, 1.4), row(0, 1.4), { 78, 60, 45 }, n)
    end
  end
end

-- the fallen stones round its foot. big: + the three half-buried ones
function M.rubble(B, sk, seed, big, r0, ground)
  ground = ground or function() return 0 end
  for i = 1, big and 13 or 11 do
    local a = i * 2.39996 + hash(seed, 60 + i) * 0.8
    local r = (r0 or 11.4) + 3.6 * hash(seed, 70 + i)
    local s = 0.55 + 1.15 * hash(seed, 80 + i) ^ 2
    local k = 190 + 50 * hash(seed, 90 + i)
    L.chunk(B, sk, sin(a) * r, ground(sin(a) * r, cos(a) * r) - 0.12, cos(a) * r, s, seed + i, { k, k * 0.96, k * 0.9 })
  end
  if big then
    for i = 1, 3 do
      local a = i * 2.2 + hash(seed, 33 + i) * 1.1
      local T = { v = {}, n = 0 }
      local q = 1.9 + 1.2 * hash(seed, 36 + i)
      M.body(T, sk, seed + 40 + i, M.shape(seed + 40 + i, 7, false), { sx = q * 1.2, sy = q, sz = q, cy = q * 0.35, lat = 8, lon = 12, floor = true, sink = 1.6, foot = 0.98, moss = 0.8, dust = 0.5, tile = 12 })
      local ox, oz = sin(a) * (9.6 + q * 0.5), cos(a) * (9.6 + q * 0.5)
      local oy = ground(ox, oz)
      for v = 0, T.n - 1, 12 do
        for c = 1, 12 do B.v[B.n + c] = T.v[v + c] end
        B.v[B.n + 1], B.v[B.n + 2], B.v[B.n + 3] = B.v[B.n + 1] + ox, B.v[B.n + 2] + oy, B.v[B.n + 3] + oz
        B.n = B.n + 12
      end
    end
  end
end

function M.rockBuf(sk, seed, ground)
  local B = Models.buf()
  local S = M.shape(seed, 12, true)
  local g = { sx = M.AX, sy = M.AY, sz = M.AZ, cy = M.CY, lat = 26, lon = 44, floor = true, moss = 0.9, dust = 0.8 }
  M.body(B, sk, seed, S, g)
  B.extra = Models.buf()
  M.lines(B.extra, nil, S, g)
  M.rubble(B, sk, seed, true, nil, ground)
  return B
end
function M.pieceBuf(sk, seed, q)
  local B = Models.buf()
  M.body(B, sk, seed, M.shape(seed, 8, false), { sx = q * (0.9 + 0.5 * hash(seed, 1)), sy = q * (0.7 + 0.3 * hash(seed, 2)), sz = q, cy = 0, lat = 8, lon = 12, moss = 0.2, dust = 0.1, tile = 12, loose = true })
  return B
end

-- ---- its family (user: "check the other rock smash rock models as well") ----------------------------------------------
-- a stone put somewhere: g as M.body's, at (x, y, z), turned
local function stoneAt(B, sk, seed, x, y, z, turn, g, planes)
  local T = { v = {}, n = 0 }
  M.body(T, sk, seed, M.shape(seed, planes or 8, false, g.cut), g)
  local c, s = cos(turn or 0), sin(turn or 0)
  local V, O = T.v, B.v
  for i = 0, T.n - 12, 12 do
    local px, pz, nx, nz = V[i + 1], V[i + 3], V[i + 10], V[i + 12]
    local k = B.n + i
    O[k + 1], O[k + 2], O[k + 3] = x + c * px + s * pz, y + V[i + 2], z - s * px + c * pz
    for q = 4, 9 do O[k + q] = V[i + q] end
    O[k + 10], O[k + 11], O[k + 12] = c * nx + s * nz, V[i + 11], -s * nx + c * nz
  end
  B.n = B.n + T.n
end

-- a fall of rock w wide, d deep, h high: big ones below, smaller above, chips before it; a splintered beam caught in it
function M.slideBuf(sk, seed, w, d, h)
  local B = Models.buf()
  -- (blocks of every size thrown together: the big ones low, each turned its own way, none in a row with the next)
  local n = 26
  for i = 1, n do
    local u = (i - 0.5) / n
    local lvl = u ^ 0.8 -- 0 at the foot .. 1 at the top
    local size = h * (0.27 - 0.15 * lvl) * (0.75 + 0.6 * hash(seed, i, 1))
    local half = w / 2 * (1 - 0.30 * lvl) - size * 0.6
    local x = (((i * 0.618034) % 1) * 2 - 1) * max(0, half) + (hash(seed, i, 2) - 0.5) * size * 0.7
    local y = lvl * (h - size * 0.7) + (hash(seed, i, 3) - 0.5) * size * 0.35
    local z = d * 0.32 * (1 - lvl) * (hash(seed, i, 4) * 1.6 - 0.5)
    stoneAt(B, sk, seed + i * 17, x, y, z, hash(seed, i, 5) * 6.28,
      { sx = size * (0.95 + 0.5 * hash(seed, i, 6)), sy = size * (0.62 + 0.4 * hash(seed, i, 7)), sz = size * (0.8 + 0.35 * hash(seed, i, 8)), cy = 0, lat = 9, lon = 14, moss = 0, dust = 0.9, loose = true, tile = 24, cut = 0.56 }, 7)
  end
  for i = 1, 14 do
    local s = 0.7 + 1.3 * hash(seed, 50 + i) ^ 2
    L.chunk(B, sk, (hash(seed, 60 + i) - 0.5) * w * 1.05, 0.05, d * 0.45 + 4.5 * hash(seed, 70 + i), s, seed + i, { 215, 206, 192 })
  end
  B.extra = Models.buf()
  local E = B.extra
  local function beam(x0, y0, z0, x1, y1, z1, t)
    local dx, dy, dz = x1 - x0, y1 - y0, z1 - z0
    local ux, uy, uz = unit(dy, -dx, 0)
    local vx, vy, vz = unit(dy * uz - dz * uy, dz * ux - dx * uz, dx * uy - dy * ux)
    local C = {}
    for e = 0, 1 do for k = 1, 4 do
      local a, b = (k == 1 or k == 4) and -t or t, k < 3 and -t or t
      local o = e == 1 and (hash(seed, k) - 0.5) * 5 or 0 -- (a torn end)
      C[e * 4 + k] = { x0 + dx * e + ux * a + vx * b + dx / max(1, abs(dx)) * o, y0 + dy * e + uy * a + vy * b, z0 + dz * e + uz * a + vz * b }
    end end
    for k = 1, 4 do
      local j = k % 4 + 1
      local cc = k % 2 == 0 and { 122, 92, 62 } or { 96, 71, 48 }
      L.quad(E, nil, C[k], C[j], C[4 + j], C[4 + k], cc, cc, cc, cc)
    end
    L.quad(E, nil, C[5], C[6], C[7], C[8], { 178, 142, 100 }, { 178, 142, 100 }, { 178, 142, 100 }, { 178, 142, 100 })
  end
  beam(-w * 0.44, 1.5, d * 0.35, w * 0.10, h * 0.80, d * 0.10, 1.5)
  beam(w * 0.46, 1.0, d * 0.42, w * 0.16, h * 0.42, d * 0.25, 1.2)
  return B
end

-- drifted snow / sand: a wind-smoothed mound with a sharp crest and ripples, no hard edge at its foot (plain colours)
function M.moundBuf(seed, w, d, h, col, col2)
  local B = Models.buf()
  -- rings from the crest out to a soft, uneven hem that runs under the ground
  local nr, na = 13, 40
  local P = {}
  for i = 0, nr do
    P[i] = {}
    for j = 0, na do
      local q, a = i / nr, (j % na) / na * 2 * pi
      local hem = 1 + 0.16 * (vnoise(sin(a) * 1.6 + 9, 4, cos(a) * 1.6 + 9, seed) - 0.5) + 0.05 * sin(a * 5 + seed)
      local u, v = sin(a) * q * hem, cos(a) * q * hem
      local k = max(0, 1 - q)
      local fall = k * k * (3 - 2 * k) -- (a heap's round top and running foot)
      local y = h * fall * (0.90 + 0.22 * (vnoise(u * 2 + 9, 3, v * 2 + 9, seed) - 0.5))
      local ridge = max(0, 1 - abs(v - 0.08 - 0.16 * sin(u * 2.4 + seed)) * 3)
      y = y + h * 0.10 * ridge * min(1, k * 2.5) * min(1, q * 5)
      y = y + 0.20 * sin((v * d * 0.5 + 0.8 * sin(u * 5 + seed)) * 1.35) * min(1, k * 4)
      if i == nr then y = -0.6 end
      P[i][j] = { u * w / 2 * 1.16, y, v * d / 2 * 1.16 }
    end
  end
  local function nrm(i, j)
    local a, b = P[min(nr, i + 1)][j], P[max(0, i - 1)][j]
    local c, e = P[max(1, i)][(j + 1) % na], P[max(1, i)][(j - 1) % na]
    local ux, uy, uz, vx, vy, vz = a[1] - b[1], a[2] - b[2], a[3] - b[3], c[1] - e[1], c[2] - e[2], c[3] - e[3]
    local x, y, z = unit(uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx)
    if y < 0 then x, y, z = -x, -y, -z end
    if i == 0 then return { 0, 1, 0 } end
    return { x, y, z }
  end
  for i = 0, nr - 1 do for j = 0, na - 1 do
    for _, t in ipairs({ { i, j, i + 1, j, i + 1, j + 1 }, { i, j, i + 1, j + 1, i, j + 1 } }) do
      if not (i == 0 and t[3] == i) or t[5] ~= i then
        for k = 1, 5, 2 do
          local p, n = P[t[k]][t[k + 1]], nrm(t[k], t[k + 1] % na)
          local s = 0.80 + 0.20 * n[2] + 0.05 * (vnoise(p[1] * 0.7 + 50, 2, p[3] * 0.7 + 50, seed) - 0.5)
          local m = max(0, min(1, p[2] / h * 1.3))
          put(B, p, 0, 0, { min(255, (col2[1] + (col[1] - col2[1]) * m) * s), min(255, (col2[2] + (col[2] - col2[2]) * m) * s), min(255, (col2[3] + (col[3] - col2[3]) * m) * s) }, n)
        end
      end
    end
  end end
  return B
end

-- the ROCK CLIMB face: w wide, h high, its front about z = 0: strata that step in and out, upright joints, ledges to climb by
-- (worn pale on top), a broken lip, scree at its foot
function M.faceBuf(sk, seed, w, h)
  local B = Models.buf()
  B.extra = Models.buf()
  local W = w + 10
  local nx, ny = max(10, floor(W / 1.9)), max(8, floor(h / 1.7))
  local function depth(x, y)
    local bend = 2.2 * vnoise(x * 0.06 + 40, 1, 7, seed)
    local layer = (y + bend) / 7.5
    local f = layer - floor(layer)
    local lay = (hash(seed, floor(layer)) - 0.5) * 2.4 -- (each bed its own depth)
    local under = f < 0.16 and -0.9 * (1 - f / 0.16) or 0 -- (the soft seam under it, washed out)
    local joint = abs(((x + 3 * vnoise(1, y * 0.08 + 30, 5, seed)) / 11 + hash(seed, floor(layer), 3)) % 1 - 0.5)
    local j = joint < 0.05 and -1.0 * (1 - joint / 0.05) or 0
    return lay + under + j + 1.5 * (vnoise(x * 0.16 + 9, y * 0.16 + 9, 3, seed) - 0.5) + 0.7 * (vnoise(x * 0.5 + 9, y * 0.5 + 9, 3, seed) - 0.5), (under + j)
  end
  local P = {}
  for i = 0, nx do
    P[i] = {}
    for j = 0, ny do
      local x, y = (i / nx - 0.5) * W, j / ny * h
      local d, dark = depth(x, y)
      local e = max(0, abs(x) / (W / 2) - 0.82) / 0.18 -- (the ends turn back into the rock)
      local top = j == ny and -0.8 or 0
      P[i][j] = { x + (hash(seed, i, j) - 0.5) * 0.5, y + (j > 0 and j < ny and (hash(seed, i, j + 50) - 0.5) * 0.5 or 0) + (j == ny and (hash(seed, i, 3) - 0.35) * 1.2 or 0), -0.6 + d - 7 * e * e + top, dark }
    end
  end
  local function face(a, b, c)
    local ux, uy, uz, vx, vy, vz = b[1] - a[1], b[2] - a[2], b[3] - a[3], c[1] - a[1], c[2] - a[2], c[3] - a[3]
    local fx, fy, fz = unit(uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx)
    if fz < 0 then fx, fy, fz = -fx, -fy, -fz end
    for _, p in ipairs({ a, b, c }) do
      local s = (0.60 + 0.34 * min(1, p[2] / (h * 0.7))) * (0.95 + 0.1 * vnoise(p[1] * 0.2 + 9, p[2] * 0.2 + 9, 8, seed)) * (1 + max(-0.5, p[4] * 0.42))
      local col = { 250 * s, 244 * s, 236 * s }
      local dust = max(0, fy - 0.35) * 0.9
      for q, v in ipairs({ 255, 246, 226 }) do col[q] = col[q] + (v - col[q]) * min(0.6, dust) end
      local m = max(0, vnoise(p[1] * 0.13 + 70, p[2] * 0.13 + 70, 4, seed) - 0.62) * 2.6
      for q, v in ipairs({ 132, 158, 90 }) do col[q] = col[q] + (v * s - col[q]) * min(0.6, m) end
      local u, v = uvAt(sk, { 0, 0, 1 }, p[1], p[2], p[3], 30)
      put(B, p, u, v, col, { fx, fy, fz })
    end
  end
  for i = 0, nx - 1 do for j = 0, ny - 1 do
    local a, b, c, d = P[i][j], P[i + 1][j], P[i + 1][j + 1], P[i][j + 1]
    if (i + j) % 2 == 0 then face(a, b, c); face(a, c, d) else face(a, b, d); face(b, c, d) end
  end end
  -- the lip runs back onto the ledge
  for i = 0, nx - 1 do
    local a, b = P[i][ny], P[i + 1][ny]
    local c, d = { b[1], h, -11 }, { a[1], h, -11 }
    for _, t in ipairs({ { a, b, c }, { a, c, d } }) do for _, p in ipairs(t) do local u, v = uvAt(sk, { 0, 1, 0 }, p[1], p[2], p[3], 30); put(B, p, u, v, { 246, 238, 224 }, { 0, 1, 0 }) end end
  end
  -- the ledges: left, right, left ...
  local steps = max(2, floor(h / 6))
  for i = 0, steps - 1 do
    local y = (i + 0.35) * h / steps
    local x = (i % 2 == 0 and -4.6 or 4.6) + (hash(seed, i, 71) - 0.5) * 2
    stoneAt(B, sk, seed + 200 + i, x, y, 0.6, (hash(seed, i, 72) - 0.5) * 0.5, { sx = 4.6 + 1.2 * hash(seed, i, 73), sy = 1.25, sz = 2.7, cy = 0, lat = 8, lon = 14, dust = 1.3, moss = 0.2, tile = 16 }, 9)
  end
  for i = 1, 16 do
    local s = 0.7 + 1.8 * hash(seed, 80 + i) ^ 2
    L.chunk(B, sk, (hash(seed, 90 + i) - 0.5) * W, 0.05, 2 + 4.5 * hash(seed, 100 + i), s, seed + i, { 214, 205, 192 })
  end
  return B
end

-- the obstacles' models by kind (HmModels.model asks first) | nil = its own
local SNOW, SNOW2 = { 250, 252, 255 }, { 196, 212, 232 }
local SAND, SAND2 = { 236, 204, 150 }, { 214, 178, 126 }
function M.kind(f, kind, a)
  if not M.ON or not f then return nil end
  local w, d, h = type(a) == "table" and a[1] or nil, type(a) == "table" and a[2] or nil, type(a) == "table" and a[3] or nil
  local key, build, plain
  if kind == "climb" then
    if type(a) ~= "table" then w, h = tonumber(a) or 48, 60 else w, h = a[1] or 48, a[2] or 60 end
    key, build = ("climb/%g/%g"):format(w, h), function(sk) return M.faceBuf(sk, floor(w * 7 + h * 3), w, h) end
  elseif kind == "tp_rubble" then
    w, d, h = w or 44, d or 16, h or 30
    key, build = ("rubble/%g/%g/%g"):format(w, d, h), function(sk) return M.slideBuf(sk, floor(w * 5 + d * 3 + h), w, d, h) end
  elseif kind == "tp_snow_pile" or kind == "tp_sand_mound" or kind == "tp_sand_drift" then
    local snow = kind == "tp_snow_pile"
    w, d, h = w or (snow and 26 or 30), d or (snow and 26 or 24), h or 18
    key, plain = ("%s/%g/%g/%g"):format(kind, w, d, h), function() return M.moundBuf(floor(w * 5 + d * 3 + h), w, d, h, snow and SNOW or SAND, snow and SNOW2 or SAND2) end
  end
  if build then
    local ok, m = pcall(L.model, f, "smash2k/" .. key, build, nil, M.stone(f))
    if not ok then M.stats.err = tostring(m) end
    return ok and m and m.mesh and m or nil
  elseif plain then
    if f.smash2Room ~= f.room then f.smash2, f.smash2Room = {}, f.room end
    if f.smash2[key] then return f.smash2[key] end
    local ok, m = pcall(function()
      local B = plain()
      local lo, hi = Models.bounds(B)
      local mesh, why = Models.mesh(B)
      return mesh and { rec = { file = "plus_hm:smash2k/" .. key, name = "plus_hm:smash2k/" .. key, archive = "plus", plus = true, bmin = lo, bmax = hi, lights = Models.LIGHTS }, mesh = mesh, err = why, clips = {}, speeds = {} }
    end)
    if not ok then M.stats.err = tostring(m); return nil end
    f.smash2[key] = m
    return m
  end
  return nil
end

-- the stone it is cut from
function M.stone(f)
  local sk = L.skin(f)
  if sk then return sk end
  return M.plainStone(f)
end
function M.plainStone(f)
  if f and f._smashSkinRoom ~= f.room then
    local ok, s = pcall(require("src.colosseum.plus.hm.HmDress").resolve, f, M.SKIN)
    f._smashSkinRoom, f._smashSkin = f.room, ok and s or false
  end
  return f and f._smashSkin or nil
end

-- the model for an obstacle (HmObstacles.makeActor) | nil
-- the ground round an obstacle, in its own turned axes, from its foot (a slope, a step: at most 4 u either way)
function M.groundOf(f, o)
  if not (o and f and f.coll and f.coll.floorAt) then return nil end
  local r = math.rad(o.def and o.def.f or 0)
  local c, s = cos(r), sin(r)
  local base = o.y or 0
  return function(x, z)
    local ok, y = pcall(f.coll.floorAt, f.coll, o.x + c * x + s * z, o.z - s * x + c * z, base + 6, 0)
    return ok and y and max(-4, min(4, y - base)) or 0
  end
end
function M.model(f, id, o)
  if not M.ON then return nil end
  local sd = L.seedOf(id)
  local ok, m = pcall(L.model, f, "smash2/" .. sd, function(sk) return M.rockBuf(sk, sd, M.groundOf(f, o)) end, nil, M.stone(f))
  if not ok then M.stats.err = tostring(m); return nil end
  M.stats.built = M.stats.built + 1
  return m
end

-- ---- broken ---------------------------------------------------------------------------------------------------------
M.PIECES = 11
function M.burst(st, o)
  local f = st and st.f
  if not (M.ON and f and f.npcs and o and o.x) then return false end
  local FA = require("src.colosseum.field.FieldActor")
  local sk = M.stone(f)
  local sd = L.seedOf(o.id)
  local y0 = o.actor and o.actor.y or o.y or 0
  local s = { f = f, t = 0, list = {}, y0 = y0 }
  for i = 1, M.PIECES do
    local kind = i % 5
    local q = i <= 3 and 3.1 or i <= 7 and 2.0 or 1.25
    local ok, m = pcall(L.model, f, ("smash2p/%d/%.2f"):format(kind, q), function(k) return M.pieceBuf(k, 900 + kind * 17, q) end, nil, sk)
    if ok and m and m.mesh then
      local a = i * 2.39996 + hash(sd, i) * 0.7
      local h = 2 + 8.5 * ((i * 0.618) % 1)
      local v = 26 + 46 * hash(sd, i, 2)
      local act = FA.new(m, nil, o.x + sin(a) * 4, y0 + h, o.z + cos(a) * 4, 0)
      act.radius = -4
      local e = { a = act, q = q, vx = sin(a) * v, vy = 34 + 40 * hash(sd, i, 3), vz = cos(a) * v, yaw = a, p = 0, wy = (hash(sd, i, 4) - 0.5) * 12, wp = 5 + 9 * hash(sd, i, 5), b = 0, sc = 1 }
      act.world = function(self) return require("src.colosseum.follow.Follow").matrix(self.x, self.y, self.z, 0, e.yaw, e.p, 0, e.sc, 1, 1, 0) end
      f.npcs[#f.npcs + 1] = act
      s.list[#s.list + 1] = e
    end
  end
  -- its rubble stays until the room is left
  local ok, m = pcall(L.model, f, "smash2r/" .. sd, function(k) local B = Models.buf(); local g = M.groundOf(f, o); M.rubble(B, k, sd, false, 2.5, g); M.rubble(B, k, sd + 7, false, 6.5, g); return B end, nil, sk)
  if ok and m and m.mesh then
    local act = FA.new(m, nil, o.x, y0, o.z, o.def and o.def.f or 0)
    act.radius = -4
    f.npcs[#f.npcs + 1] = act
  end
  M.flying = M.flying or {}
  table.insert(M.flying, s)
  M.stats.broken = M.stats.broken + 1
  return true
end

-- pure: one piece, one step
function M.fly(e, y0, dt, t)
  local a = e.a
  if e.b < 3 then
    e.vy = e.vy - M.GRAVITY * dt
    a.x, a.y, a.z = a.x + e.vx * dt, a.y + e.vy * dt, a.z + e.vz * dt
    e.yaw, e.p = e.yaw + e.wy * dt, e.p + e.wp * dt
    local ground = y0 + e.q * 0.55
    if a.y < ground and e.vy < 0 then
      a.y, e.b = ground, e.b + 1
      e.vy = -e.vy * 0.34
      e.vx, e.vz, e.wy, e.wp = e.vx * 0.5, e.vz * 0.5, e.wy * 0.5, e.wp * 0.45
    end
  end
  local left = M.LIFE - t
  e.sc = left < 0.45 and max(0.01, left / 0.45) or 1
end

function M.update(dt)
  local F = M.flying
  if not F or not F[1] then return end
  dt = min(dt or 0, 0.05)
  for k = #F, 1, -1 do
    local s = F[k]
    s.t = s.t + dt
    for _, e in ipairs(s.list) do M.fly(e, s.y0, dt, s.t) end
    if s.t >= M.LIFE then
      local gone = {}
      for _, e in ipairs(s.list) do gone[e.a] = true end
      local n = s.f.npcs or {}
      for i = #n, 1, -1 do if gone[n[i]] then table.remove(n, i) end end
      table.remove(F, k)
    end
  end
end

return M
