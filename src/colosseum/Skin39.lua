-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE ENVELOPE MODEL MATRIX (round 39). No love.* here.
--
-- Read from start.dol (sysdolphin's pobj.c / jobj.c as compiled into the
-- game): the envelope set-up 0x801AAEA8 builds each envelope matrix as
-- sum(weight * jointWorld * inverseBind) and then, before the view matrix,
-- multiplies it on the RIGHT by a matrix from 0x80197A64(owner), where the
-- owner is the JObj whose DObj holds the PObj:
--   * the owner is a SKELETON_ROOT (flag 0x2): no matrix (NULL) - and then a
--     single-weight envelope is the joint's matrix alone (joint-local
--     vertices; HsdScene's round-17 rule);
--   * else x = the nearest of the owner and its ancestors with flag 0x1 or
--     0x2 (SKELETON / SKELETON_ROOT);
--       x == owner          -> inverse(x.inverseBind)        (PSMTXInverse 0x800A2EB4)
--       x is SKELETON_ROOT  -> inverse(x.world) * owner.world (0x801A9DF0)
--       else                -> inverse(x.world * x.inverseBind) * owner.world.
-- So the vertex the GPU skins is world * inverseBind * M * p. Most models
-- have M = identity; models whose skinned joints hang under a scaled /
-- turned / lifted skeleton root (RAIKOU, ENTEI, LUGIA, GROUDON, ...: their
-- inverse binds are relative to that root) drew 1.2-4.6x too big, turned and
-- off their bones (the vertices circled the wrong pivots: RAIKOU's faint
-- rolled it through the floor). The port keeps its formula (world *
-- inverseBind) and bakes M into the bind-space vertices at import: exact
-- while the joints between x and the owner are not animated (the holder
-- joints seen are not); M is computed from the REST pose of that path, which
-- does not depend on the rest pose of the root (pkx_raikou's rest is its
-- faint's last frame).

local M = {}

M.FLAG_SKELETON, M.FLAG_ROOT = 0x1, 0x2

local function flags(dat, j) return dat:u32(j + 4) end
local function has(v, bit) return math.floor(v / bit) % 2 == 1 end

-- dat: HalDat; owner: JObj offset; worldOf(j): rest world (3x4 row-major,
-- 12 numbers); parentOf(j): the parent JObj offset or nil; mul, inverse:
-- 3x4 helpers. Returns M (12 numbers) or nil (no matrix / identity).
function M.matrix(dat, owner, worldOf, parentOf, mul, inverse)
  if not owner then return nil end
  local fo = flags(dat, owner)
  if has(fo, M.FLAG_ROOT) then return nil end
  local x = owner
  local guard = 0
  while x and guard < 256 do
    guard = guard + 1
    local f = flags(dat, x)
    if has(f, M.FLAG_SKELETON) or has(f, M.FLAG_ROOT) then break end
    x = parentOf(x)
  end
  if not x then return nil end
  local ibp = dat:ptr(x + 0x38)
  local ib
  if ibp then
    ib = {}
    for q = 0, 11 do ib[q + 1] = dat:f32(ibp + q * 4) end
  end
  local out
  if x == owner then
    if not ib then return nil end
    out = inverse(ib)
  elseif has(flags(dat, x), M.FLAG_ROOT) or not ib then
    out = mul(inverse(worldOf(x)), worldOf(owner))
  else
    out = mul(inverse(mul(worldOf(x), ib)), worldOf(owner))
  end
  return M.isIdentity(out) and nil or out
end

function M.isIdentity(m, eps)
  eps = eps or 1e-4
  local I = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }
  for k = 1, 12 do if math.abs(m[k] - I[k]) > eps then return false end end
  return true
end

return M
