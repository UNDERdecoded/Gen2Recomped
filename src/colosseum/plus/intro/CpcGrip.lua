-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: FEET THAT GRIP THE GROUND (cpcanim3). The user (2026-12-29): "implement better walking animations for
-- every follower pokemon as well as the cutscene pokemon animations". The battle clips slide a standing POKeMON's feet over the
-- ground (they were made for a turntable), and a shot's own shove (a lunge, a blow) carries the feet along. This is the last
-- step of the pose (CpcAct.apply): the clip keeps the body, the feet keep their spots:
--   * a foot that stands low is HELD where it came down; hip and knee reach for it, the sole keeps the clip's own turn;
--   * when the body has gone too far from it, or the clip lifts it, it lets go: a short catching step to where the clip wants it
--     (at most half the feet at once: the others drag), then it holds again;
--   * a falling one (faint) takes no steps: its feet only drag as far as the legs give way.
-- Off (M.ON = false, env CPCANIM3=0) = the clip's own feet, as before. Numbers only, ours. Nothing is built per frame.

local M = {}
M.ON = not (os and os.getenv and os.getenv("CPCANIM3") == "0")
M.ON5 = not (os and os.getenv and os.getenv("CPCANIM5") == "0") -- cpcanim5: paws kept near their own places (home), soles laid flat (flat), named feet (feet)
M.stats = { locks = 0, steps = 0, solves = 0 }
local sin, cos, abs, max, min, pi, sqrt, exp, acos = math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.sqrt, math.exp, math.acos
local atan2 = math.atan2 or math.atan
local huge = math.huge

-- shares of the leg's length: a foot this low stands / this high has left; it lets go when it is held this far from the clip's
-- own spot; a catching step's lift. STEP = its time (s) for a 16-unit body
M.LOW, M.HIGH, M.FAR, M.LIFT, M.STEP = 0.10, 0.20, 0.38, 0.13, 0.17

