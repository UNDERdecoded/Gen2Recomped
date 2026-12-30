-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: MEW, MEWTWO, LATIAS AND LATIOS FLY (cpcanim5). The user (2026-12-29): "implement better walking animations
-- for every follower pokemon as well as the cutscene pokemon animations". The four without wing beats crossed the sky in their
-- hovering pose: MEW sitting upright, MEWTWO standing on air, LATIAS and LATIOS as still as models on a wire. The faster one goes
-- (CpcAct, over the pose), the more it lies into the way it flies:
--   * the BODY tips forward about its middle, the head turns up again so it looks where it goes; a turn banks it;
--   * the LEGS (or the small arms) trail back along the body, the neck stretches;
--   * the TAIL streams out behind, a wave running down it that starts in the body;
--   * LATIAS / LATIOS: the wings give under their weight and beat now and then, the rear fins steer.
-- Standing, held, hit and fainted ones keep their clips; in an attack a share of it stays. Off: M.ON = false (env CPCANIM5=0).
-- Numbers only, ours. Nothing is built per frame.

local M = {}
M.ON = not (os and os.getenv and os.getenv("CPCANIM5") == "0")
local sin, cos, max, min, pi, sqrt, exp = math.sin, math.cos, math.max, math.min, math.pi, math.sqrt, math.exp
local atan2 = math.atan2 or math.atan
local TAU = 2 * pi
local function clamp(x, a, b) return x < a and a or (x > b and b or x) end
local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end

