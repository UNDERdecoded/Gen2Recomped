-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-11 (-- xdnat11): field native 35.110. Installed from XdCut1.install after XdNat10.
-- Env XDNAT11=0 = before (35.110 missing -> the VM's default 0).
-- FROM CODE (start.dol USA). Arguments: slot k = n.top(k); the receiver (a character) is n.recv.
--   * 35.110 (end, r, point) = class 35 case 0x801C58D0: P = the receiver's position (0x8029DD74 into 0x8047AAC8),
--     A = slot 1 (vector), r = slot 2 (number), B = slot 3 (vector); 0x801C666C (P, A, B, r) -> the low byte, returned
--     as an int (type 1). 0x801C666C: when PSVECDistance(P, A) < 20.0 (r2 - 0x5668) the answer is 0x8029E1B4 (P, A,
--     B, r); else the segment is split at M = (P + A) * 0.5 (r2 - 0x567C) and the answer is 1 when (P, M) hits, else
--     the (M, A) test. 0x8029E1B4 (P0, P1, B, r): the midpoint C = (P0 + P1) * 0.5, the yaw of P1 - P0 (0x802A013C:
--     atan2(dx, dz), wrapped), B - C turned by that yaw about the vertical (0x800B38D8 PSMTXRotAxisRad + 0x800EFEDC)
--     into the segment's frame, then HIT when |across| <= r AND |along| <= |P1 - C| (half the segment): the point lies
--     in the r-wide strip along the segment, height ignored. The split halves cover the same strip, so the whole test
--     is one strip test (kept as the game splits it).
--     Used by M2_building_3F get_tresure (6 calls): the player (char 128) is about to step to a spot (slot 1) next to
--     the treasure; when the other character's spot (slot 3, from 35.75 of char 130) lies within 5 / 10 of that path,
--     the script moves the step target around it.
--   RECONSTRUCTED: the rotation axis vector (0x80443114, .bss, set at run time) is taken as the one that turns the
--     segment onto the local z axis (the test is meaningless otherwise).
-- No game data here.

local M = { ON = os.getenv("XDNAT11") ~= "0" }
M.SPLIT = 20.0 -- r2 - 0x5668
M.stats = { n35110 = 0, hits = 0 }

local function num(v) return type(v) == "number" and v or 0 end
local function vec(v)
  if type(v) == "table" and type(v.v) == "table" then return { num(v.v[1]), num(v.v[2]), num(v.v[3]) } end
  return nil
end

-- ---- pure ---------------------------------------------------------------------------------------------
-- 0x8029E1B4: is B inside the strip of half-width r along the segment P0 -> P1 (XZ plane)?
function M.strip(p0, p1, b, r)
  local cx, cz = (p0[1] + p1[1]) * 0.5, (p0[3] + p1[3]) * 0.5
  local dx, dz = p1[1] - p0[1], p1[3] - p0[3]
  local half = math.sqrt((p1[1] - cx) ^ 2 + (p1[2] - (p0[2] + p1[2]) * 0.5) ^ 2 + (p1[3] - cz) ^ 2) -- PSVECDistance(C, P1): 3-D
  local len = math.sqrt(dx * dx + dz * dz)
  local ux, uz = 0, 1
  if len > 0 then ux, uz = dx / len, dz / len end
  local bx, bz = b[1] - cx, b[3] - cz
  local along = bx * ux + bz * uz
  local across = bx * uz - bz * ux
  return math.abs(across) <= r and math.abs(along) <= half
end

-- 0x801C666C: the long-segment split, then the strip test(s); true / false
function M.hit(p, a, b, r)
  local d = math.sqrt((a[1] - p[1]) ^ 2 + (a[2] - p[2]) ^ 2 + (a[3] - p[3]) ^ 2)
  if d < M.SPLIT then return M.strip(p, a, b, r) end
  local m = { (p[1] + a[1]) * 0.5, (p[2] + a[2]) * 0.5, (p[3] + a[3]) * 0.5 }
  if M.strip(p, m, b, r) then return true end
  return M.strip(m, a, b, r)
end

-- ---- natives ------------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  nat[35] = nat[35] or {}
  nat[35][110] = function(_, _, n)
    M.stats.n35110 = M.stats.n35110 + 1
    local actor = n and n.recv and s.actorOf and s:actorOf(n.recv)
    local a, b = vec(n and n.top and n.top(1)), vec(n and n.top and n.top(3))
    local rv = n and n.top and n.top(2)
    local r = rv and num(rv.v) or 0
    if not (actor and a and b) then return 0 end
    local p = { num(actor.x), num(actor.y), num(actor.z) }
    local h = M.hit(p, a, b, r)
    if h then M.stats.hits = M.stats.hits + 1 end
    if s.log then s:log(("xdnat11: 35.110 P(%.1f,%.1f) A(%.1f,%.1f) B(%.1f,%.1f) r %.1f -> %d"):format(p[1], p[3], a[1], a[3], b[1], b[3], r, h and 1 or 0)) end
    return h and 1 or 0
  end
end

function M.install(XS)
  if XS._xdnat11 then return end
  XS._xdnat11 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdnat11: 35.110 %d hits %d"):format(t.n35110, t.hits)
end

return M
