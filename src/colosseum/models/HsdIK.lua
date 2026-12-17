-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE GAME'S OWN TWO-BONE IK SOLVE (models round 3). No love.* here.
--
-- Ported from start.dol (sysdolphin's jobj.c as built into the game), run from the JObj
-- update 0x8019D9DC after the joint's usual matrix and its RObj constraints:
--
-- JOINT1 0x8019E460 (joint 1 = j1, its parent P, s = j1's scl or 1):
--   L1 = hint1.length * s.x; L2 = s.x * hint2.length * joint2's own scale x (0 if none)
--   T  = the average of the effector's constraint-1 targets' world positions (it is
--        written into the effector's translation, which JOINT2 then reads)
--   O  = P's world position (j1's own translation is not used); d = T - O, D2 = |d|^2
--   if D2 <= 1e-8 the joint keeps its matrix. Else the bend plane:
--     pole (constraint-3 refs of j1, averaged): q = pole - O, turned about d by
--       hint1.rotate x when that is not 0; z = d x q; y = z x d
--     no pole: z0 = j1's current world z column; y = z0 x d; z = d x y
--   z, y normalised (v / sqrt(v.v + 1e-10));
--   h2 = ((2 (L1^2 + L2^2) - D2) - (L1^2 - L2^2)^2 / D2) / 4, at least 0
--   a  = sqrt((L1^2 - h2) / D2), negated when L2^2 - h2 >= D2
--   h  = sqrt(h2), negated when joint 2's hint has flags bit 2 (0x4)
--   x  = normalise(d a + y h); j1's world = [x s.x | (z x x) s.y | z s.z | O]
-- JOINT2 0x8019DD00 (joint 2 = j2 under j1, s = j2's scl or 1):
--   K  = j1's position + normalise(j1's x column) * hint1.length * j1.scl.x
--   x  = normalise(T - K); y = normalise(j1's z column x x); z = x x y
--   j2's world = [x s.x | y s.y | z s.z | K]
--   (the joint-2 angle limits, RObj type 0x20000000 constraints 5 / 6, clamp the bend
--    about j1's z: no limit RObj exists on the disc, not ported)
-- Then the subtrees hang from the solved joints as usual (parent x local), the
-- effector placed by models/HsdEffector (0x8019DA78).
--
-- The chains come from the import (models/IkImport: <id>.cik); a model without a .cik
-- (a cache imported before this round) keeps SkeletonIK's reconstruction.

local M = {}
M.OFF = false
M.stats = { models = 0, solves = 0, skipped = 0 }

local sqrt, sin, cos = math.sqrt, math.sin, math.cos
local EPS = 1e-10
local ONE = { 1, 1, 1 }

local Sk, Eff
local function deps()
  Sk = Sk or require("src.colosseum.Skeleton")
  Eff = Eff or require("src.colosseum.models.HsdEffector")
end

local function inv(x, y, z) return 1 / sqrt(x * x + y * y + z * z + EPS) end

-- world of every joint below j, depth-first, with the effectors placed
local function hang(sk, j)
  local joints, world, localM, scl, has = sk.joints, sk.world, sk.localM, sk.scl, sk.hasScl
  local mul34 = Sk.mul34
  for k = j + 1, sk.n do
    local p = joints[k].parent or 0
    if p < j then break end
    mul34(world[k], world[p], localM[k])
    if joints[k].ikLen and p > 0 then Eff.place(world[k], world[p], joints[k].ikLen, has and has[p] and scl[p][1] or nil) end
  end
end

local function avg(world, list)
  local x, y, z, n = 0, 0, 0, 0
  for i = 1, #list do
    local w = world[list[i]]
    if w then x, y, z, n = x + w[4], y + w[8], z + w[12], n + 1 end
  end
  if n == 0 then return nil end
  return x / n, y / n, z / n
end

-- rotate v about the axis a (any length) by r radians (MTXRotAxisRad, then MTXMultVecSR)
local function rotAxis(vx, vy, vz, ax, ay, az, r)
  local l = sqrt(ax * ax + ay * ay + az * az)
  if l < 1e-20 then return vx, vy, vz end
  ax, ay, az = ax / l, ay / l, az / l
  local s, c = sin(r), cos(r)
  local t = 1 - c
  local m1, m2, m3 = t * ax * ax + c, t * ax * ay - s * az, t * ax * az + s * ay
  local m4, m5, m6 = t * ax * ay + s * az, t * ay * ay + c, t * ay * az - s * ax
  local m7, m8, m9 = t * ax * az - s * ay, t * ay * az + s * ax, t * az * az + c
  return m1 * vx + m2 * vy + m3 * vz, m4 * vx + m5 * vy + m6 * vz, m7 * vx + m8 * vy + m9 * vz
end
M.rotAxis = rotAxis

local function setWorld(w, x1, x2, x3, y1, y2, y3, z1, z2, z3, s, o1, o2, o3)
  w[1], w[5], w[9] = x1 * s[1], x2 * s[1], x3 * s[1]
  w[2], w[6], w[10] = y1 * s[2], y2 * s[2], y3 * s[2]
  w[3], w[7], w[11] = z1 * s[3], z2 * s[3], z3 * s[3]
  w[4], w[8], w[12] = o1, o2, o3
end

-- JOINT1; returns the target (the effector's new translation) or nil
function M.joint1(sk, c)
  local world, joints = sk.world, sk.joints
  local j1 = c.j1
  local w = world[j1]
  local tx, ty, tz = avg(world, c.targets)
  if not (w and tx) then return nil end
  local s = (sk.hasScl and sk.hasScl[j1]) and sk.scl[j1] or ONE
  local L1 = c.L1 * s[1]
  local L2 = 0
  if c.j2 > 0 and sk.chan[c.j2] then L2 = s[1] * (c.L2 * sk.chan[c.j2][7]) end
  local p = joints[j1].parent or 0
  local ox, oy, oz = 0, 0, 0
  if p > 0 and world[p] then ox, oy, oz = world[p][4], world[p][8], world[p][12] end
  local dx, dy, dz = tx - ox, ty - oy, tz - oz
  local D2 = dx * dx + dy * dy + dz * dz
  if D2 <= 1e-8 then return tx, ty, tz end
  local yx, yy, yz, zx, zy, zz
  local px, py, pz = nil, nil, nil
  if #c.poles > 0 then px, py, pz = avg(world, c.poles) end
  if px then
    local qx, qy, qz = px - ox, py - oy, pz - oz
    if c.rotx ~= 0 then qx, qy, qz = rotAxis(qx, qy, qz, dx, dy, dz, c.rotx) end
    zx, zy, zz = dy * qz - dz * qy, dz * qx - dx * qz, dx * qy - dy * qx
    yx, yy, yz = zy * dz - zz * dy, zz * dx - zx * dz, zx * dy - zy * dx
  else
    local ax, ay, az = w[3], w[7], w[11]
    yx, yy, yz = ay * dz - az * dy, az * dx - ax * dz, ax * dy - ay * dx
    zx, zy, zz = dy * yz - dz * yy, dz * yx - dx * yz, dx * yy - dy * yx
  end
  local k = inv(zx, zy, zz); zx, zy, zz = zx * k, zy * k, zz * k
  k = inv(yx, yy, yz); yx, yy, yz = yx * k, yy * k, yz * k
  local a2, b2 = L1 * L1, L2 * L2
  local h2 = 0.25 * ((2 * (a2 + b2) - D2) - (a2 - b2) * (a2 - b2) / D2)
  if not (h2 >= 0) then h2 = 0 end
  local f = (a2 - h2) / D2
  local along = f > 0 and sqrt(f) or 0
  local h = sqrt(h2)
  if c.flip == 1 then h = -h end
  if not (b2 - h2 < D2) then along = -along end
  local kx, ky, kz = dx * along + yx * h, dy * along + yy * h, dz * along + yz * h
  k = inv(kx, ky, kz); kx, ky, kz = kx * k, ky * k, kz * k
  -- y = z x x
  local ux, uy, uz = zy * kz - zz * ky, zz * kx - zx * kz, zx * ky - zy * kx
  setWorld(w, kx, ky, kz, ux, uy, uz, zx, zy, zz, s, ox, oy, oz)
  return tx, ty, tz
end

-- JOINT2 with the target T
function M.joint2(sk, c, tx, ty, tz)
  local world, joints = sk.world, sk.joints
  local j2 = c.j2
  local p = joints[j2] and joints[j2].parent or 0
  local w, pw = world[j2], p > 0 and world[p] or nil
  if not (w and pw) then return false end
  local ps = (sk.hasScl and sk.hasScl[p]) and sk.scl[p][1] or 1
  local ax, ay, az = pw[1], pw[5], pw[9]
  local k = inv(ax, ay, az) * c.L1 * ps
  local kx, ky, kz = pw[4] + ax * k, pw[8] + ay * k, pw[12] + az * k
  local xx, xy, xz = tx - kx, ty - ky, tz - kz
  k = inv(xx, xy, xz); xx, xy, xz = xx * k, xy * k, xz * k
  local zx, zy, zz = pw[3], pw[7], pw[11]
  local yx, yy, yz = zy * xz - zz * xy, zz * xx - zx * xz, zx * xy - zy * xx
  k = inv(yx, yy, yz); yx, yy, yz = yx * k, yy * k, yz * k
  zx, zy, zz = xy * yz - xz * yy, xz * yx - xx * yz, xx * yy - xy * yx
  local s = (sk.hasScl and sk.hasScl[j2]) and sk.scl[j2] or ONE
  setWorld(w, xx, xy, xz, yx, yy, yz, zx, zy, zz, s, kx, ky, kz)
  return true
end

-- after the forward pass (and the RObj position constraints)
function M.solve(sk)
  deps()
  local chains = sk._hik
  for i = 1, #chains do
    local c = chains[i]
    local tx, ty, tz = M.joint1(sk, c)
    if tx then
      hang(sk, c.j1)
      if c.j2 > 0 and M.joint2(sk, c, tx, ty, tz) then hang(sk, c.j2) end
      M.stats.solves = M.stats.solves + 1
    else
      M.stats.skipped = M.stats.skipped + 1
    end
  end
end

-- chains: models/IkImport chains (joint numbers of this skeleton)
function M.attachChains(sk, chains)
  if not (sk and type(chains) == "table") then return false end
  for _, c in ipairs(chains) do
    if c.j1 > sk.n or c.j2 > sk.n or c.eff > sk.n then return false end
    for _, t in ipairs(c.targets) do if t > sk.n then return false end end
    for _, t in ipairs(c.poles) do if t > sk.n then return false end end
  end
  sk._hik = chains
  sk.ik = sk.ik or {} -- Skeleton:pose solves only when sk.ik is set
  M.stats.models = M.stats.models + 1
  M.install()
  return true
end

-- CmdlMesh.load (models/MatAnim's line): the .cik next to the model's .canm
function M.attach(cm, cache, file)
  local sk = cm and cm.skin and cm.skin.skeleton
  if not sk or sk._hik ~= nil then return false end
  local path = type(file) == "string" and file:gsub("/m/([^/]+)%.cmdl$", "/a/%1.cik") or nil
  local bytes = path and path ~= file and cache and cache.read and cache:read(path)
  if type(bytes) ~= "string" then return false end
  local chains = require("src.colosseum.models.IkImport").parse(bytes)
  return chains and M.attachChains(sk, chains) or false
end

-- SkeletonIK.solve stands aside for a skeleton with the game's chains
function M.install()
  if M.installed then return end
  M.installed = true
  local IK = require("src.colosseum.SkeletonIK")
  local o = IK.solve
  IK.solve = function(sk, chains, mul34, ...)
    if sk._hik and not M.OFF then return M.solve(sk) end
    return o(sk, chains, mul34, ...)
  end
end

return M
