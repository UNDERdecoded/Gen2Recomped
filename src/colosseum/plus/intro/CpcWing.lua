-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ CINEMATICS: WING BEATS AND SWIMMING STROKES OF THEIR OWN (cpcanim3). The user (2026-12-29): "implement better walking
-- animations for every follower pokemon as well as the cutscene pokemon animations". A flyer that crosses the sky kept the hover
-- of its battle idle: its wings hardly moved. While it travels (CpcAct, over the pose):
--   * the WINGS beat: down in 0.42 of the beat, up in the rest, the outer half late behind the inner; wider and faster in a
--     climb, small in a shallow descent; a dive keeps the shot's own folded wings (CpcGait.wings);
--   * the BODY rises on the downstroke and sinks on the upstroke;
--   * a SWIMMER's tail (KYOGRE) strokes up and down, the bend running out to the flukes.
-- Its attacks, blows and hovering keep their clips. Off: M.ON = false (env CPCANIM3=0). Numbers only, ours.

local M = {}
M.ON = not (os and os.getenv and os.getenv("CPCANIM3") == "0")
local sin, cos, abs, max, min, pi, sqrt, exp = math.sin, math.cos, math.abs, math.max, math.min, math.pi, math.sqrt, math.exp
local atan2 = math.atan2 or math.atan
local TAU = 2 * pi
local function clamp(x, a, b) return x < a and a or (x > b and b or x) end
local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) end

-- by national dex: who = its wing row in CpcGait.WING; amp = the root's half swing (rad), hz x the size's rate, up = the beat's
-- middle over level (rad), sweep = tips behind, body = its rise (x height); wave = the chain's bend (rad in all), long = waves on it
M.KIND = {
  [249] = { who = "lugia", amp = 0.62, hz = 0.95, up = 0.12, sweep = 0.12, body = 0.05 },
  [144] = { who = "articuno", amp = 0.58, hz = 1.0, up = 0.14, sweep = 0.18, body = 0.045 },
  -- (HO-OH, ZAPDOS, RAYQUAZA were tried here and put back: their own clips beat and coil well enough)
  [146] = { who = "moltres", amp = 0.60, hz = 1.05, up = 0.14, sweep = 0.15, body = 0.045 },
  [382] = { wave = 0.42, long = 0.35, hz = 0.6, body = 0.02 }, -- KYOGRE
}

