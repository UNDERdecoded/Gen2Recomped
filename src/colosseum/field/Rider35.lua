-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE JOURNEY'S RIDER SEATED (round 35): the rider models' joint
-- constraints (Robj35Import: HSD RObjs, JObj references with the POSITION
-- constraint) applied after the forward pass: a constrained joint takes its
-- target joint's world position (its rotation stays its own), then its
-- subtree is recomputed; leg IK (SkeletonIK) runs after, as before.
--
-- FROM DATA: which joint follows which (the model's own RObjs); the clip
-- (0x80025F84: clip 0, looping) and the attach joint (move_demo set 0's
-- joint 0, 0x801CB61C) are round 34's, unchanged.
-- RECONSTRUCTED: HSD's constraint evaluation order (RObj update inside the
-- JObj matrix setup) is taken as "after every joint's FK"; the IK hints
-- (kind 0xC) are not read (SkeletonIK bends knees forward as before);
-- effector constraints are left to SkeletonIK (it finds the same targets).

local M = {}
M.stats = { applied = 0, riders = 0 }

local function recomputeSubtree(sk, j, mul34)
  local joints, world, localM = sk.joints, sk.world, sk.localM
  for k = j + 1, sk.n do
    local p = joints[k].parent or 0
    if p < j then break end
    mul34(world[k], world[p], localM[k])
  end
end

function M.apply(sk)
  local list = sk.cnst35
  if not list then return end
  local S = require("src.colosseum.Skeleton")
  local IKk = require("src.colosseum.SkeletonIK").kind
  for _, c in ipairs(list) do
    local w, t = sk.world[c.joint], sk.world[c.target]
    if w and t and c.flags % 16 == 1 and IKk(sk.joints[c.joint].flags) ~= 3 then
      w[4], w[8], w[12] = t[4], t[8], t[12]
      recomputeSubtree(sk, c.joint, S.mul34)
      M.stats.applied = M.stats.applied + 1
    end
  end
end

function M.patchSkeleton()
  local S = require("src.colosseum.Skeleton")
  if S._rider35 then return end
  S._rider35 = true
  local oCompute = S._compute
  function S:_compute(...)
    local r = oCompute(self, ...)
    if self.cnst35 then M.apply(self) end
    return r
  end
end

function M.doc(f)
  if f._robj35 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Robj35Import").PATH)
    f._robj35 = ok and type(v) == "table" and v or false
  end
  return f._robj35 or nil
end

-- the journey's rider (World34's J): its skeleton gets the model's constraints
function M.attach(j, f)
  local d = M.doc(f)
  local r = j.rider
  local rec = d and d.models and j.riderName and d.models[j.riderName]
  local sk = r and r.m and r.m.mesh and r.m.mesh.skin and r.m.mesh.skin.skeleton
  if not (rec and sk) or (rec.joints and rec.joints ~= sk.n) then return false end
  M.patchSkeleton()
  sk.cnst35 = rec.list
  M.stats.riders = M.stats.riders + 1
  return true
end

return M
