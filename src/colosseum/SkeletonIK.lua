-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- TWO-BONE LEG IK for the field characters (round 4). No love.* here.
--
-- The field NPCs' and the player's legs are not keyed: their clips animate
-- IK TARGET joints (translation tracks on joints under a separate root
-- branch) and the legs follow by IK. The JObj flags mark the chain
-- (FORMATS.md): 0x00200000 joint 1 (hip), 0x00400000 joint 2 (knee),
-- 0x00600000 the effector (a child of the knee). On every field model seen
-- the effector's own rest translation is the REST WORLD POSITION of its
-- target joint (that is how the target is found here); the knee's other
-- child (its longest bone: the ankle) is the chain's end.
--
-- Solve, per chain, after forward kinematics: the end joint is aimed at
-- the target plus the end-to-target offset of the rest pose (so the rest
-- pose solves to itself), the knee bends in the plane of hip, target and
-- the model's forward axis (knees bend forward), lengths stay the rest
-- bone lengths; the hip's and the knee's world rotations are turned, their
-- subtrees recomputed. Unverified against the game's own solver (HSD's IK
-- with its RObj hints is not decoded): it matches the rest pose exactly and
-- puts the feet on the animated targets.

local IK = {}

local sqrt, acos, sin, cos, max, min, abs = math.sqrt, math.acos, math.sin, math.cos, math.max, math.min, math.abs

local function kind(flags) return math.floor((flags or 0) / 0x200000) % 4 end
IK.kind = kind

local function pos(w) return w[4], w[8], w[12] end

-- chains of a Skeleton (joints with parent / flags / t; restWorld filled)
function IK.chains(sk)
  local out = {}
  local children = {}
  for i, j in ipairs(sk.joints) do
    local p = j.parent or 0
    if p > 0 then children[p] = children[p] or {}; table.insert(children[p], i) end
  end
  for i, j in ipairs(sk.joints) do
    if kind(j.flags) == 1 then
      local j2, eff
      for _, c in ipairs(children[i] or {}) do if kind(sk.joints[c].flags) == 2 then j2 = c end end
      if j2 then
        local endJ, endL = nil, 0
        for _, c in ipairs(children[j2] or {}) do
          local t = sk.joints[c].t
          local l = sqrt(t[1] * t[1] + t[2] * t[2] + t[3] * t[3])
          if kind(sk.joints[c].flags) == 3 then eff = c
          elseif l > endL then endJ, endL = c, l end
        end
        -- the target: the joint whose rest world position is the effector's
        -- rest translation
        local target
        if eff and endJ then
          local et = sk.joints[eff].t
          local best = 0.05
          for k = 1, sk.n do
            if k ~= eff then
              local w = sk.restWorld[k]
              local d = abs(w[4] - et[1]) + abs(w[8] - et[2]) + abs(w[12] - et[3])
              if d < best then best, target = d, k end
            end
          end
        end
        if target and endJ then
          local t2 = sk.joints[j2].t
          local rw = sk.restWorld
          local ex, ey, ez = pos(rw[endJ])
          local tx, ty, tz = pos(rw[target])
          out[#out + 1] = { j1 = i, j2 = j2, eff = eff, ["end"] = endJ, target = target,
            a = sqrt(t2[1] * t2[1] + t2[2] * t2[2] + t2[3] * t2[3]), b = endL,
            off = { ex - tx, ey - ty, ez - tz } }
        end
      end
    end
  end
  return out
end

-- rotate world matrix w (3x4) by rotation q (3x3, row-major 9) about its
-- own position
local function rotateWorld(w, q)
  local r1, r2, r3, r4, r5, r6, r7, r8, r9 = w[1], w[2], w[3], w[5], w[6], w[7], w[9], w[10], w[11]
  w[1] = q[1] * r1 + q[2] * r4 + q[3] * r7; w[2] = q[1] * r2 + q[2] * r5 + q[3] * r8; w[3] = q[1] * r3 + q[2] * r6 + q[3] * r9
  w[5] = q[4] * r1 + q[5] * r4 + q[6] * r7; w[6] = q[4] * r2 + q[5] * r5 + q[6] * r8; w[7] = q[4] * r3 + q[5] * r6 + q[6] * r9
  w[9] = q[7] * r1 + q[8] * r4 + q[9] * r7; w[10] = q[7] * r2 + q[8] * r5 + q[9] * r8; w[11] = q[7] * r3 + q[8] * r6 + q[9] * r9