function M.new(A)
  local v = A.g and A.g.v2
  if not (A.legged and v and v.legs) then return nil end
  local G = { L = 0 }
  for _, q in ipairs(v.legs) do
    if not q.stub and q.foot ~= q.hip then
      G[#G + 1] = { q = q, on = false, x = 0, z = 0, ox = 0, oz = 0, ax = 0, az = 0, lift = 0, st = nil, px = nil, pz = nil, mx = 0, my = 0, mz = 0 }
      G.L = max(G.L, q.reach or 0)
    end
  end
  -- cpcanim5: feet the followers' rig takes for stubs (REGICE: a spike on a hip), named by hand: one stiff piece from hip to point
  local own = A.own or {}
  if M.ON5 and #G == 0 and own.feet then
    for i, p in ipairs(own.feet) do
      local l = v.legs[i]
      if l and l.hip and A.rig.ends[p[1]] and p[2] <= A.rig.ends[p[1]] then
        local q = { hip = p[1], foot = p[2], last = A.rig.ends[p[1]], sole = 0, reach = max(1, l.hy or 0), part = {} }
        for j = q.hip, q.last do q.part[j] = 1 end
        G[#G + 1] = { q = q, on = false, x = 0, z = 0, ox = 0, oz = 0, ax = 0, az = 0, lift = 0, st = nil, px = nil, pz = nil, mx = 0, my = 0, mz = 0 }
        G.L = max(G.L, q.reach)
      end
    end
  end
  if M.ON5 then G.home, G.flat, G.far, G.up = own.home, own.flat, own.far, own.lift end -- cpcanim5
  if #G < 2 or G.L <= 0 then return nil end
  return G
end
function M.reset(G)
  if not G then return end
  for i = 1, #G do local f = G[i]; f.on, f.st, f.px, f.ox, f.oz, f.lift, f.mx, f.my, f.mz = false, nil, nil, 0, 0, 0, 0, 0, 0; f.fl = 0 end -- cpcanim5: + fl
end

local C = {} -- the drawn matrix, less its height
-- one frame's targets. m = the shot's matrix (model -> world), m2 / s = the placed feet's one and its share, fall = no steps
function M.step(sk, G, m, m2, s, dt, H, k, fall, px, pz)
  local W = sk.world
  for i = 1, 12 do C[i] = m[i] end
  if px then C[4], C[12] = C[4] - (m[1] * px + m[3] * pz), C[12] - (m[9] * px + m[11] * pz) end
  if m2 and s > 0.002 then for i = 1, 12 do C[i] = C[i] + (m2[i] - C[i]) * s end end
  local n = #G
  local L = G.L * k
  -- the feet's heights over the lowest one
  local lo, busy = huge, 0
  for i = 1, n do
    local f = G[i]
    local w = W[f.q.foot]
    local x, y, z = w[4], w[8], w[12]
    f.wx = C[1] * x + C[2] * y + C[3] * z + C[4]
    f.wz = C[9] * x + C[10] * y + C[11] * z + C[12]
    f.h = C[5] * x + C[6] * y + C[7] * z - f.q.sole * k
    if f.h < lo then lo = f.h end
    if f.st then busy = busy + 1 end
  end
  local hm = not fall and G.home or 0 -- cpcanim5: a clip that bunches the paws under the body (RAIKOU's attack) keeps them nearer their own places
  for i = 1, n do
    local f = G[i]
    f.jx, f.jz = 0, 0
    if hm > 0 then
      local kh = hm * max(0, 1 - (f.h - lo) / (0.45 * L)) -- (a raised paw is the clip's)
      local x, z = f.q.ix + (px or 0), f.q.iz + (pz or 0)
      f.jx, f.jz = (C[1] * x + C[3] * z + C[4] - f.wx) * kh, (C[9] * x + C[11] * z + C[12] - f.wz) * kh
      f.wx, f.wz = f.wx + f.jx, f.wz + f.jz
    end
  end
  local FAR = G.far or M.FAR -- cpcanim5
  local cap = max(1, math.floor(n / 2))
  local T = M.STEP * max(0.8, min(1.7, sqrt(H / 16)))
  for i = 1, n do
    local f = G[i]
    local h = f.h - lo
    if f.px and (f.wx - f.px) ^ 2 + (f.wz - f.pz) ^ 2 > (1.5 * L) ^ 2 then f.on, f.st, f.ox, f.oz = false, nil, 0, 0 end -- (a jump of the shot's own)
    f.px, f.pz = f.wx, f.wz
    f.lift = 0
    if f.st then
      f.st = f.st + dt / T
      if f.st >= 1 then f.st, f.on, f.ox, f.oz = nil, false, 0, 0; busy = busy - 1
      else
        local e = 1 - f.st * f.st * (3 - 2 * f.st)
        f.ox, f.oz = f.ax * e, f.az * e
        f.lift = (G.up or M.LIFT) * L * --[[ cpcanim5: up ]] sin(pi * f.st) * min(1, sqrt(f.ax * f.ax + f.az * f.az) / (0.25 * L))
      end
    end
    if not f.st then
      if f.on and h > M.HIGH * L then f.on = false end
      if not f.on and h < M.LOW * L then f.on, f.x, f.z = true, f.wx + f.ox, f.wz + f.oz; M.stats.locks = M.stats.locks + 1 end
      if f.on then
        f.ox, f.oz = f.x - f.wx, f.z - f.wz
        local d = sqrt(f.ox * f.ox + f.oz * f.oz)
        if d > FAR * L then -- cpcanim5
          if not fall and busy < cap then
            f.st, f.ax, f.az = 0, f.ox, f.oz; busy = busy + 1; M.stats.steps = M.stats.steps + 1
          else -- (the others drag)
            local c = FAR * L / d -- cpcanim5
            f.ox, f.oz = f.ox * c, f.oz * c
            f.x, f.z = f.wx + f.ox, f.wz + f.oz
          end
        end
      else
        local e = exp(-13 * dt)
        f.ox, f.oz = f.ox * e, f.oz * e
      end
    end
    -- into the model
    local kk = 1 / (k * k)
    if G.flat then -- cpcanim5: a planted paw lies on its sole, at the level of the lowest one (the clip leaves it on its toes)
      local on = (f.on and not f.st and not fall) and G.flat or 0
      f.fl = (f.fl or 0) + (on - (f.fl or 0)) * (1 - exp(-16 * dt))
      f.lift = f.lift - h * f.fl
    end
    local ox, oz = f.ox + f.jx, f.oz + f.jz -- cpcanim5
    f.mx = (C[1] * ox + C[5] * f.lift + C[9] * oz) * kk
    f.my = (C[2] * ox + C[6] * f.lift + C[10] * oz) * kk
    f.mz = (C[3] * ox + C[7] * f.lift + C[11] * oz) * kk
  end
end

-- the legs reach: thigh and shin turn, the foot is carried over with its own turn kept
local R1, R2, R3, TMP = {}, {}, {}, {}
local function rot(o, x, y, z, a, px, py, pz)
  local c, s = cos(a), sin(a)
  local t = 1 - c
  o[1], o[2], o[3] = t * x * x + c, t * x * y - s * z, t * x * z + s * y
  o[5], o[6], o[7] = t * x * y + s * z, t * y * y + c, t * y * z - s * x
  o[9], o[10], o[11] = t * x * z - s * y, t * y * z + s * x, t * z * z + c
  o[4] = px - (o[1] * px + o[2] * py + o[3] * pz)
  o[8] = py - (o[5] * px + o[6] * py + o[7] * pz)
  o[12] = pz - (o[9] * px + o[10] * py + o[11] * pz)
  return o
end
local function cl(x) return x < -1 and -1 or (x > 1 and 1 or x) end
-- cpcanim5: the foot (part 3) turned about its ankle toward the way it lies while the body stands still (F, CpcAct.setup), by the share s
local function flatten(W, q, F, s, mul)
  local w = W[q.foot]
  local a1, a2, a3 = sqrt(w[1] ^ 2 + w[5] ^ 2 + w[9] ^ 2), sqrt(w[2] ^ 2 + w[6] ^ 2 + w[10] ^ 2), sqrt(w[3] ^ 2 + w[7] ^ 2 + w[11] ^ 2)
  local b1, b2, b3 = sqrt(F[1] ^ 2 + F[5] ^ 2 + F[9] ^ 2), sqrt(F[2] ^ 2 + F[6] ^ 2 + F[10] ^ 2), sqrt(F[3] ^ 2 + F[7] ^ 2 + F[11] ^ 2)
  local k1, k2, k3 = a1 * b1, a2 * b2, a3 * b3
  if min(k1, k2, k3) < 1e-9 then return end
  k1, k2, k3 = 1 / k1, 1 / k2, 1 / k3
  local r11 = F[1] * w[1] * k1 + F[2] * w[2] * k2 + F[3] * w[3] * k3
  local r22 = F[5] * w[5] * k1 + F[6] * w[6] * k2 + F[7] * w[7] * k3
  local r33 = F[9] * w[9] * k1 + F[10] * w[10] * k2 + F[11] * w[11] * k3
  local r32 = F[9] * w[5] * k1 + F[10] * w[6] * k2 + F[11] * w[7] * k3
  local r23 = F[5] * w[9] * k1 + F[6] * w[10] * k2 + F[7] * w[11] * k3
  local r13 = F[1] * w[9] * k1 + F[2] * w[10] * k2 + F[3] * w[11] * k3
  local r31 = F[9] * w[1] * k1 + F[10] * w[2] * k2 + F[11] * w[3] * k3
  local r21 = F[5] * w[1] * k1 + F[6] * w[2] * k2 + F[7] * w[3] * k3
  local r12 = F[1] * w[5] * k1 + F[2] * w[6] * k2 + F[3] * w[7] * k3
  local an = acos(cl((r11 + r22 + r33 - 1) / 2))
  local sn = 2 * sin(an)
  if an < 0.01 or sn < 1e-3 then return end
  rot(R1, (r32 - r23) / sn, (r13 - r31) / sn, (r21 - r12) / sn, min(an, 1.1) * s, w[4], w[8], w[12])
  for j = q.foot, q.last do
    local m = W[j]
    if m and q.part[j] == 3 then
      mul(TMP, R1, m)
      for c = 1, 12 do m[c] = TMP[c] end
    end
  end
end
function M.apply(sk, G)
  local W = sk.world
  local mul = sk.mul34 or require("src.colosseum.Skeleton").mul34
  local any = false
  local eps = 0.004 * G.L
  for i = 1, #G do
    local f = G[i]
    local q = f.q
    if abs(f.mx) + abs(f.my) + abs(f.mz) > eps then
      local hw, fw = W[q.hip], W[q.foot]
      local hx, hy, hz = hw[4], hw[8], hw[12]
      local fx, fy, fz = fw[4], fw[8], fw[12]
      local x0, y0, z0 = fx, fy, fz
      local dx, dy, dz = fx + f.mx - hx, fy + f.my - hy, fz + f.mz - hz
      local d = max(1e-5, sqrt(dx * dx + dy * dy + dz * dz))
      local knee
      if q.knee then
        local kw = W[q.knee]
        local kx, ky, kz = kw[4], kw[8], kw[12]
        local ax, ay, az, bx, by, bz = hx - kx, hy - ky, hz - kz, fx - kx, fy - ky, fz - kz
        local la, lb = sqrt(ax * ax + ay * ay + az * az), sqrt(bx * bx + by * by + bz * bz)
        if la > 1e-4 and lb > 1e-4 then
          local dd = max(abs(la - lb) * 1.05, min(0.998 * (la + lb), d))
          local c0 = acos(cl((ax * bx + ay * by + az * bz) / (la * lb)))
          local c1 = acos(cl((la * la + lb * lb - dd * dd) / (2 * la * lb)))
          local nx, ny, nz = ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
          local nl = sqrt(nx * nx + ny * ny + nz * nz)
          if nl < 0.06 * la * lb then -- (a straight leg: the model's own way to fold)
            nx, ny, nz = -(hw[1] * q.nx + hw[2] * q.ny + hw[3] * q.nz), -(hw[5] * q.nx + hw[6] * q.ny + hw[7] * q.nz), -(hw[9] * q.nx + hw[10] * q.ny + hw[11] * q.nz)
            nl = sqrt(nx * nx + ny * ny + nz * nz)
          end
          knee = rot(R2, nx / nl, ny / nl, nz / nl, c1 - c0, kx, ky, kz)
          fx, fy, fz = R2[1] * x0 + R2[2] * y0 + R2[3] * z0 + R2[4], R2[5] * x0 + R2[6] * y0 + R2[7] * z0 + R2[8], R2[9] * x0 + R2[10] * y0 + R2[11] * z0 + R2[12]
        end
      end
      local gx, gy, gz = fx - hx, fy - hy, fz - hz
      local gl = max(1e-5, sqrt(gx * gx + gy * gy + gz * gz))
      gx, gy, gz = gx / gl, gy / gl, gz / gl
      dx, dy, dz = dx / d, dy / d, dz / d
      local X, Y, Z = gy * dz - gz * dy, gz * dx - gx * dz, gx * dy - gy * dx
      local sl = sqrt(X * X + Y * Y + Z * Z)
      if sl > 1e-6 then rot(R1, X / sl, Y / sl, Z / sl, atan2(sl, gx * dx + gy * dy + gz * dz), hx, hy, hz) else rot(R1, 1, 0, 0, 0, hx, hy, hz) end
      if knee then mul(R3, R1, R2) end
      local tx, ty, tz = hx + dx * gl - x0, hy + dy * gl - y0, hz + dz * gl - z0
      for j = q.hip, q.last do
        local w, p = W[j], q.part[j]
        if w then
          if p == 3 then w[4], w[8], w[12] = w[4] + tx, w[8] + ty, w[12] + tz
          else
            mul(TMP, (p == 2 and knee) and R3 or R1, w)
            for c = 1, 12 do w[c] = TMP[c] end
          end
        end
      end
      any = true
      M.stats.solves = M.stats.solves + 1
    end
    if (f.fl or 0) > 0.02 and f.F then flatten(W, q, f.F, f.fl, mul); any = true end -- cpcanim5
  end
  return any
end

return M
