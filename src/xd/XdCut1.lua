-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CUTSCENES-1 (-- xdcut1): SCRIPTED WALKS AT THE SCRIPT'S OWN SPEED (native 35.50).
-- Installed at the end of Xd6Field's install (outermost of the field natives). Env XDCUT50=0 = before.
-- FROM CODE (start.dol, USA):
--   * 35.50 (v) = case 0x801C473C -> 0x802996B0 (character, v): |v| < 1e-5 (r2-0x45F0 / -0x45EC) -> the
--     character's walk-to speed +0x58 = 0 and the idle clip +0x164; v < 1.5 (r2-0x45C0) -> +0x58 = the row's
--     walk speed +0x20 (+0x15C = 0; a walking / running clip switches to the walk clip +0x168); else
--     +0x58 = the run speed +0x24 (+0x15C = 1; clip +0x16C = run).
--   * +0x58 starts as the walk speed (0x8029EE34: +0x58 = +0x20); the walk-to mover copies +0x58 into the
--     live speed +0x28 (0x80298978). The walk-to natives 35.36 (bool, x, y, z) / 35.37 (bool, vec) /
--     35.38 (char, dist, bool) all reach 0x8029D3A0, whose first argument is a BOOL (turn first: +0xE)
--     - the port read "mode >= 2 = run" from it, so every scripted walk walked.
--   * The scripts: 35.50 (2) 176 calls, (1) 31, (0) 1 (kit census). Paths (35.56 -> 0x802A388C) use the
--     walk speed +0x20 itself (+0x28 = +0x20; the bool picks move mode 3 / 2): NOT changed here.
-- RECONSTRUCTED: 35.50 (0) keeps the walk speed for the port's movers (the game would leave a later
-- walk-to standing still; one call in all scripts); 35.50 does not change a walk already under way
-- (the code writes +0x58 only).
-- No game data here.

local M = { ON = os.getenv("XDCUT50") ~= "0" }
M.EPS, M.RUN_AT = 1e-5, 1.5
M.stats = { set = 0, runs = 0, walks = 0 }

local function arg1(n)
  local v = n and n.top and n.top(1)
  return v and type(v.v) == "number" and v.v or 0
end

-- 35.50's value -> 0 stand / 1 walk / 2 run (0x802996B0's thresholds)
function M.mode(v)
  if math.abs(v) < M.EPS then return 0 end
  if v < M.RUN_AT then return 1 end
  return 2
end

-- after a walk-to native started a.move: the speed the script set last (default walk)
function M.apply(a)
  if not (M.ON and a and a.move) then return end
  local m = a.speed50 or 1
  a.speedK = m == 2 and 2 or 1
  if m == 2 then M.stats.runs = M.stats.runs + 1 else M.stats.walks = M.stats.walks + 1 end
end

function M.natives(s, nat)
  nat[35] = nat[35] or {}
  local ch = nat[35]
  ch[50] = function(_, _, n)
    local a = s.actorOf and s:actorOf(n.recv)
    if a and M.ON then
      a.speed50 = M.mode(arg1(n))
      M.stats.set = M.stats.set + 1
    end
    return 0
  end
  for _, k in ipairs({ 36, 37, 38 }) do
    local f = ch[k]
    if f then
      ch[k] = function(vm, th, n)
        local r = f(vm, th, n)
        local a = s.actorOf and s:actorOf(n.recv)
        if a then M.apply(a) end
        return r
      end
    end
  end
end

function M.install(XS)
  if XS._xdcut1 then return end
  XS._xdcut1 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
end

return M