end

-- the rotation turning unit-ish u onto v (Rodrigues); nil when parallel
local q = {}
local function rotBetween(ux, uy, uz, vx, vy, vz)
  local lu = sqrt(ux * ux + uy * uy + uz * uz)
  local lv = sqrt(vx * vx + vy * vy + vz * vz)
  if lu < 1e-6 or lv < 1e-6 then return nil end
  ux, uy, uz, vx, vy, vz = ux / lu, uy / lu, uz / lu, vx / lv, vy / lv, vz / lv
  local ax, ay, az = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
  local s = sqrt(ax * ax + ay * ay + az * az)
  local c = ux * vx + uy * vy + uz * vz
  if s < 1e-7 then return nil end
  ax, ay, az = ax / s, ay / s, az / s
  local t = 1 - c
  q[1] = c + ax * ax * t;      q[2] = ax * ay * t - az * s; q[3] = ax * az * t + ay * s
  q[4] = ay * ax * t + az * s; q[5] = c + ay * ay * t;      q[6] = ay * az * t - ax * s
  q[7] = az * ax * t - ay * s; q[8] = az * ay * t + ax * s; q[9] = c + az * az * t
  return q
end

-- world of every joint in j's subtree (depth-first order: the subtree is
-- the run after j of joints whose parent index is >= j)
local function recomputeSubtree(sk, j, mul34)
  local joints, world, localM = sk.joints, sk.world, sk.localM
  for k = j + 1, sk.n do
    local p = joints[k].parent or 0
    if p < j then break end
    mul34(world[k], world[p], localM[k])
  end
end

-- after forward kinematics (Skeleton:_compute)
function IK.solve(sk, chains, mul34)
  local world = sk.world
  for _, ch in ipairs(chains) do
    local wA, wT = world[ch.j1], world[ch.target]
    local ax, ay, az = pos(wA)
    local tx, ty, tz = wT[4] + ch.off[1], wT[8] + ch.off[2], wT[12] + ch.off[3]
    local dx, dy, dz = tx - ax, ty - ay, tz - az
    local d = sqrt(dx * dx + dy * dy + dz * dz)
    if d > 1e-5 then
      local a, b = ch.a, ch.b
      dx, dy, dz = dx / d, dy / d, dz / d
      d = max(abs(a - b) + 1e-4, min(a + b - 1e-4, d))
      -- the bend plane: the knee's FK offset from the hip-target line plus
      -- the model's forward axis (the root joint's z: knees bend forward)
      local wk = world[ch.j2]
      local bx, by, bz = wk[4] - ax, wk[8] - ay, wk[12] - az
      local pw = world[1] or wA
      local fx, fy, fz = pw[3], pw[7], pw[11]
      local fl = sqrt(fx * fx + fy * fy + fz * fz)
      if fl > 1e-6 then fx, fy, fz = fx / fl, fy / fl, fz / fl end
      local px, py, pz = bx + fx * a * 0.5, by + fy * a * 0.5, bz + fz * a * 0.5
      local along = px * dx + py * dy + pz * dz
      px, py, pz = px - dx * along, py - dy * along, pz - dz * along
      local pl = sqrt(px * px + py * py + pz * pz)
      if pl > 1e-6 then
        px, py, pz = px / pl, py / pl, pz / pl
        local cosA = (a * a + d * d - b * b) / (2 * a * d)
        cosA = max(-1, min(1, cosA))
        local sinA = sqrt(1 - cosA * cosA)
        local kx = ax + dx * a * cosA + px * a * sinA
        local ky = ay + dy * a * cosA + py * a * sinA
        local kz = az + dz * a * cosA + pz * a * sinA
        -- hip: the knee onto its solved place
        local r = rotBetween(bx, by, bz, kx - ax, ky - ay, kz - az)
        if r then
          rotateWorld(wA, r)
          recomputeSubtree(sk, ch.j1, mul34)
        end
        -- knee: the end joint onto the target
        local wB, wE = world[ch.j2], world[ch["end"]]
        local r2 = rotBetween(wE[4] - wB[4], wE[8] - wB[8], wE[12] - wB[12], tx - wB[4], ty - wB[8], tz - wB[12])
        if r2 then
          rotateWorld(wB, r2)
          recomputeSubtree(sk, ch.j2, mul34)
        end
      end
    end
  end
end

return IK
