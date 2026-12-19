-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 16 (FISHING): WES'S FISHING POSE - procedural, on his own disc rig at run time (hm/HmSwim's way:
-- joint ROLES found from the rest pose of the user's cache, nothing from the disc stored here). The disc has no
-- fishing motion for him; this module poses the rig from a few KEY POSES blended by the fishing sequence:
--   HOLD   standing at the water, both hands on the rod in front of the belt, the rod up at ~30 degrees, head down
--          a little toward the bobber (+ a slow breath and sway);
--   WIND   the cast's wind-up: the rod hand up over the shoulder, the rod tipped back past upright, the body back;
--   FLING  the cast's follow-through: arms out forward, the rod low toward the water, the body forward;
--   HOOK   the strike: arms snap up, the rod high;
--   REEL   HOLD with the other hand turning the reel (a small forearm circle).
-- The pose is a TABLE of angles (degrees) per key pose, lerped by the sequence; deltas in REST model space as
-- hm/HmSwim (qchain / compose). The palette blends from the clip pose by `w` (ease in / out).
-- The rod is held in the RIGHT hand: the side of the rig whose x is negative (FieldActor: forward = +z; right = -x,
-- as hm/HmAnim's "his right side"). M.handPos() gives that hand's model-space point after a pose (the rod's butt).

local Swim = require("src.colosseum.plus.hm.HmSwim")
local M = {}
M.RIGHT = -1          -- the rod hand's side (x sign in the rig)
M.stats = { poses = 0, rigs = 0, noRig = 0, wraps = 0 }

local rad, sin, cos = math.rad, math.sin, math.cos
local qchain = Swim.qchain

-- key poses: the HAND TARGETS in model space (x side: - = his right, y up, z forward; Wes's shoulders stand at
-- x -3.6 / 3.5, y 12.5 and his arms reach ~5.3 u - short, so the left hand holds the rod near the reel), the rod's
-- pitch over the horizon and yaw (+ = toward his left), the chest's lean and the head's nod (degrees). The arms reach
-- their targets by a two-bone IK (shoulder -> elbow -> hand; the elbow toward `POLE`), clamped to the arm's length.
M.KEYS = {
  HOLD = { lean = 6, head = 16, rod = 32, yaw = 10, R = { -2.4, 10.3, 3.6 }, L = { 0.2, 10.9, 4.2 } },
  WIND = { lean = -8, head = 0, rod = 120, yaw = 12, R = { -3.0, 14.8, 0.6 }, L = { -0.6, 12.6, 3.0 } },
  FLING = { lean = 14, head = 12, rod = 4, yaw = 6, R = { -1.6, 11.2, 4.8 }, L = { 0.6, 11.0, 4.8 } },
  HOOK = { lean = -10, head = 4, rod = 78, yaw = 10, R = { -2.2, 13.6, 3.2 }, L = { 0.2, 13.0, 3.6 } },
  REEL = { lean = 6, head = 14, rod = 36, yaw = 10, R = { -2.4, 10.4, 3.6 }, L = { -1.4, 9.4, 4.0 } },
}
M.POLE = { 1.0, -1.2, -0.5 } -- the elbows: out (x by side), down, a little back

local function lerp(a, b, t) return a + (b - a) * t end
local function lerp3(a, b, t) return { lerp(a[1], b[1], t), lerp(a[2], b[2], t), lerp(a[3], b[3], t) } end
-- a blend of two key poses (t 0..1)
function M.mix(a, b, t)
  return { lean = lerp(a.lean, b.lean, t), head = lerp(a.head, b.head, t), rod = lerp(a.rod, b.rod, t), yaw = lerp(a.yaw, b.yaw, t),
    R = lerp3(a.R, b.R, t), L = lerp3(a.L, b.L, t) }
end
function M.copy(a) return M.mix(a, a, 0) end

-- the rig's hands: the forearm's first child; Wes's rig has none (clavicle -> shoulder -> ELBOW: the forearm and the
-- hand are skinned to the elbow joint), so the hand is a REST POINT past the elbow by the upper arm's length (`handRest`),
-- carried by the elbow joint's posed transform. Also each arm's rest points / lengths for the IK.
function M.hands(rig, sk)
  for _, a in ipairs(rig.arms) do
    if not a.hand then
      local h
      for k = 1, rig.n do if a.fore and rig.parent[k] == a.fore then h = k; break end end
      a.hand = h or a.fore or a.upper
      if a.fore and a.upper and sk then
        local e, u = sk.restWorld[a.fore], sk.restWorld[a.upper]
        if h then local w = sk.restWorld[h]; a.handRest = { w[4], w[8], w[12] }
        else
          local k = M.FOREARM or 0.95
          a.handRest = { e[4] + (e[4] - u[4]) * k, e[8] + (e[8] - u[8]) * k, e[12] + (e[12] - u[12]) * k }
        end
        a.S, a.E, a.H = { u[4], u[8], u[12] }, { e[4], e[8], e[12] }, a.handRest
      end
    end
  end
end

-- ---- vectors / the IK ------------------------------------------------------------------------------------------------
local sqrt = math.sqrt
local function sub(a, b) return { a[1] - b[1], a[2] - b[2], a[3] - b[3] } end
local function add(a, b) return { a[1] + b[1], a[2] + b[2], a[3] + b[3] } end
local function mul(a, k) return { a[1] * k, a[2] * k, a[3] * k } end
local function dot(a, b) return a[1] * b[1] + a[2] * b[2] + a[3] * b[3] end
local function len(a) return sqrt(dot(a, a)) end
local function nrm(a) local l = len(a); if l < 1e-9 then return { 0, 1, 0 } end return mul(a, 1 / l) end
local function cross(a, b) return { a[2] * b[3] - a[3] * b[2], a[3] * b[1] - a[1] * b[3], a[1] * b[2] - a[2] * b[1] } end
-- the shortest-arc quaternion (w, x, y, z) taking unit a to unit b
function M.qFromTo(a, b)
  local d = dot(a, b)
  if d < -0.9999 then
    local ax = math.abs(a[1]) < 0.9 and cross(a, { 1, 0, 0 }) or cross(a, { 0, 1, 0 })
    ax = nrm(ax)
    return { 0, ax[1], ax[2], ax[3] }
  end
  local c = cross(a, b)
  local q = { 1 + d, c[1], c[2], c[3] }
  local l = sqrt(q[1] * q[1] + q[2] * q[2] + q[3] * q[3] + q[4] * q[4])
  return { q[1] / l, q[2] / l, q[3] / l, q[4] / l }
end
local function qrot(q, v) -- rotate v by unit q
  local w, x, y, z = q[1], q[2], q[3], q[4]
  local tx, ty, tz = 2 * (y * v[3] - z * v[2]), 2 * (z * v[1] - x * v[3]), 2 * (x * v[2] - y * v[1])
  return { v[1] + w * tx + (y * tz - z * ty), v[2] + w * ty + (z * tx - x * tz), v[3] + w * tz + (x * ty - y * tx) }
end
local function qconj(q) return { q[1], -q[2], -q[3], -q[4] } end
M.qrot = qrot

-- two-bone IK: shoulder S, rest elbow E / hand H, target T, pole -> upper / fore deltas (rest model frame) + the hand
function M.ik(a, T, side)
  local L1, L2 = len(sub(a.E, a.S)), len(sub(a.H, a.E))
  local v = sub(T, a.S)
  local d = len(v)
  local dir = nrm(v)
  d = math.max(math.abs(L1 - L2) + 0.05, math.min(L1 + L2 - 0.02, d))
  local ca = (L1 * L1 + d * d - L2 * L2) / (2 * L1 * d)
  ca = math.max(-1, math.min(1, ca))
  local pole = { M.POLE[1] * side, M.POLE[2], M.POLE[3] }
  local perp = nrm(sub(pole, mul(dir, dot(pole, dir))))
  local elbow = add(a.S, add(mul(dir, L1 * ca), mul(perp, L1 * sqrt(math.max(0, 1 - ca * ca)))))
  local hand = add(a.S, mul(dir, d))
  local u0, u1 = nrm(sub(a.E, a.S)), nrm(sub(elbow, a.S))
  local qu = M.qFromTo(u0, u1)
  local f0 = nrm(sub(a.H, a.E))
  local f1 = qrot(qconj(qu), nrm(sub(hand, elbow)))
  local qf = M.qFromTo(f0, f1)
  return qu, qf, hand, elbow
end

-- the per-joint deltas for pose P (a key mix) at time t (s; breath / sway)
function M.deltas(rig, P, t)
  local d = {}
  local breath = sin(t * 1.6)
  if rig.spine[1] then d[rig.spine[1]] = qchain({ "x", rad(P.lean + 1.2 * breath) }, { "y", rad(-6 + 1.5 * sin(t * 0.7)) }) end
  d[rig.head] = qchain({ "x", rad(P.head) })
  for _, a in ipairs(rig.arms) do
    if a.S then
      local T = (a.side == M.RIGHT) and P.R or P.L
      local qu, qf = M.ik(a, T, a.side)
      d[a.upper] = qu
      if a.fore then d[a.fore] = qf end
    end
  end
  for _, l in ipairs(rig.legs) do
    d[l.thigh] = qchain({ "x", rad(-7) }, { "z", l.side * rad(5) })
    d[l.shin] = qchain({ "x", rad(12) })
    d[l.ankle] = qchain({ "x", rad(-5) })
  end
  for _, fl in ipairs(rig.flaps) do d[fl.j] = qchain({ "x", rad(3) * sin(t * 1.3 + fl.depth * 0.8 + fl.j * 0.3) }) end
  return d
end

-- ---- the actor hook ------------------------------------------------------------------------------------------------
local function skeletonOf(p) return p and p.m and p.m.mesh and p.m.mesh.skin and p.m.mesh.skin.skeleton end

-- start: st = the sequence's pose record { P = key mix, w = 0..1, t } (the pose reads it every draw)
function M.start(p, st)
  local sk = skeletonOf(p)
  if not sk then st.noRig = "no skeleton"; M.stats.noRig = M.stats.noRig + 1; return st end
  local cache = rawget(sk, "_plusFishRig")
  if cache == nil then
    local rig, why = Swim.findRig(sk)
    if rig then M.hands(rig, sk); cache = { rig = rig, c = Swim.prepare(sk, rig) }; M.stats.rigs = M.stats.rigs + 1
    else cache = false; st.noRig = why; M.stats.noRig = M.stats.noRig + 1 end
    sk._plusFishRig = cache
  end
  if not cache then return st end
  st.rig, st.c, st.sk = cache.rig, cache.c, sk
  -- wrap the skeleton's pose (per instance) once; again if another module (hm/HmSwim) replaced the wrap
  if rawget(sk, "pose") ~= rawget(sk, "_plusFishFn") or not rawget(sk, "_plusFishFn") then
    local prev = rawget(sk, "pose") or getmetatable(sk).__index.pose
    local fn
    fn = function(self, clip, frame)
      local pal = prev(self, clip, frame)
      local s = rawget(self, "_plusFishOn")
      if not (s and s.rig and s.c and s.P) then return pal end
      local sp = Swim.compose(self, s.rig, s.c, M.deltas(s.rig, s.P, s.t or 0))
      local w = s.w or 1
      if w >= 0.999 then for k = 1, self.np * 12 do pal[k] = sp[k] end
      else for k = 1, self.np * 12 do pal[k] = pal[k] + (sp[k] - pal[k]) * w end end
      -- the rod hand (model space) for the gear: the posed joint, blended with the clip's by w
      local arm
      for _, a in ipairs(s.rig.arms) do if a.side == M.RIGHT then arm = a end end
      local wj = arm and s.c.world[arm.hand]
      if wj and arm.handRest then
        -- the rest point through the joint's delta (posed world * inverse rest)
        local iv = self.invRest[arm.hand]
        local D = {}
        require("src.colosseum.Skeleton").mul34(D, wj, iv)
        local q = arm.handRest
        s.hand = { D[1] * q[1] + D[2] * q[2] + D[3] * q[3] + D[4], D[5] * q[1] + D[6] * q[2] + D[7] * q[3] + D[8], D[9] * q[1] + D[10] * q[2] + D[11] * q[3] + D[12] }
      elseif wj then s.hand = { wj[4], wj[8], wj[12] } end
      M.stats.poses = M.stats.poses + 1
      return pal
    end
    sk.pose = fn
    sk._plusFishFn = fn
    M.stats.wraps = M.stats.wraps + 1
  end
  sk._plusFishOn = st
  return st
end

function M.stop(st)
  local sk = st and st.sk
  if sk and rawget(sk, "_plusFishOn") == st then sk._plusFishOn = nil end
end

return M