-- by national dex (joint numbers of the user's own models): hub = the body's middle, pitch = its tip at full speed (rad), head + up =
-- the joint that looks ahead again and its share, act = the share left in an attack, bank = rad a rad / s of turning.
-- limbs = { root, tip, side, x, y, z, share }: aimed that way; tail = its chain, wave = the bend at its end, drop = it hangs by this.
-- wings = { root, side }, beat = rad, fins = { joint, side }
M.KIND = {
  [151] = { hub = 4, pitch = 1.42, head = 6, up = 0.86, act = 0.92, bank = 0.22, hz = 0.85, bob = 0.07, -- (its idle leans back: from there down to level)
    limbs = { { 27, 32, 1, 0.22, -0.18, -1, 0.92 }, { 35, 40, -1, 0.22, -0.18, -1, 0.92 } },
    tail = { 43, 44, 45, 46, 47, 48, 49, 50, 51, 53 }, wave = 0.55, drop = -0.10 },
  [150] = { hub = 4, pitch = 0.88, head = 45, up = 0.85, act = 0.55, bank = 0.2, hz = 0.6, bob = 0.04,
    limbs = { { 5, 8, 1, 0.12, -0.12, -1, 0.7 }, { 61, 64, -1, 0.16, -0.32, -1, 0.7 }, { 21, 23, -1, 0.75, -0.35, -0.55, 0.45 }, { 33, 36, 1, 0.75, -0.35, -0.55, 0.45 } },
    tail = { 75, 76, 77, 78, 79, 80, 81, 82 }, wave = 0.42, drop = 0.05 },
  [380] = { hub = 4, pitch = 0.10, head = 38, up = 0.9, act = 0.8, bank = 0, hz = 0.75, bob = 0.05, neck = { 35, 38, 0.32, 0.55 },
    limbs = { { 21, 24, 1, 0.28, -0.22, -1, 0.92 }, { 28, 31, -1, 0.28, -0.22, -1, 0.92 } },
    tail = { 51, 52, 54 }, wave = 0.30, drop = 0.02, wings = { { 6, 1 }, { 13, -1 } }, beat = 0.20, fins = { { 55, 1 }, { 57, -1 } } },
  [381] = { hub = 4, pitch = 0.12, head = 36, up = 0.9, act = 0.8, bank = 0, hz = 0.65, bob = 0.05, neck = { 34, 36, 0.32, 0.55 },
    limbs = { { 20, 23, 1, 0.28, -0.22, -1, 0.92 }, { 27, 30, -1, 0.28, -0.22, -1, 0.92 } },
    tail = { 46, 53 }, wave = 0.16, drop = 0.02, wings = { { 6, 1 }, { 12, -1 } }, beat = 0.18, fins = { { 47, 1 }, { 50, -1 } } },
}
M.V0, M.V1 = 9, 34 -- u/s: from here it starts to lie down, from there it lies flat out

function M.new(A, sk)
  local K = M.KIND[A.dex or 0]
  if not K then return nil end
  for _, j in ipairs(K.tail) do if j > sk.n then return nil end end
  if K.head > sk.n or K.hub > sk.n then return nil end
  return { K = K, w = 0, act = 1, ph = 0, bank = 0, bend = 0, x = nil }
end
function M.reset(s) s.x, s.w, s.act, s.bank, s.bend = nil, 0, 1, 0, 0 end

-- om = the turning (rad / s, + = to its left), role = the clip's part, held = a phase is held (a pod, a cage)
function M.step(s, x, y, z, H, dt, om, role, held)
  if s.x == nil then s.x, s.y, s.z, s.v, s.new = x, y, z, 0, true; return end
  if dt < 1e-5 then return end
  local v = min(300, sqrt((x - s.x) ^ 2 + (y - s.y) ^ 2 + (z - s.z) ^ 2) / dt)
  s.x, s.y, s.z = x, y, z
  s.v = s.new and v or s.v + (v - s.v) * (1 - exp(-7 * dt))
  local want = (held or role == "faint" or role == "damage") and 0 or smooth(M.V0, M.V1, s.v)
  s.w = s.new and want or s.w + (want - s.w) * (1 - exp(-(want > s.w and 4.5 or 7) * dt))
  s.act = s.act + ((role == "act" and s.K.act or 1) - s.act) * (1 - exp(-7 * dt))
  s.new = nil
  local e = 1 - exp(-4 * dt)
  s.bank = s.bank + (clamp(s.K.bank * om, -0.75, 0.75) - s.bank) * e
  s.bend = s.bend + (clamp(-0.16 * om, -0.5, 0.5) - s.bend) * e
  s.ph = (s.ph + dt * s.K.hz * clamp(sqrt(16 / max(4, H)), 0.7, 1.5) * (0.75 + 0.5 * smooth(20, 90, s.v))) % 1
end

local R = {}
-- a part turned so that root -> tip points along (dx, dy, dz), by the share k
local function aim(sk, rig, G, r, t, dx, dy, dz, k)
  local a, b = sk.world[r], sk.world[t]
  local x, y, z = b[4] - a[4], b[8] - a[8], b[12] - a[12]
  local l = sqrt(x * x + y * y + z * z)
  if l < 1e-4 or k < 1e-3 then return end
  x, y, z = x / l, y / l, z / l
  local dl = sqrt(dx * dx + dy * dy + dz * dz)
  dx, dy, dz = dx / dl, dy / dl, dz / dl
  local ax, ay, az = y * dz - z * dy, z * dx - x * dz, x * dy - y * dx
  local sn = sqrt(ax * ax + ay * ay + az * az)
  if sn < 1e-4 then return end
  ax, ay, az = ax / sn, ay / sn, az / sn
  local an = atan2(sn, x * dx + y * dy + z * dz) * k
  local c, s = cos(an), sin(an)
  local q = 1 - c
  R[1], R[2], R[3] = q * ax * ax + c, q * ax * ay - s * az, q * ax * az + s * ay
  R[5], R[6], R[7] = q * ax * ay + s * az, q * ay * ay + c, q * ay * az - s * ax
  R[9], R[10], R[11] = q * ax * az - s * ay, q * ay * az + s * ax, q * az * az + c
  local px, py, pz = a[4], a[8], a[12]
  R[4], R[8], R[12] = px - R[1] * px - R[2] * py - R[3] * pz, py - R[5] * px - R[6] * py - R[7] * pz, pz - R[9] * px - R[10] * py - R[11] * pz
  G.applySub(sk, r, rig.ends[r], R)
end

function M.apply(sk, rig, s, G, turnAt)
  local w = s.w * s.act
  if w < 0.01 then return false end
  local K, W = s.K, sk.world
  local a = TAU * s.ph
  -- the body: tipped into the way, a slow dolphin's beat in it, banked in a turn
  local h = W[K.hub]
  local p = w * (K.pitch + K.bob * sin(a))
  G.applySub(sk, 1, sk.n, G.rotAbout(R, 1, p, h[4], h[8], h[12]))
  if s.bank ~= 0 then h = W[K.hub]; G.applySub(sk, 1, sk.n, G.rotAbout(R, 3, -s.bank * w, h[4], h[8], h[12])) end
  if K.neck then aim(sk, rig, G, K.neck[1], K.neck[2], 0.5 * s.bend, K.neck[3], 1, K.neck[4] * w) end
  turnAt(sk, rig, K.head, 1, -p * K.up)
  for i = 1, #K.limbs do
    local l = K.limbs[i]
    aim(sk, rig, G, l[1], l[2], l[3] * l[4], l[5] + 0.06 * sin(a - 1.2 + i), l[6], l[7] * w)
  end
  -- the tail, piece after piece along the wake
  local T = K.tail
  local n = #T
  for i = 1, n - 1 do
    local u = i / n
    local b = a - 0.9 - 3.6 * u
    aim(sk, rig, G, T[i], T[i + 1], 1.6 * s.bend * u + 0.45 * K.wave * u * cos(b * 0.5 + 0.7), -K.drop - K.wave * (0.25 + 0.75 * u) * sin(b), -1, 0.9 * w)
  end
  if K.wings then
    -- two beats, then a glide: the beat comes and goes; under the body's rise the wings give a little
    local on = smooth(-0.2, 0.7, sin(a * 0.5 + 0.4 * sin(0.37 * a)))
    local f = K.beat * (0.35 + 0.65 * on) * sin(2 * a) + 0.05 * sin(a + 0.6)
    for i = 1, 2 do local q = K.wings[i]; turnAt(sk, rig, q[1], 3, q[2] * f * w) end
    for i = 1, 2 do local q = K.fins[i]; turnAt(sk, rig, q[1], 1, (0.20 * sin(a - 1.1) + 0.8 * q[2] * s.bend) * w) end
  end
  return true
end

return M
