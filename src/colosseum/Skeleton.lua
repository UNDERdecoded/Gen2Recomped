-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- A CACHED SKELETON + ITS POSE (renderer-neutral; no love.* here).
--
-- The .cmdl keeps skinned vertices in BIND space (HsdScene skin mode) and
-- per vertex up to four palette joints. The skinning matrix of a joint is
--   M_j = world_j(animated) * inverseBind_j
-- -- the game's own formula: an envelope vertex gets
--   sum(w * world_anim * inverseBind) * v. The bind pose is NOT always the
-- JObj rest pose (Torchic's rest has the body moved and turned), so with no
-- clip the model shows its rest pose, as the static path drew it. A joint
-- without an inverse bind on the disc stores the inverse of its rest world.
--
-- Joint local matrix: T * Rz * Ry * Rx * S (HsdScene.mat). Animated channels
-- (HsdAnim: 1-3 rotation, 4-6 translation, 7-9 scale) replace the rest
-- value of that channel; the rest stays.
--
-- round 4: legs with IK flags are solved after the forward pass
-- (SkeletonIK) when a clip plays; S.noIK = true turns it off.
--
-- pose(clip, frame) -> fills self.palette: 12 floats per palette entry,
-- row-major 3x4 (rows: x, y, z), flat, 1-based.

local A = require("src.colosseum.HsdAnim")

local S = {}
S.__index = S

local sin, cos = math.sin, math.cos

local function inverse34(m)
  local a, b, c, d = m[1], m[2], m[3], m[4]
  local e, f, g, h = m[5], m[6], m[7], m[8]
  local i, j, k, l = m[9], m[10], m[11], m[12]
  local c00, c01, c02 = f * k - g * j, c * j - b * k, b * g - c * f
  local c10, c11, c12 = g * i - e * k, a * k - c * i, c * e - a * g
  local c20, c21, c22 = e * j - f * i, b * i - a * j, a * f - b * e
  local det = a * c00 + b * c10 + c * c20
  if math.abs(det) < 1e-20 then return { 1, 0, 0, -d, 0, 1, 0, -h, 0, 0, 1, -l } end
  local id = 1 / det
  c00, c01, c02 = c00 * id, c01 * id, c02 * id
  c10, c11, c12 = c10 * id, c11 * id, c12 * id
  c20, c21, c22 = c20 * id, c21 * id, c22 * id
  return { c00, c01, c02, -(c00 * d + c01 * h + c02 * l),
           c10, c11, c12, -(c10 * d + c11 * h + c12 * l),
           c20, c21, c22, -(c20 * d + c21 * h + c22 * l) }
end
S.inverse34 = inverse34

-- local TRS -> 3x4 into `o` (no allocation)
local function trs(o, rx, ry, rz, sx, sy, sz, tx, ty, tz)
  local sx_, cx = sin(rx), cos(rx)
  local sy_, cy = sin(ry), cos(ry)
  local sz_, cz = sin(rz), cos(rz)
  o[1] = cy * cz * sx; o[2] = (sx_ * sy_ * cz - cx * sz_) * sy; o[3] = (cx * sy_ * cz + sx_ * sz_) * sz; o[4] = tx
  o[5] = cy * sz_ * sx; o[6] = (sx_ * sy_ * sz_ + cx * cz) * sy; o[7] = (cx * sy_ * sz_ - sx_ * cz) * sz; o[8] = ty
  o[9] = -sy_ * sx; o[10] = sx_ * cy * sy; o[11] = cx * cy * sz; o[12] = tz
end

-- o = a * b (3x4 affine); o may not alias a or b
local function mul34(o, a, b)
  local a1, a2, a3, a4, a5, a6, a7, a8, a9, a10, a11, a12 =
    a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8], a[9], a[10], a[11], a[12]
  local b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12 =
    b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12]
  o[1] = a1 * b1 + a2 * b5 + a3 * b9; o[2] = a1 * b2 + a2 * b6 + a3 * b10
  o[3] = a1 * b3 + a2 * b7 + a3 * b11; o[4] = a1 * b4 + a2 * b8 + a3 * b12 + a4
  o[5] = a5 * b1 + a6 * b5 + a7 * b9; o[6] = a5 * b2 + a6 * b6 + a7 * b10
  o[7] = a5 * b3 + a6 * b7 + a7 * b11; o[8] = a5 * b4 + a6 * b8 + a7 * b12 + a8
  o[9] = a9 * b1 + a10 * b5 + a11 * b9; o[10] = a9 * b2 + a10 * b6 + a11 * b10
  o[11] = a9 * b3 + a10 * b7 + a11 * b11; o[12] = a9 * b4 + a10 * b8 + a11 * b12 + a12
end
S.mul34, S.trs = mul34, trs

