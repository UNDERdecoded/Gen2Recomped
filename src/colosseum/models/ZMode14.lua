-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- Z MODE AND ALPHA TEST PER MATERIAL, AS THE GAME SETS THEM (models round 14).
--
-- USER BUGS: palm fronds drawn UNDER the characters seen from above and gone (sky over them) seen from
-- below; the Outskirt Stand woman's (obasan_b1) hair / dress parts showing their far side through the near one.
-- ROOT CAUSE: CmdlMesh never wrote depth for a translucent part. The game's PE setup 0x801B29E4 (r3 = the
-- MObj's PEDesc, r4 = its render mode):
--   * no PEDesc: blend = render mode bit 30 (XLU) ? BLEND(SRCALPHA, INVSRCALPHA) : NONE;
--     z = (compare on, rm & 0x08000000 ? ALWAYS : LEQUAL, update = !(rm & 0x20000000 NO_ZUPDATE));
--     XLU and update -> z after texturing + alpha compare GREATER 0 (cut-outs that still write depth);
--     otherwise -> alpha compare ALWAYS.
--   * a PEDesc (MObjDesc +0x14): flags byte +0 (bit 0 colour update, 1 alpha update, 2 dst alpha, 3 z before
--     texturing, 4 z compare, 5 z UPDATE, 6 dither), +1 / +2 alpha refs, +4..+7 blend, +8 z func,
--     +9 / +A / +B alpha compare 0 / op / compare 1.
-- On the disc (scratch models14 lua/zcensus14.lua over 1,761 model DATs): 1,981 MObjs are XLU without
-- NO_ZUPDATE and no PEDesc (Phenac's palms, M1_out / M1_out_bf: rm 0x40004012, cull none); 338 XLU PEDescs
-- update z with an alpha test (GREATER 127 on 231 - people's hair, skirts, obasan_b1; > 252 on 92 - POKeMON
-- fins / fur; > 0 on 15); 72 non-XLU PEDesc blends update z. All of them drew with no depth write.
--
-- IMPORT (HsdScene meshFor "-- models r14" lines: mesh.zFlags = M.encode, added into the CmdlFormat material flags;
-- parsed back as mat.zmode = flags >> 14): from bit 14 the flags carry
--   bit 0 recorded, bit 1 z update, bit 2 z compare, bit 3 alpha test always passes, bits 4-11 the alpha ref T
--   (pass when alpha * 255 > T), bit 12 the test is not a plain "greater than" (T = the lowest pass - 1),
--   bit 13 z func ALWAYS.
-- RUN TIME (CmdlMesh.fromBytes / draw "-- models r14" lines): recorded parts use it; older caches use the
-- rule "XLU by render mode or a PEDesc blend -> depth written unless NO_ZUPDATE", alpha cut 0.5 for PEDesc
-- parts (the common ref 127), ~0 for the rest. CM.Z14 = false restores the old drawing (comparisons).

local M = {}

local floor = math.floor
local function bit(v, n) return floor(v / 2 ^ n) % 2 == 1 end

-- GX compare functions 0 NEVER .. 7 ALWAYS
local function cmp(fn, a, ref)
  if fn == 0 then return false elseif fn == 1 then return a < ref elseif fn == 2 then return a == ref
  elseif fn == 3 then return a <= ref elseif fn == 4 then return a > ref elseif fn == 5 then return a ~= ref
  elseif fn == 6 then return a >= ref end
  return true
end

-- the alpha compare as (always, T, odd): pass set {a > T} (odd: not exactly that shape)
function M.alphaTest(c0, r0, op, c1, r1)
  local pass, all, lowest = {}, true, nil
  for a = 0, 255 do
    local x, y = cmp(c0, a, r0), cmp(c1, a, r1)
    local p
    if op == 0 then p = x and y elseif op == 1 then p = x or y elseif op == 2 then p = x ~= y else p = x == y end
    pass[a] = p
    if not p then all = false end
    if p and not lowest then lowest = a end
  end
  if all then return true, 0, false end
  if not lowest then return false, 255, true end -- never passes
  local odd = false
  for a = lowest, 255 do if not pass[a] then odd = true; break end end
  return false, lowest - 1 < 0 and 0 or lowest - 1, odd or lowest == 0
end

-- the material flags addend (bits 14+) for an MObj (nil: none)
function M.encode(dat, mobj)
  if not mobj then return nil end
  local rm = dat:u32(mobj + 4) or 0
  local pep = dat:ptr(mobj + 0x14)
  local upd, cmpOn, always, ref, odd, zAlways
  if pep then
    local fl = dat:u8(pep)
    cmpOn, upd = bit(fl, 4), bit(fl, 5)
    zAlways = dat:u8(pep + 8) == 7
    always, ref, odd = M.alphaTest(dat:u8(pep + 9), dat:u8(pep + 1), dat:u8(pep + 0x0A), dat:u8(pep + 0x0B), dat:u8(pep + 2))
  else
    cmpOn, upd = true, not bit(rm, 29)
    zAlways = bit(rm, 27)
    if bit(rm, 30) and upd then always, ref, odd = false, 0, false else always, ref, odd = true, 0, false end
  end
  local v = 1 + (upd and 2 or 0) + (cmpOn and 4 or 0) + (always and 8 or 0) + (ref % 256) * 16 + (odd and 4096 or 0) + (zAlways and 8192 or 0)
  return v * 16384
end

-- a key piece so MObjs whose z / alpha test differ never share a material
function M.key(dat, mobj)
  local v = M.encode(dat, mobj)
  return v and ("|z" .. floor(v / 16384)) or ""
end

-- material flags -> { update, compare, always, ref, odd, zAlways } or nil (not recorded: older caches)
function M.decode(flags)
  local v = floor((flags or 0) / 16384)
  if v % 2 == 0 then return nil end
  return { update = bit(v, 1), compare = bit(v, 2), always = bit(v, 3), ref = floor(v / 16) % 256, odd = bit(v, 12), zAlways = bit(v, 13) }
end

-- CmdlMesh.fromBytes: the part's depth mode + translucent alpha cut
function M.apply(part, mat)
  local z = mat.zmode and M.decode(mat.zmode * 16384) or nil
  if z then
    part.zRec = true
    part.zWrite = z.compare and z.update
    part.zFunc = (not z.compare or z.zAlways) and "always" or "lequal"
    part.alphaCut = z.always and 0.02 or (z.ref + 0.5) / 255
  else
    local pe = mat.pe and (mat.pe.type or 0) ~= 0
    part.xluZ = floor((mat.renderMode or 0) / 2 ^ 30) % 2 == 1 or pe
    if part.xluZ and not part.noZUpdate then part.alphaCut = pe and (127.5 / 255) or 0.02 end
  end
end

return M
