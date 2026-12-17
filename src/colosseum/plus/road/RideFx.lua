-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, round 5: the RIDE FEEL around the disc's journey bike
-- (COLOSSEUM_PLUS.md 15.6), all by reference to the player's own disc models.
--
--   * SLOPE PITCH / ROLL: four contact points under the bike (front / back
--     along the heading, left / right across it) give the ground's pitch and
--     roll; a lean into turns (steer x speed) adds to the roll; the bike's
--     model matrix is T * Ry(heading) * Rx(-pitch) * Rz(roll), smoothed.
--   * A RIDER-LESS PARKED BIKE: the journey models are one skinned model each
--     (bike_hizuki = bike + Wes + Rui, bike_pokemon = bike + Wes + two
--     POKeMON in the sidecar). Every character in them hangs from a joint
--     whose flags' low byte is 0x86 (the character roots: bike_hizuki 38 and
--     96, bike_pokemon 62, 93 and 118 - read from the model at run time, no
--     numbers kept); hiding = those subtrees' skin palette entries collapsed
--     to zero (their vertices degenerate, nothing is drawn), done per model
--     instance after each pose. The bike, its sidecar, the seat and the foot
--     pegs (joints outside those subtrees) stay.
--   * DUST: field/Bike35's journey dust bank (the disc's bike_effect, on Ps35)
--     attached to a small stand-in for World34's journey whose path matrix is
--     the bike's model matrix; it runs while the bike moves faster than
--     DUST_MIN, its generator restarts as on the journey; drawn like there.

local M = {}
M.DUST_MIN = 30          -- u/s
M.LEAN_MAX = 0.32        -- rad at full steer and speed
M.CONTACT_FWD = 13       -- u from the centre to the front / back wheel contact
M.CONTACT_SIDE = 6
M.SMOOTH = 10            -- 1/s, how fast pitch / roll follow the ground
M.BIKE_LEAN = 0.2        -- round 6: the share of the turn lean the sidecar bike itself takes (the riders take the rest on their bones)
M.stats = { hides = 0, dustAttached = 0, dustFrames = 0 }

local cos, sin, atan2 = math.cos, math.sin, math.atan2

-- row-major 4x4: T(x, y, z) * Ry(yaw) * Rx(-pitch) * Rz(roll)
function M.matrix(x, y, z, yaw, pitch, roll)
  local cy, sy = cos(yaw), sin(yaw)
  local cp, sp = cos(-pitch), sin(-pitch)
  local cr, sr = cos(roll), sin(roll)
  -- Ry
  local a = { cy, 0, sy, 0, 1, 0, -sy, 0, cy }
  -- Rx(-pitch)
  local b = { 1, 0, 0, 0, cp, -sp, 0, sp, cp }
  -- Rz(roll)
  local c = { cr, -sr, 0, sr, cr, 0, 0, 0, 1 }
  local function mul(p, q)
    local r = {}
    for i = 0, 2 do
      for j = 0, 2 do
        r[i * 3 + j + 1] = p[i * 3 + 1] * q[j + 1] + p[i * 3 + 2] * q[3 + j + 1] + p[i * 3 + 3] * q[6 + j + 1]
      end
    end
    return r
  end
  local m = mul(mul(a, b), c)
  return { m[1], m[2], m[3], x, m[4], m[5], m[6], y, m[7], m[8], m[9], z, 0, 0, 0, 1 }
end

-- the ground's pitch and roll under a bike at (x, z) heading h (sample(x, z) -> y)
function M.ground(sample, x, z, h)
  local fx, fz = sin(h), cos(h)
  local rx, rz = cos(h), -sin(h)
  local F, B = M.CONTACT_FWD, M.CONTACT_SIDE
  local yf = sample(x + fx * F, z + fz * F)
  local yb = sample(x - fx * F, z - fz * F)
  local yr = sample(x + rx * B, z + rz * B)
  local yl = sample(x - rx * B, z - rz * B)
  local pitch = atan2(yf - yb, 2 * F)
  local roll = atan2(yr - yl, 2 * B)
  return pitch, roll, (yf + yb + yr + yl) / 4
end