-- joints: { {parent, r={}, s={}, t={}} } (CmdlFormat.parse .skin.joints);
-- palette: 1-based joint per palette entry.
function S.new(joints, palette)
  local self = setmetatable({ joints = joints, palette = palette, n = #joints, np = #palette }, S)
  self.world, self.restWorld, self.invRest, self.localM = {}, {}, {}, {}
  self.chan = {} -- per joint the 9 current channel values
  for i, j in ipairs(joints) do
    self.world[i], self.localM[i] = {}, {}
    self.chan[i] = { j.r[1], j.r[2], j.r[3], j.t[1], j.t[2], j.t[3], j.s[1], j.s[2], j.s[3] }
  end
  self:_compute()
  for i = 1, self.n do
    local w = self.world[i]
    self.restWorld[i] = { w[1], w[2], w[3], w[4], w[5], w[6], w[7], w[8], w[9], w[10], w[11], w[12] }
    local ib = joints[i].invBind
    self.invRest[i] = (ib and #ib == 12) and ib or inverse34(w)
  end
  -- round 4: two-bone leg IK chains (SkeletonIK; the field characters)
  local okIk, chains = pcall(require("src.colosseum.SkeletonIK").chains, self)
  self.ik = (okIk and chains and #chains > 0) and chains or nil
  self.pal = {}
  for k = 1, self.np * 12 do self.pal[k] = 0 end
  self:_palette()
  return self
end

local IDENT = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }

local Eff = require("src.colosseum.models.HsdEffector") -- models: IK effectors
local Scl = require("src.colosseum.models.HsdScl") -- models: HSD's parent-scale compensation (0x801A3600 / 0x801A8884)
S.classicalOnly = false -- models: true = the pre-models classical T * R * S
local P62 = require("src.colosseum.render.gfx.GfxPose62") -- droid602: cheaper poses, the same numbers

-- droid602: S:_compute with P62.LOCAL: a joint whose nine channel values are its last pose's, under a parent whose scale
-- did not change, keeps its local matrix (six sines / cosines and up to forty products a joint). kept[i] = the nine values
-- localM[i] was built from; moved[i] = the joint's scl may differ from the last pose's
function S:_locals62()
  local joints, localM, chan, scl, has = self.joints, self.localM, self.chan, self.scl, self.hasScl
  local kept, moved, skip = self.kept62, self.moved62, self.skip2
  if not kept or self.classical62 ~= S.classicalOnly then
    kept, moved = {}, {}
    for i = 1, self.n do kept[i] = {} end
    self.kept62, self.moved62, self.classical62 = kept, moved, S.classicalOnly
  end
  for i = 1, self.n do
    local k = kept[i]
    if skip and skip[i] then k[1] = nil; moved[i] = true
    else
      local c = chan[i]
      local p = joints[i].parent
      local up = p and p > 0 and p < i
      local c1, c2, c3, c4, c5, c6, c7, c8, c9 = c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9]
      local sc = k[1] == nil or k[7] ~= c7 or k[8] ~= c8 or k[9] ~= c9 or (up and moved[p]) or false
      if sc or k[1] ~= c1 or k[2] ~= c2 or k[3] ~= c3 or k[4] ~= c4 or k[5] ~= c5 or k[6] ~= c6 then
        local l = localM[i]
        trs(l, c1, c2, c3, c7, c8, c9, c4, c5, c6)
        local ps = (up and has[p]) and scl[p] or nil
        if ps and not S.classicalOnly then Scl.compensate(l, ps) end
        if sc then has[i] = Scl.scl(joints[i].flags, c7, c8, c9, ps, scl[i]) ~= nil end
        k[1], k[2], k[3], k[4], k[5], k[6], k[7], k[8], k[9] = c1, c2, c3, c4, c5, c6, c7, c8, c9
      end
      moved[i] = sc
    end
  end
end

function S:_compute()
  local joints, world, localM, chan = self.joints, self.world, self.localM, self.chan
  local scl, has = self.scl, self.hasScl -- models
  if not scl then scl, has = {}, {}; for i = 1, self.n do scl[i] = { 1, 1, 1 } end; self.scl, self.hasScl = scl, has end -- models
  local skip = self.skip2 -- fgait2: whole branches a follower's gait places itself this frame (follow/FollowGait; nil otherwise)
  if P62.LOCAL then -- droid602: (the loop below with its local matrices made above, only where they changed)
    self:_locals62()
    for i = 1, self.n do if not (skip and skip[i]) then
      local p = joints[i].parent
      local w = p and p > 0 and p < i and world[p]
      mul34(world[i], w or IDENT, localM[i])
      if w and joints[i].ikLen and not S.classicalOnly then Eff.place(world[i], w, joints[i].ikLen, has[p] and scl[p][1] or nil) end
    end end
    return
  end
  self.kept62 = nil -- droid602
  for i = 1, self.n do if not (skip and skip[i]) then
    local c = chan[i]
    local l = localM[i]
    trs(l, c[1], c[2], c[3], c[7], c[8], c[9], c[4], c[5], c[6])
    local p = joints[i].parent
    do -- models: the parent's scl, then this joint's (HsdScl)
      local ps = (p and p > 0 and p < i and has[p]) and scl[p] or nil
      if ps and not S.classicalOnly then Scl.compensate(l, ps) end
      has[i] = Scl.scl(joints[i].flags, c[7], c[8], c[9], ps, scl[i]) ~= nil
    end
    -- parents come before children in the depth-first order
    mul34(world[i], (p and p > 0 and p < i) and world[p] or IDENT, l)
    if joints[i].ikLen and p and p > 0 and p < i and not S.classicalOnly then -- models: the IK effector's place (HsdEffector, 0x8019DA78)
      Eff.place(world[i], world[p], joints[i].ikLen, has[p] and scl[p][1] or nil)
    end
  end end
end

-- models: after SkeletonIK turned the chains (it rebuilds subtrees as parent x local), put the
-- effectors back where HSD puts them and rebuild what hangs from them
function S:_effectors()
  local joints, world, localM, scl, has = self.joints, self.world, self.localM, self.scl, self.hasScl
  for i = 1, self.n do
    local p = joints[i].parent
    if joints[i].ikLen and p and p > 0 and p < i then
      Eff.place(world[i], world[p], joints[i].ikLen, has and has[p] and scl[p][1] or nil)
      for k = i + 1, self.n do
        local q = joints[k].parent or 0
        if q < i then break end
        mul34(world[k], world[q], localM[k])
      end
    end
  end
end

local tmp = {}
function S:_palette()
  local pal, world, inv = self.pal, self.world, self.invRest
  if P62.LOCAL then -- droid602: mul34 straight into the palette (the same products and sums; it went through a scratch matrix)
    local list = self.palette
    for k = 1, self.np do
      local j = list[k]
      local a, b = world[j], inv[j]
      if a then
        local o = k * 12
        local b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11, b12 = b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12]
        local x, y, z = a[1], a[2], a[3]
        pal[o - 11], pal[o - 10], pal[o - 9], pal[o - 8] = x * b1 + y * b5 + z * b9, x * b2 + y * b6 + z * b10, x * b3 + y * b7 + z * b11, x * b4 + y * b8 + z * b12 + a[4]
        x, y, z = a[5], a[6], a[7]
        pal[o - 7], pal[o - 6], pal[o - 5], pal[o - 4] = x * b1 + y * b5 + z * b9, x * b2 + y * b6 + z * b10, x * b3 + y * b7 + z * b11, x * b4 + y * b8 + z * b12 + a[8]
        x, y, z = a[9], a[10], a[11]
        pal[o - 3], pal[o - 2], pal[o - 1], pal[o] = x * b1 + y * b5 + z * b9, x * b2 + y * b6 + z * b10, x * b3 + y * b7 + z * b11, x * b4 + y * b8 + z * b12 + a[12]
      end
    end
    return
  end
  for k = 1, self.np do
    local j = self.palette[k]
    local w, iv = world[j], inv[j]
    if w then
      mul34(tmp, w, iv)
      local o = (k - 1) * 12
      for q = 1, 12 do pal[o + q] = tmp[q] end
    end
  end
end

-- Pose at a clip frame (a CanmFormat.decodeClip result); clip nil = rest.
function S:pose(clip, frame)
  local joints, chan = self.joints, self.chan
  for i = 1, self.n do
    local j, c = joints[i], chan[i]
    c[1], c[2], c[3] = j.r[1], j.r[2], j.r[3]
    c[4], c[5], c[6] = j.t[1], j.t[2], j.t[3]
    c[7], c[8], c[9] = j.s[1], j.s[2], j.s[3]
  end
  if clip then
    local skip = self.skip2 -- fgait2
    if P62.ON then P62.sample(clip, frame, chan, skip) -- droid602: the same values, each channel's keys walked once
    else for ji, tracks in pairs(clip.tracks) do
      local c = not (skip and skip[ji]) and chan[ji]
      if c then
        for ch, tr in pairs(tracks) do
          local v = A.evaluate(tr.keys, frame + tr.start)
          if v and v == v then c[ch] = v end
        end
      end
    end end -- droid602
  end
  if self.chanHook then pcall(self.chanHook, self, chan, clip, frame) end -- strength2: a procedural pose over the clip (plus/hm/WesPush34)
  self:_compute()
  if self.ik and clip and not S.noIK then require("src.colosseum.SkeletonIK").solve(self, self.ik, mul34); self:_effectors() end -- models: _effectors
  self:_palette()
  return self.pal
end

return S
