-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: A SERPENT OF THE SKY, STRETCHED OUT (cpcanim4). RAYQUAZA's battle clips keep it wound into a tight coil
-- (made for a turntable): in the montage it crossed the sky as a crumpled knot of blocks. Its body is laid on a curve of our own
-- here, last thing in the pose (CpcAct.apply), before the wings:
--   * flying: long behind the head, a slow side-to-side wave running to the tail, wider toward its end; a turn bends the whole
--     body after the head, a climb and a dive too;
--   * hovering: the neck up, the body hanging in one open S, the tail lifted and swinging;
--   * attacking / hit: the clip keeps the head and arms and a share of the body.
-- In its pod (the manifest) and in the rooms of the game it stays coiled. The body's length is the model's own (measured on its
-- idle at run time), every piece keeps its size. Off: M.ON = false (env CPCANIM4=0). Numbers only, ours; nothing built per frame.

local M = {}
M.ON = not (os and os.getenv and os.getenv("CPCANIM4") == "0")
M.stats = { made = 0, err = nil }
local sin, cos, abs, max, min, pi, sqrt, exp, acos = math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.sqrt, math.exp, math.acos
local TAU = 2 * pi
local function clamp(x, a, b) return x < a and a or (x > b and b or x) end
local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end

-- by national dex: body = its joints from the head to the tail (the rig keeps them side by side, not in a chain), hub = the one
-- that stays where the clip has it (the arms' piece)
M.KIND = { [384] = { body = { 4, 25, 26, 27, 44, 45, 47, 46, 48, 49, 16, 17, 18, 19, 20, 21, 22, 23 }, hub = 27 } }
-- the curve, by the share u of the way from the hub to the tail: pitch (rad, + = its front end higher), wave (rad at the hub, + at the
-- tail), waves on the body, their pace (a second)
M.FLY = { neck = 0.22, p = { { 0, 0.16 }, { 0.5, 0.04 }, { 1, -0.06 } }, w0 = 0.12, w1 = 0.62, n = 1.15, hz = 0.62 }
M.HOVER = { neck = 0.75, p = { { 0, 1.0 }, { 0.3, 0.55 }, { 0.62, -0.1 }, { 1, -0.55 } }, w0 = 0.12, w1 = 0.7, n = 0.9, hz = 0.3 }

local function key(P, u)
  for i = 2, #P do
    if u <= P[i][1] then return P[i - 1][2] + (P[i][2] - P[i - 1][2]) * smooth(P[i - 1][1], P[i][1], u) end
  end
  return P[#P][2]
end

-- sk posed on its idle: the pieces' lengths, and each piece's own way along and way up (in its joint's axes)
function M.new(A, sk, pose)
  local K = M.KIND[A.dex or 0]
  if not K then return nil end
  for _, j in ipairs(K.body) do if j > sk.n then return nil end end
  if pose then pose() end
  local W = sk.world
  local n = #K.body
  local s = { K = K, n = n, len = {}, tl = {}, dl = {}, x = {}, y = {}, z = {}, u = {}, w = 0, ph = 0, fly = 0, bend = 0, amp = 1 }
  for i = 1, n do
    local q = W[K.body[i]]
    if K.body[i] == K.hub then s.hub = i end
    if i < n then local c = W[K.body[i + 1]]; s.len[i] = sqrt((c[4] - q[4]) ^ 2 + (c[8] - q[8]) ^ 2 + (c[12] - q[12]) ^ 2) end
    s.tl[i], s.dl[i] = K.way or { 1, 0, 0 }, K.back or { 0, 1, 0 } -- (this rig: x toward the head, y its back, on every piece)
  end
  if not s.hub then return nil end
  local back = 0
  for i = s.hub, n - 1 do back = back + s.len[i] end
  s.back = back
  local at = 0
  for i = s.hub, n do s.u[i] = at / back; at = at + (s.len[i] or 0) end
  M.stats.made = M.stats.made + 1
  return s
end
function M.reset(s) s.px, s.w, s.fly, s.bend = nil, 0, 0, 0 end

-- one step: how fast it goes, how it turns (om, rad / s), its part in the story
-- (flying: the shot opens in full flight)
function M.step(s, x, y, z, dt, om, role, coil, held, flying)
  local v = 0
  if s.px and dt > 1e-5 then v = min(300, sqrt((x - s.px) ^ 2 + (y - s.py) ^ 2 + (z - s.pz) ^ 2) / dt) end
  local first = s.px == nil
  s.px, s.py, s.pz = x, y, z
  local want = coil and 0 or (role == "idle" and 1 or (role == "faint" and 0 or 0.85)) -- (beaten: the clip's own limp fall; a share of ours knotted it)
  local e = 1 - exp(-4 * dt)
  s.w = first and want or s.w + (want - s.w) * e
  if first then s.fly = flying and 1 or 0; s.v = flying and 60 or 0
  else s.v = s.v + (v - s.v) * (1 - exp(-6 * dt)) end
  s.fly = s.fly + (smooth(10, 45, s.v) - s.fly) * (1 - exp(-2.5 * dt))
  s.bend = s.bend + (clamp(-0.7 * (om or 0), -1.1, 1.1) - s.bend) * (1 - exp(-3.5 * dt))
  local F, H = M.FLY, M.HOVER
  s.ph = (s.ph + dt * (H.hz + (F.hz - H.hz) * s.fly) * (held and 0.35 or 1) * (role == "damage" and 1.8 or 1)) % 1
end

local T = {}
-- the joint and what hangs on it: turned by R (rows r1..r9) about its place, then set at (x, y, z)
local function place(sk, G, rig, j, r11, r12, r13, r21, r22, r23, r31, r32, r33, x, y, z)
  local q = sk.world[j]
  local px, py, pz = q[4], q[8], q[12]
  T[1], T[2], T[3], T[4] = r11, r12, r13, x - (r11 * px + r12 * py + r13 * pz)
  T[5], T[6], T[7], T[8] = r21, r22, r23, y - (r21 * px + r22 * py + r23 * pz)
  T[9], T[10], T[11], T[12] = r31, r32, r33, z - (r31 * px + r32 * py + r33 * pz)
  G.applySub(sk, j, rig.ends[j], T)
end

function M.apply(sk, rig, s, G)
  if s.w < 0.01 then return false end
  local W, K, n, hub = sk.world, s.K, s.n, s.hub
  local F, H, f, w = M.FLY, M.HOVER, s.fly, s.w
  local X, Y, Z = s.x, s.y, s.z
  local function ang(u) -- yaw, pitch of the piece at u (headward way)
    local a = TAU * (s.ph - (H.n + (F.n - H.n) * f) * u)
    local w0, w1 = H.w0 + (F.w0 - H.w0) * f, H.w1 + (F.w1 - H.w1) * f
    local yaw = (w0 + (w1 - w0) * u) * sin(a) + s.bend * u
    local ph, pf = key(H.p, u), key(F.p, u)
    return yaw, ph + (pf - ph) * f + 0.07 * sin(a * 1 + 1.3) * (0.3 + u)
  end
  -- the pieces' places, from the hub both ways
  local h = W[K.hub]
  X[hub], Y[hub], Z[hub] = h[4], h[8], h[12]
  for i = hub, n - 1 do
    local yaw, p = ang((s.u[i] + s.u[i + 1]) / 2)
    local l = s.len[i]
    X[i + 1], Y[i + 1], Z[i + 1] = X[i] - sin(yaw) * cos(p) * l, Y[i] - sin(p) * l, Z[i] - cos(yaw) * cos(p) * l
  end
  local y0, p0 = ang(0)
  local neck = H.neck + (F.neck - H.neck) * f
  for i = hub - 1, 1, -1 do
    local c = (hub - i - 0.5) / max(1, hub - 1) -- (0 at the hub .. 1 at the head)
    local p = p0 + (neck - p0) * c
    local yaw = y0 * (1 - c)
    local l = s.len[i]
    X[i], Y[i], Z[i] = X[i + 1] + sin(yaw) * cos(p) * l, Y[i + 1] + sin(p) * l, Z[i + 1] + cos(yaw) * cos(p) * l
  end
  for i = 1, n do
    local j = K.body[i]
    local q = W[j]
    local x, y, z = q[4] + (X[i] - q[4]) * w, q[8] + (Y[i] - q[8]) * w, q[12] + (Z[i] - q[12]) * w
    if i == 1 then -- the head: where the neck ends, looking where the clip looks
      place(sk, G, rig, j, 1, 0, 0, 0, 1, 0, 0, 0, 1, x, y, z)
    else
      local a, b = max(1, i - 1), min(n, i + 1)
      local tx, ty, tz = X[a] - X[b], Y[a] - Y[b], Z[a] - Z[b]
      local l = max(1e-5, sqrt(tx * tx + ty * ty + tz * tz)); tx, ty, tz = tx / l, ty / l, tz / l
      -- its back up, square to the way
      local dx, dy, dz = -ty * tx, 1 - ty * ty, -ty * tz
      l = sqrt(dx * dx + dy * dy + dz * dz)
      if l < 0.05 then dx, dy, dz = 0, 0, -1; l = 1 end
      dx, dy, dz = dx / l, dy / l, dz / l
      local cx, cy, cz = ty * dz - tz * dy, tz * dx - tx * dz, tx * dy - ty * dx
      -- the same three in the clip's pose
      local kx = max(1e-6, sqrt(q[1] * q[1] + q[5] * q[5] + q[9] * q[9]))
      local ky = max(1e-6, sqrt(q[2] * q[2] + q[6] * q[6] + q[10] * q[10]))
      local kz = max(1e-6, sqrt(q[3] * q[3] + q[7] * q[7] + q[11] * q[11]))
      local t, d = s.tl[i], s.dl[i]
      local ta, tb, tc = t[1] / kx, t[2] / ky, t[3] / kz
      local da, db, dc = d[1] / kx, d[2] / ky, d[3] / kz
      local ox, oy, oz = q[1] * ta + q[2] * tb + q[3] * tc, q[5] * ta + q[6] * tb + q[7] * tc, q[9] * ta + q[10] * tb + q[11] * tc
      local ex, ey, ez = q[1] * da + q[2] * db + q[3] * dc, q[5] * da + q[6] * db + q[7] * dc, q[9] * da + q[10] * db + q[11] * dc
      local gx, gy, gz = oy * ez - oz * ey, oz * ex - ox * ez, ox * ey - oy * ex
      -- old three -> new three
      local r11, r12, r13 = tx * ox + dx * ex + cx * gx, tx * oy + dx * ey + cx * gy, tx * oz + dx * ez + cx * gz
      local r21, r22, r23 = ty * ox + dy * ex + cy * gx, ty * oy + dy * ey + cy * gy, ty * oz + dy * ez + cy * gz
      local r31, r32, r33 = tz * ox + dz * ex + cz * gx, tz * oy + dz * ey + cz * gy, tz * oz + dz * ez + cz * gz
      if w < 0.995 then -- a share of that turn
        local an = acos(clamp((r11 + r22 + r33 - 1) / 2, -1, 1))
        local sn = sin(an)
        if sn > 1e-3 then
          local ax, ay, az = (r32 - r23) / (2 * sn), (r13 - r31) / (2 * sn), (r21 - r12) / (2 * sn)
          local c, si = cos(an * w), sin(an * w)
          local k = 1 - c
          r11, r12, r13 = k * ax * ax + c, k * ax * ay - si * az, k * ax * az + si * ay
          r21, r22, r23 = k * ax * ay + si * az, k * ay * ay + c, k * ay * az - si * ax
          r31, r32, r33 = k * ax * az - si * ay, k * ay * az + si * ax, k * az * az + c
        end
      end
      place(sk, G, rig, j, r11, r12, r13, r21, r22, r23, r31, r32, r33, x, y, z)
    end
  end
  return true
end

return M
