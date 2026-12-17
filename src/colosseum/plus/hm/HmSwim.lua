-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 10 (user, 2026-12-16): WES SWIMS - a procedural swim on his own disc rig at run time.
--
-- The disc has no swimming motion for Wes (round 8 tipped his walk clip forward: "a tilted walk"). This
-- module poses his field skeleton itself, every frame, from his REST pose (read from the user's cache at
-- run time - nothing from the disc is stored here; only joint ROLES are found, by the rig's shape):
--   * SWIM (moving): a front crawl - the arms circle in turn (overhead, the pull under the chest, the
--     high-elbow recovery over the back), a six-beat flutter kick (thighs, knees, pointed feet), the body
--     rolling with the stroke, the head lifted to look ahead, the coat tails waving behind; the body lies
--     near-flat along the heading with a slow bob.
--   * TREAD (still): upright-ish, arms sculling at the sides, an eggbeater leg cycle, a slow bob and sway.
--   * the two blend by his speed (per joint quaternion nlerp, smoothed); entering the water blends from the
--     clip pose to the swim over EASE_IN seconds (palette blend), leaving it ends the swim.
-- Joint roles (found from the rest pose): root (the legs' and spine's common parent), spine / chest /
-- head (the chain to the highest joint), arms (the chest's side children: clavicle -> upper arm ->
-- forearm), legs (the IK effectors' parent chains: thigh -> shin -> ankle), flaps (every other subtree
-- under the root: Wes's coat tails). A rig without these roles keeps the clip pose (the pitch only).
-- Model space: x side, y up, z forward (FieldActor: forward = +z at facing 0).

local M = {}
M.stats = { poses = 0, rigs = 0, noRig = 0, blends = 0 }
M.EASE_IN = 0.35      -- s: clip pose -> swim when he enters the water
M.MOVE_FULL = 18      -- u/s: full swim at this speed or above
M.MOVE_RATE = 3.5     -- 1/s: how fast the tread <-> swim weight follows
M.PITCH_SWIM = 84     -- degrees: body forward tilt while swimming
M.PITCH_TREAD = 12    -- ... while treading
M.LIFT = 9            -- u: off the sea floor
M.PIVOT = 7           -- u: the body's middle height (the tilt turns about it)
M.STROKE_HZ = { 0.42, 0.78 } -- arm cycles per second: slow swim .. full speed
M.TREAD_HZ = 0.55

local sin, cos, rad, sqrt = math.sin, math.cos, math.rad, math.sqrt

-- ---- quaternions (w, x, y, z) ------------------------------------------------------------------
local function qaxis(ax, a)
  local h = a * 0.5
  local s = sin(h)
  if ax == "x" then return { cos(h), s, 0, 0 } elseif ax == "y" then return { cos(h), 0, s, 0 } end
  return { cos(h), 0, 0, s }
end
local function qmul(a, b)
  return { a[1] * b[1] - a[2] * b[2] - a[3] * b[3] - a[4] * b[4],
           a[1] * b[2] + a[2] * b[1] + a[3] * b[4] - a[4] * b[3],
           a[1] * b[3] - a[2] * b[4] + a[3] * b[1] + a[4] * b[2],
           a[1] * b[4] + a[2] * b[3] - a[3] * b[2] + a[4] * b[1] }
end
-- product of rotations applied right to left: q(list[1]) * q(list[2]) * ...
local function qchain(...)
  local q = { 1, 0, 0, 0 }
  for _, r in ipairs({ ... }) do q = qmul(q, qaxis(r[1], r[2])) end
  return q
end
local function nlerp(a, b, t)
  local d = a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4]
  local s = d < 0 and -1 or 1
  local q = { a[1] + (s * b[1] - a[1]) * t, a[2] + (s * b[2] - a[2]) * t, a[3] + (s * b[3] - a[3]) * t, a[4] + (s * b[4] - a[4]) * t }
  local n = sqrt(q[1] * q[1] + q[2] * q[2] + q[3] * q[3] + q[4] * q[4])
  if n < 1e-9 then return { 1, 0, 0, 0 } end
  return { q[1] / n, q[2] / n, q[3] / n, q[4] / n }
end
local function qmat(q)
  local w, x, y, z = q[1], q[2], q[3], q[4]
  return { 1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y),
           2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x),
           2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y) }
end
M.qchain, M.qmat, M.nlerp = qchain, qmat, nlerp

