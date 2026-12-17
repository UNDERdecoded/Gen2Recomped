-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- HSD'S PARENT-SCALE COMPENSATION (models round 1). No love.* here.
--
-- Read from start.dol (sysdolphin jobj.c as built into the game):
--   * HSD_JObjSetupMatrixSub 0x801A3600: each runtime JObj keeps an
--     accumulated scale vector `scl` (JObj +0x74). A joint WITHOUT the
--     CLASSICAL_SCALE flag (0x8) gets scl = its scale x its parent's scl (or
--     its own scale when the parent has none); a joint WITH 0x8 copies its
--     parent's scl (none when the parent has none). The local matrix is then
--     made by 0x801A8884 (HSD_MtxSRT; 0x801A86B4 for quaternion joints,
--     flag 0x20000) from the joint's scale / rotation / translation AND the
--     parent's scl (whenever the parent has one, whatever the joint's own
--     flags), and concatenated with the parent's matrix (0x800A2D98).
--   * HSD_MtxSRT 0x801A8884 with a parent scl ps: element [r][c] of R * S is
--     multiplied by ps[c] / ps[r] (the diagonal is left alone), the
--     reciprocal being 1 / (ps + eps) for ps >= 0, 1 / (ps - eps) below
--     (eps = FLT_EPSILON, 0x80478ACC); the translation is unchanged. So
--     local = T * Sp^-1 * R * Sp * S: a child turns in its parent's UNSCALED
--     space, and a non-uniform scale up the chain stretches without
--     shearing. With a uniform (or no) parent scale this is the classical
--     T * R * S.
-- The port built every joint classically; on a chain with a non-uniform
-- scale the children sheared and flew off (pkx_cotoise's damage clip scales
-- its neck 0.02 / 1.4 / 46 on z: the head drew 20 units under the floor).

local M = {}

M.FLAG_CLASSICAL = 0x8
M.EPS = 1.1920928955078125e-07

local floor = math.floor

local function recip(v)
  if v >= 0 then return 1 / (v + M.EPS) end
  return 1 / (v - M.EPS)
end
M.recip = recip

function M.classical(flags) return floor((flags or 0) / M.FLAG_CLASSICAL) % 2 == 1 end

-- o: a 3x4 row-major local matrix already holding T * R * S (12 numbers,
-- 1-based); ps: the parent's scl {x, y, z}. Applies the compensation in place.
-- Returns true when it changed anything.
function M.compensate(o, ps)
  local px, py, pz = ps[1], ps[2], ps[3]
  if px == py and py == pz then return false end
  local ix, iy, iz = recip(px), recip(py), recip(pz)
  -- row 0 (x): columns y, z
  o[2] = o[2] * py * ix; o[3] = o[3] * pz * ix
  -- row 1 (y): columns x, z
  o[5] = o[5] * px * iy; o[7] = o[7] * pz * iy
  -- row 2 (z): columns x, y
  o[9] = o[9] * px * iz; o[10] = o[10] * py * iz
  return true
end

-- The joint's own scl from its flags, its scale and its parent's scl (nil =
-- none). `into` (optional) is reused. Returns the scl table or nil.
function M.scl(flags, sx, sy, sz, ps, into)
  if M.classical(flags) then
    if not ps then return nil end
    into = into or {}
    into[1], into[2], into[3] = ps[1], ps[2], ps[3]
    return into
  end
  into = into or {}
  if ps then into[1], into[2], into[3] = sx * ps[1], sy * ps[2], sz * ps[3]
  else into[1], into[2], into[3] = sx, sy, sz end
  return into
end

M.stats = { compensated = 0 }

return M