function M.new(A, sk)
  local K = M.KIND[A.dex or 0]
  if not K then return nil end
  local w = { K = K, ph = 0, w = 0, amp = 1, x = nil, h = 0 }
  if K.who then
    local row = require("src.colosseum.plus.intro.CpcGait").WING[K.who]
    if not row then return nil end
    for _, s in ipairs({ "L", "R" }) do
      local r, t = row[s][1], row[s][2]
      if not (r and t and t <= sk.n) then return nil end
      -- the outer half: the joint on the way to the tip nearest the middle
      local path, j = {}, t
      while j and j > r and #path < 20 do table.insert(path, 1, j); j = A.rig.parents and A.rig.parents[j] or 0 end
      w[s] = { r = r, t = t, m = path[max(1, math.floor(#path / 2 + 0.5))], sg = s == "L" and 1 or -1 }
      if w[s].m == t then w[s].m = nil end
    end
  else
    if not (A.tail and #A.tail >= 2) then return nil end
    w.chain = A.tail
  end
  return w
end
function M.reset(w) w.x, w.w, w.amp, w.h = nil, 0, 1, 0 end

function M.step(w, x, y, z, H, dt, idle)
  local K = w.K
  if w.x == nil then w.x, w.y, w.z, w.v, w.c, w.new = x, y, z, 0, 0, true; return end
  if dt < 1e-5 then return end
  local vx, vy, vz = (x - w.x) / dt, (y - w.y) / dt, (z - w.z) / dt
  w.x, w.y, w.z = x, y, z
  local v = min(400, sqrt(vx * vx + vy * vy + vz * vz))
  local e = w.new and 1 or 1 - exp(-6 * dt)
  w.v = w.v + (v - w.v) * e
  w.c = w.c + (clamp(vy / max(v, 1), -1, 1) - w.c) * e
  local want = idle and smooth(8, 24, w.v) or 0
  if K.who then want = want * (1 - smooth(-0.15, -0.45, w.c)) end -- (a dive: folded by the shot)
  w.w = w.new and want or w.w + (want - w.w) * (1 - exp(-(want > w.w and 5 or 9) * dt))
  w.new = nil
  local amp = K.who and (1 + 0.35 * smooth(0.05, 0.5, w.c) - 0.65 * smooth(-0.03, -0.2, w.c)) or (0.8 + 0.4 * smooth(20, 90, w.v))
  w.amp = w.amp + (amp - w.amp) * (1 - exp(-4 * dt))
  local f = K.hz * 2.0 * clamp(sqrt(16 / max(4, H)), 0.55, 1.4) * (1 + 0.45 * smooth(0.05, 0.5, w.c))
  w.ph = (w.ph + f * dt) % 1
  -- the down stroke is the quick one
  local p = w.ph
  w.a = p < 0.42 and pi * p / 0.42 or pi + pi * (p - 0.42) / 0.58
  w.h = -K.body * cos(w.a) * w.amp * w.w
end

local R = {}
function M.apply(sk, rig, w, G, turnAt, H)
  if w.w < 0.01 or not w.a then return false end
  local W, K = sk.world, w.K
  if K.who then
    local th = K.up + K.amp * w.amp * cos(w.a)
    local lag = 0.55 * K.amp * w.amp * cos(w.a - 1.0) - 0.12 * K.amp
    for i = 1, 2 do
      local s = i == 1 and w.L or w.R
      local a, b = W[s.r], W[s.t]
      local x, y, z = b[4] - a[4], b[8] - a[8], b[12] - a[12]
      local l = sqrt(x * x + y * y + z * z)
      if l > 1e-4 then
        x, y, z = x / l, y / l, z / l
        local dx, dy, dz = s.sg * cos(th), sin(th), -K.sweep
        local dl = sqrt(dx * dx + dy * dy + dz * dz)
        dx, dy, dz = dx / dl, dy / dl, dz / dl
        local ax, ay, az = y * dz - z * dy, z * dx - x * dz, x * dy - y * dx
        local sn = sqrt(ax * ax + ay * ay + az * az)
        if sn > 1e-4 then
          ax, ay, az = ax / sn, ay / sn, az / sn
          local ang = atan2(sn, x * dx + y * dy + z * dz) * 0.88 * w.w
          local c, si = cos(ang), sin(ang)
          local t = 1 - c
          R[1], R[2], R[3] = t * ax * ax + c, t * ax * ay - si * az, t * ax * az + si * ay
          R[5], R[6], R[7] = t * ax * ay + si * az, t * ay * ay + c, t * ay * az - si * ax
          R[9], R[10], R[11] = t * ax * az - si * ay, t * ay * az + si * ax, t * az * az + c
          local px, py, pz = a[4], a[8], a[12]
          R[4], R[8], R[12] = px - R[1] * px - R[2] * py - R[3] * pz, py - R[5] * px - R[6] * py - R[7] * pz, pz - R[9] * px - R[10] * py - R[11] * pz
          G.applySub(sk, s.r, rig.ends[s.r], R)
        end
      end
      if s.m then turnAt(sk, rig, s.m, 3, s.sg * lag * w.w) end
    end
  else
    local ch = w.chain
    local n = #ch
    for i = 1, n do turnAt(sk, rig, ch[i], 1, K.wave / n * w.amp * w.w * sin(w.a - TAU * K.long * i / n) * 1.6) end
  end
  local h = w.h * H
  if abs(h) > 1e-4 then for j = 1, sk.n do local q = W[j]; if q then q[8] = q[8] + h end end end
  return true
end

return M
