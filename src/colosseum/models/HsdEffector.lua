-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE IK EFFECTOR'S PLACE (models round 1). No love.* here.
--
-- Read from start.dol (sysdolphin jobj.c as built into the game): the JObj
-- update 0x8019D9DC first builds the joint's matrix as usual (class method
-- +0x40 = the matrix set-up 0x801A3600: parent x T * R * S), then by the IK
-- kind (flags & 0x600000):
--   0x200000 JOINT1 -> 0x8019E460, 0x400000 JOINT2 -> 0x8019DD00 (the two-
--     bone solve; it runs only when the chain's effector has an active JObj
--     reference RObj, HSD_RObjGetByType(effector->robj, 0x10000000, 1) at
--     0x8019E630 - else the chain keeps its keyed / rest rotations);
--   0x600000 EFFECTOR (0x8019DA78): when its PARENT (the joint 2) has an IK
--     hint RObj (HSD_RObjGetByType(parent->robj, 0x40000000, 0)), the
--     effector's world TRANSLATION is replaced by
--       parent.position + normalize(parent's world x axis) * hint.boneLength
--       * parent.scl.x   (parent.scl.x = 1 when the parent has no scl)
--     (the rotation part stays parent x local). The effector's own
--     translation is NOT used then - on the disc it holds the chain's rest
--     target in the model's root space, so the plain parent x T placed the
--     effector (and whatever hangs from it) far away: the Phenac palm's
--     fronds stood outside the plaza wall on a long stretched stalk.
-- The IK hint RObjDesc (JObjDesc +0x3C chain; flags & 0x70000000 ==
-- 0x40000000) points at { f32 bone length, f32 rotate x } (+0x08).

local M = {}

M.KIND_EFFECTOR = 3
M.TYPE_IKHINT = 0x40000000

local floor, sqrt = math.floor, math.sqrt

function M.kind(flags) return floor((flags or 0) / 0x200000) % 4 end

-- the IK hint bone length of a JObjDesc (dat: HalDat), or nil
function M.hintLength(dat, jobj)
  local r = jobj and dat:ptr(jobj + 0x3C)
  local guard = 0
  while r and guard < 16 do
    guard = guard + 1
    local f = dat:u32(r + 4)
    if floor(f / 0x10000000) % 8 == 4 then
      local h = dat:ptr(r + 8)
      if h then
        local len = dat:f32(h)
        if len == len then return len end
      end
      return nil
    end
    r = dat:ptr(r)
  end
  return nil
end

-- w: the effector's world (3x4 row-major, 12 numbers, 1-based), filled by
-- parent x local; pw: the parent's world; len: the parent's hint length;
-- sx: the parent's scl.x (nil = 1). Replaces w's translation in place.
function M.place(w, pw, len, sx)
  local ax, ay, az = pw[1], pw[5], pw[9]
  local l = sqrt(ax * ax + ay * ay + az * az)
  if l < 1e-12 then return false end
  local k = len * (sx or 1) / l
  w[4], w[8], w[12] = pw[4] + ax * k, pw[8] + ay * k, pw[12] + az * k
  return true
end

return M