-- ---- the rig's roles ---------------------------------------------------------------------------
-- sk: a Skeleton (joints with parent, ikLen; restWorld). Returns the roles or nil, why.
function M.findRig(sk)
  if not (sk and sk.joints and sk.restWorld) then return nil, "no skeleton" end
  local n = sk.n or #sk.joints
  local parent = {}
  for i = 1, n do parent[i] = sk.joints[i].parent or 0 end
  local function pos(i) local w = sk.restWorld[i]; return w[4], w[8], w[12] end
  local function under(i, a) while i and i > 0 do if i == a then return true end; i = parent[i] end; return false end
  -- legs: the IK effectors' chains (effector -> shin -> thigh)
  local legs = {}
  for i = 1, n do
    if sk.joints[i].ikLen then
      local shin = parent[i]
      local thigh = shin and parent[shin]
      if thigh and thigh > 0 then legs[#legs + 1] = { thigh = thigh, shin = shin, ankle = i, x = (pos(thigh)) } end
    end
  end
  if #legs ~= 2 then return nil, "legs " .. #legs end
  -- the head: the highest joint; its chain down to the legs' common ancestor
  local head, hy = nil, -math.huge
  for i = 1, n do local _, y = pos(i); if y > hy then head, hy = i, y end end
  local chest = parent[head]
  local root
  do -- the deepest common ancestor of the head and both thighs
    local a = legs[1].thigh
    while a and a > 0 do
      if under(legs[2].thigh, a) and under(head, a) then root = a; break end
      a = parent[a]
    end
  end
  if not (root and chest and chest > 0) then return nil, "no root / chest" end
  local spine = {}
  do local j = chest; while j and j > 0 and j ~= root do table.insert(spine, 1, j); j = parent[j] end end
  -- arms: the chest's children other than the head chain, each as clavicle -> upper -> fore
  local arms = {}
  for i = 1, n do
    if parent[i] == chest and i ~= head and not under(head, i) then
      local c1 = i
      local c2, c3
      for k = 1, n do if parent[k] == c1 then c2 = k; break end end
      for k = 1, n do if c2 and parent[k] == c2 then c3 = k; break end end
      local x = pos(c1)
      if c2 and math.abs(x) > 0.3 then arms[#arms + 1] = { clav = c1, upper = c2, fore = c3, side = x > 0 and 1 or -1 } end
    end
  end
  if #arms ~= 2 then return nil, "arms " .. #arms end
  -- flaps: the root's other subtrees (not spine, not legs)
  local flaps = {}
  for i = 1, n do
    if under(i, root) and i ~= root then
      local inLeg = false
      for _, l in ipairs(legs) do
        local hipTop = l.thigh
        while parent[hipTop] ~= root and parent[hipTop] > 0 do hipTop = parent[hipTop] end
        if under(i, hipTop) then inLeg = true end
      end
      local inSpine = under(i, spine[1] or chest)
      if not inLeg and not inSpine then
        local d, j = 0, i
        while j ~= root and j > 0 do d = d + 1; j = parent[j] end
        flaps[#flaps + 1] = { j = i, depth = d }
      end
    end
  end
  for _, l in ipairs(legs) do l.side = l.x > 0 and 1 or -1 end
  return { root = root, spine = spine, chest = chest, head = head, arms = arms, legs = legs, flaps = flaps, parent = parent, n = n }
end

-- ---- the poses (per joint delta rotations in REST model space) ---------------------------------
-- swim: phase p (radians of the arm cycle), t (seconds)
function M.swimDeltas(rig, p, t)
  local d = {}
  d[rig.root] = qchain({ "y", rad(-20) * sin(p) })                        -- the roll with the stroke
  if rig.spine[1] then d[rig.spine[1]] = qchain({ "x", rad(4) * sin(3 * p) }) end
  d[rig.head] = qchain({ "x", rad(-28) })                                -- looking ahead
  for _, a in ipairs(rig.arms) do
    local s = a.side
    local th = p + (s > 0 and 0 or math.pi)
    th = th % (2 * math.pi)
    -- the arm from its T-pose side direction to the stroke circle: overhead -> under the chest -> hip -> back
    d[a.upper] = qchain({ "x", th }, { "z", s * rad(72) })
    local bend = 22 + (th > math.pi and 62 or 14) * math.abs(sin(th))
    if a.fore then d[a.fore] = qchain({ "y", -s * rad(bend) }) end
  end
  local k = 3 * p -- six-beat flutter: three kicks per leg per arm cycle
  for _, l in ipairs(rig.legs) do
    local kk = l.side > 0 and k or k + math.pi
    d[l.thigh] = qchain({ "x", rad(16) * sin(kk) })
    d[l.shin] = qchain({ "x", rad(14 + 18 * math.max(0, -sin(kk + 0.6))) })
    d[l.ankle] = qchain({ "x", rad(62) })                               -- pointed feet
  end
  for _, fl in ipairs(rig.flaps) do
    d[fl.j] = qchain({ "x", rad(7) * sin(t * 4.2 + fl.depth * 0.9 + fl.j * 0.37) - rad(6) })
  end
  return d
end

-- tread: t (seconds)
function M.treadDeltas(rig, t)
  local d = {}
  local w = 2 * math.pi * M.TREAD_HZ * t
  d[rig.root] = qchain({ "y", rad(5) * sin(w * 0.5) })
  d[rig.head] = qchain({ "x", rad(-6) })
  for _, a in ipairs(rig.arms) do
    local s = a.side
    -- arms down and out, sculling forward and back
    d[a.upper] = qchain({ "y", s * rad(22) * sin(w) }, { "z", s * rad(-52) })
    if a.fore then d[a.fore] = qchain({ "y", -s * rad(28 + 10 * sin(w + 1)) }) end
  end
  for _, l in ipairs(rig.legs) do
    local ph = l.side > 0 and w or w + math.pi
    d[l.thigh] = qchain({ "x", rad(-14 - 14 * (0.5 + 0.5 * sin(ph))) }, { "z", l.side * rad(6) })
    d[l.shin] = qchain({ "x", rad(38 + 24 * (0.5 + 0.5 * sin(ph + 1.4))) })
    d[l.ankle] = qchain({ "x", rad(30) })
  end
  for _, fl in ipairs(rig.flaps) do
    d[fl.j] = qchain({ "x", rad(5) * sin(t * 2.4 + fl.depth + fl.j * 0.41) }, { "z", rad(3) * sin(t * 1.7 + fl.j) })
  end
  return d
end

-- ---- applying deltas -----------------------------------------------------------------------------
local function inv34(m) return require("src.colosseum.Skeleton").inverse34(m) end
local function mul34(o, a, b) return require("src.colosseum.Skeleton").mul34(o, a, b) end

-- the per-skeleton constants: each joint's rest transform relative to its parent, the parents' inverses
function M.prepare(sk, rig)
  local c = { rel = {}, invP = {}, world = {}, pal = {} }
  for i = 1, sk.n do
    local p = rig.parent[i]
    local W = sk.restWorld[i]
    if p and p > 0 then
      c.invP[i] = inv34(sk.restWorld[p])
      local r = {}
      mul34(r, c.invP[i], W)
      c.rel[i] = r
    else
      c.rel[i] = { W[1], W[2], W[3], W[4], W[5], W[6], W[7], W[8], W[9], W[10], W[11], W[12] }
    end
    c.world[i] = {}
  end
  for k = 1, sk.np * 12 do c.pal[k] = 0 end
  return c
end

-- world matrices from deltas: world_i = world_p * inv(rest_p) * [R_i * restRot_i | restPos_i]
function M.compose(sk, rig, c, deltas)
  local tmpL, rot = {}, {}
  for i = 1, sk.n do
    local p = rig.parent[i]
    local L = c.rel[i]
    local q = deltas[i]
    if q then
      local R = qmat(q)
      local W = sk.restWorld[i]
      rot[1] = R[1] * W[1] + R[2] * W[5] + R[3] * W[9]; rot[2] = R[1] * W[2] + R[2] * W[6] + R[3] * W[10]; rot[3] = R[1] * W[3] + R[2] * W[7] + R[3] * W[11]; rot[4] = W[4]
      rot[5] = R[4] * W[1] + R[5] * W[5] + R[6] * W[9]; rot[6] = R[4] * W[2] + R[5] * W[6] + R[6] * W[10]; rot[7] = R[4] * W[3] + R[5] * W[7] + R[6] * W[11]; rot[8] = W[8]
      rot[9] = R[7] * W[1] + R[8] * W[5] + R[9] * W[9]; rot[10] = R[7] * W[2] + R[8] * W[6] + R[9] * W[10]; rot[11] = R[7] * W[3] + R[8] * W[7] + R[9] * W[11]; rot[12] = W[12]
      if p and p > 0 then mul34(tmpL, c.invP[i], rot); L = tmpL else L = rot end
    end
    local w = c.world[i]
    if p and p > 0 then mul34(w, c.world[p], L) else for k = 1, 12 do w[k] = L[k] end end
  end
  -- the palette: world * inverse bind (Skeleton's formula)
  local t = {}
  for k = 1, sk.np do
    local j = sk.palette[k]
    local w, iv = c.world[j], sk.invRest[j]
    if w and iv then
      mul34(t, w, iv)
      local o = (k - 1) * 12
      for q = 1, 12 do c.pal[o + q] = t[q] end
    end
  end
  return c.pal
end

-- the blended deltas: tread <-> swim by m (0..1)
function M.deltas(rig, st)
  local a = M.treadDeltas(rig, st.t)
  if st.m <= 0.001 then return a end
  local b = M.swimDeltas(rig, st.phase, st.t)
  if st.m >= 0.999 then return b end
  local out = {}
  for i = 1, rig.n do
    local qa, qb = a[i], b[i]
    if qa or qb then out[i] = nlerp(qa or { 1, 0, 0, 0 }, qb or { 1, 0, 0, 0 }, st.m) end
  end
  return out
end

-- ---- the actor hook --------------------------------------------------------------------------------
local function skeletonOf(p) return p and p.m and p.m.mesh and p.m.mesh.skin and p.m.mesh.skin.skeleton end

-- start swimming: wraps the actor's skeleton pose (per instance) and its world matrix
function M.start(p)
  if not p or rawget(p, "plusSwimSt") then return rawget(p or {}, "plusSwimSt") end
  local st = { t = 0, phase = 0, m = 0, w = 0, lastX = p.x, lastZ = p.z, speed = 0 }
  p.plusSwimSt = st
  local sk = skeletonOf(p)
  if sk then
    local rig, why = M.findRig(sk)
    if rig then
      st.rig, st.sk = rig, sk
      st.c = M.prepare(sk, rig)
      M.stats.rigs = M.stats.rigs + 1
      if not rawget(sk, "_plusSwimWrap") then
        sk._plusSwimWrap = true
        local S = getmetatable(sk).__index
        sk.pose = function(self, clip, frame)
          local pal = S.pose(self, clip, frame)
          local s = self._plusSwimOn
          if not (s and s.rig and s.c) then return pal end
          local sp = M.compose(self, s.rig, s.c, M.deltas(s.rig, s))
          local w = s.w or 1
          if w >= 0.999 then for k = 1, self.np * 12 do pal[k] = sp[k] end
          else for k = 1, self.np * 12 do pal[k] = pal[k] + (sp[k] - pal[k]) * w end; M.stats.blends = M.stats.blends + 1 end
          M.stats.poses = M.stats.poses + 1
          return pal
        end
      end
      sk._plusSwimOn = st
    else
      st.noRig = why
      M.stats.noRig = M.stats.noRig + 1
    end
  end
  -- the body: T(x, y + lift + bob + pivot, z) * Ry(facing) * Rx(pitch) * T(0, -pivot, 0)
  p.world = function(self)
    local r = rad(self.facing or 0)
    local c, s = cos(r), sin(r)
    local pitch = rad(M.PITCH_TREAD + (M.PITCH_SWIM - M.PITCH_TREAD) * st.m) * st.w
    local cp, sp = cos(pitch), sin(pitch)
    local bob = sin(st.t * (2.0 + 0.8 * st.m)) * (1.4 - 0.6 * st.m) * st.w
    local H = M.PIVOT
    -- R = Ry * Rx : rows
    local r11, r12, r13 = c, s * sp, s * cp
    local r21, r22, r23 = 0, cp, -sp
    local r31, r32, r33 = -s, c * sp, c * cp
    local ty = self.y + (M.LIFT + bob) * st.w + H
    return { r11, r12, r13, self.x - r12 * H,
             r21, r22, r23, ty - r22 * H,
             r31, r32, r33, self.z - r32 * H,
             0, 0, 0, 1 }
  end
  return st
end

-- per frame while under water
function M.update(p, dt)
  local st = rawget(p, "plusSwimSt") or M.start(p)
  if not st then return end
  st.t = st.t + dt
  st.w = math.min(1, st.w + dt / M.EASE_IN)
  local dx, dz = (p.x - st.lastX), (p.z - st.lastZ)
  st.lastX, st.lastZ = p.x, p.z
  local v = dt > 0 and sqrt(dx * dx + dz * dz) / dt or 0
  if v > 400 then v = 0 end -- (a warp)
  st.speed = st.speed + (v - st.speed) * math.min(1, dt * 8)
  local target = math.min(1, st.speed / M.MOVE_FULL)
  st.m = st.m + (target - st.m) * math.min(1, dt * M.MOVE_RATE)
  local hz = M.STROKE_HZ[1] + (M.STROKE_HZ[2] - M.STROKE_HZ[1]) * st.m
  st.phase = (st.phase + dt * 2 * math.pi * hz) % (2 * math.pi * 6)
end

-- out of the water: the clip pose and the plain world matrix again
function M.stop(p)
  if not p then return end
  local st = rawget(p, "plusSwimSt")
  if st and st.sk and st.sk._plusSwimOn == st then st.sk._plusSwimOn = nil end
  p.plusSwimSt = nil
  p.world = nil
end

return M