-- the character roots of a skeleton (joint flags low byte 0x86) and every joint under them
function M.riderJoints(sk)
  local hide, roots = {}, {}
  if not sk then return hide, roots end
  for j = 1, sk.n do
    local p = sk.joints[j].parent or 0
    local fl = sk.joints[j].flags or 0
    if fl % 256 == 0x86 then hide[j] = true; roots[#roots + 1] = j
    elseif p > 0 and hide[p] then hide[j] = true end
  end
  return hide, roots
end

-- per instance: wrap the skeleton's palette so hidden joints collapse (state.hidden on / off)
-- round 6: and LEAN THE RIDERS ON THEIR BONES: every character subtree's palette entries are
-- turned about the model's forward axis (+z, the journey model's heading) through a pivot at
-- the rider's seat (the subtree's joints' lower-quarter height under its root), so Wes and Rui
-- lean into a turn while the sidecar bike stays on its wheels (a sidecar rig does not bank).
function M.installHide(actor)
  local sk = actor and actor.m and actor.m.mesh and actor.m.mesh.skin and actor.m.mesh.skin.skeleton
  if not sk or rawget(sk, "_plusHide") then return sk ~= nil end
  local hide, roots = M.riderJoints(sk)
  local rootOf = {}
  for j = 1, sk.n do
    if hide[j] then
      local fl = sk.joints[j].flags or 0
      if fl % 256 == 0x86 then rootOf[j] = j else rootOf[j] = rootOf[sk.joints[j].parent or 0] end
    end
  end
  local slots, slotRoot = {}, {}
  for k = 1, sk.np do
    local j = sk.palette[k]
    if hide[j] then slots[#slots + 1] = k; slotRoot[k] = rootOf[j] end
  end
  sk._plusHide = { slots = slots, slotRoot = slotRoot, roots = roots, rootOf = rootOf, on = false, lean = 0 }
  local S = getmetatable(sk).__index
  sk._palette = function(self)
    S._palette(self)
    local h = self._plusHide
    if h and h.on then
      local pal = self.pal
      for _, k in ipairs(h.slots) do
        local o = (k - 1) * 12
        for q = 1, 12 do pal[o + q] = 0 end
      end
      M.stats.hides = M.stats.hides + 1
    elseif h and h.lean ~= 0 then
      M.leanPalette(self, h)
    end
  end
  return true
end

-- the seat pivot of each rider root: x / z of the root, y = the lower quarter of its subtree's joints
function M.pivots(sk, h)
  local ys = {}
  for j, r in pairs(h.rootOf) do
    local w = sk.world[j]
    if w then ys[r] = ys[r] or {}; ys[r][#ys[r] + 1] = w[8] end
  end
  local out = {}
  for _, r in ipairs(h.roots) do
    local w = sk.world[r]
    local list = ys[r] or {}
    table.sort(list)
    local y = list[math.max(1, math.floor(#list * 0.25 + 0.5))] or (w and w[8]) or 0
    if w then out[r] = { w[4], y, w[12] } end
  end
  return out
end

-- pal' = T(p) * Rz(lean) * T(-p) * pal for the rider slots (row-major 3 x 4)
function M.leanPalette(sk, h)
  local piv = M.pivots(sk, h)
  local c, s = cos(h.lean), sin(h.lean)
  local pal = sk.pal
  for _, k in ipairs(h.slots) do
    local p = piv[h.slotRoot[k]]
    if p then
      local o = (k - 1) * 12
      local r0 = { pal[o + 1], pal[o + 2], pal[o + 3], pal[o + 4] - p[1] }
      local r1 = { pal[o + 5], pal[o + 6], pal[o + 7], pal[o + 8] - p[2] }
      for q = 1, 4 do
        pal[o + q] = c * r0[q] - s * r1[q]
        pal[o + 4 + q] = s * r0[q] + c * r1[q]
      end
      pal[o + 4] = pal[o + 4] + p[1]
      pal[o + 8] = pal[o + 8] + p[2]
    end
  end
  M.stats.leans = (M.stats.leans or 0) + 1
end

function M.setLean(actor, rad)
  local sk = actor and actor.m and actor.m.mesh and actor.m.mesh.skin and actor.m.mesh.skin.skeleton
  if sk and sk._plusHide then sk._plusHide.lean = rad or 0; return true end
  return false
end

function M.setHidden(actor, on)
  local sk = actor and actor.m and actor.m.mesh and actor.m.mesh.skin and actor.m.mesh.skin.skeleton
  if sk and sk._plusHide then sk._plusHide.on = on and true or false; return true end
  return false
end

-- ---- dust ------------------------------------------------------------------------------
-- a stand-in journey for Bike35.attach: f, frames, pathMatrix, update, draw
function M.newDust(f, W)
  local j = { f = f, frames = 0, W = W }
  function j:pathMatrix() return self.W end
  function j:update(dt) self.frames = self.frames + dt * 60 end
  function j:draw() end
  local ok, err = pcall(require("src.colosseum.field.Bike35").attach, j, f)
  if not ok or not j._ps35 then return nil, ok and "no bike dust bank in the cache" or tostring(err) end
  M.stats.dustAttached = M.stats.dustAttached + 1
  return j
end

-- per frame: emit only while moving (the system still ages its particles when stopped)
function M.updateDust(j, dt, speed, W)
  if not j then return end
  j.W = W
  if math.abs(speed) >= M.DUST_MIN then
    j:update(dt)
    M.stats.dustFrames = M.stats.dustFrames + 1
  else
    local e = j._ps35
    if e and e.sys then
      j.frames = j.frames + dt * 60
      local want = math.floor(j.frames)
      for _ = e.done + 1, math.min(want, e.done + 8) do e.sys:update() end
      e.done = math.max(e.done, math.min(want, e.done + 8))
    end
  end
end

function M.particles(j)
  local e = j and j._ps35
  if not (e and e.sys) then return 0 end
  local n = 0
  for _ in pairs(e.sys.parts or e.sys.particles or {}) do n = n + 1 end
  return n
end

return M
