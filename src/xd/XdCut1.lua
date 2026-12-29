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
  pcall(function() require("src.xd.XdCut2").install(XS) end) -- xdcut2: the head looks 35.42 / 43 / 45 / 83
  pcall(function() require("src.xd.XdCut3").install(XS) end) -- xdcut3: clip sets 35.89 / 90, arrival ease 35.91 / 92, the head "!" 35.61, collision objects 46.16
  pcall(function() require("src.xd.XdCut5").install(XS) end) -- xdcut5: character collision 35.62, route pause 35.66, room light place 44.21
  pcall(function() require("src.xd.XdCut6").install(XS) end) -- xdcut6: camera natives 33.18 / 52 / 53 / 55 / 59 + 33.54 / 56's ease (XDCUT6=0 = before)
  pcall(function() require("src.xd.XdLight1").install(XS) end) -- xdlight1: the room lights 44.20 / 21 / 22 / 23 drawn (XDLIGHT1=0 = before)
  pcall(function() require("src.xd.XdCut7").install(XS) end) -- xdnat1: 35.94 / 95 eye blink, 35.103 motion rate, 35.104 walk / run stride (XDNAT1=0 = before)
  pcall(function() require("src.xd.XdCut8").install(XS) end) -- xdnat2: 35.96 / 97 talking mouth, 35.74 / 52 ride a set joint, 35.108 scale, the joint-clip blink (XDNAT2=0 = before)
  pcall(function() require("src.xd.XdCut9").install(XS) end) -- xdnat3: face-native state on hidden rows (stand-ins), the row follows 35.70's model (XDNAT3=0 = before)
  pcall(function() require("src.xd.XdNat5").install(XS) end) -- xdnat5: room-set clips 45.19 / 20 / 21 / 26 + the lift control 38.25, so 35.74 riders move (XDNAT5=0 = before)
  pcall(function() require("src.xd.XdNat6").install(XS) end) -- xdnat6: 0.137 random, 0.149 treasure objects, 35.23 make a character, 35.80 / 84 looks, 35.109, 42.26 battle texts, 35.83 pitch sign (XDNAT6=0 = before)
  pcall(function() require("src.xd.XdNat7").install(XS) end) -- xdnat7: 43.54 partner follows, 40.60 map (install), 40.61 / 40.62, 35.106 set motion, 0.153 distance, 0.147 treasure reach (XDNAT7=0 = before)
  pcall(function() require("src.xd.XdNat8").install(XS) end) -- xdnat8: 37.16 cry, 35.67 look, 35.112 spot shiny, 38.42 floor at a point, 45.35 lock, 43.24 rides, 40.67 / 68 money window, 43.29 / 30 money (XDNAT8=0 = before)
  pcall(function() require("src.xd.XdNat10").install(XS) end) -- xdnat10: 59.20 Shadow record state, 0.139 value pattern, 47.17 current song, 42.42 pending battle value, 58.21 sequence wait (XDNAT10=0 = before)
  pcall(function() require("src.xd.XdNat11").install(XS) end) -- xdnat11: 35.110 path-strip test (XDNAT11=0 = before)
  pcall(function() require("src.xd.XdNat15").install(XS) end) -- xdnat15: 39.19 thread by name, 43.20 pending start, 43.50 stick ease, 33.37 / 33.60 camera, 38.61 TV stop, 35.100 route, 47.33 jingle, 48.19 rumble (XDNAT15=0 = before)
  pcall(function() require("src.xd.XdNat16").install(XS) end) -- xdnat16: 42.37 / 42.36 pending whiteout byte, 42.40 lose payment + heal, 35.72 distance moved (XDNAT16=0 = before)
  pcall(function() require("src.xd.XdCut10").install(XS) end) -- xdcut7: the follow camera 33.17 / 18 / 21 / 33 / 62 / 63 + 33.26 / 33.39 (XDCUT7CAM=0 = before)
  pcall(function() require("src.xd.XdSnd8").install(XS) end) -- xdcut8: sound natives 47.23 / 24 / 25 / 27 / 31 + 45.31 (XDCUT8SND=0 = before)
  pcall(function() require("src.xd.XdCut11").install(XS) end) -- xdcut9: 38.41 lift ride with characters, 38.23 floor link + door sound, 38.57 / 38.66 chamber checks (XDCUT9=0 = before)
  pcall(function() require("src.xd.XdCut12").install(XS) end) -- xdcut10: 35.44 look at a point, 35.18 clip restart, 35.64 clip blend, 35.77 idle, 35.113 route off, 45.29 set clip + rate, 0.159 fps, 49.19 mail screen, 45.25 logged (XDCUT10=0 = before)
  pcall(function() require("src.xd.XdCut13").install(XS) end) -- xdcut11: 45.16 temporary model spawn (character-row files) + 0.158 its CHARACTER value + 45.17 release (XDCUT11=0 = before)
  pcall(function() require("src.xd.XdCut14").install(XS) end) -- xdcut12: MT. BATTLE 40.35 move deleter's slot picker + 40.77 / 40.78 the MEW tutor's quiz (XDCUT12=0 = before)
  pcall(function() require("src.xd.XdCut15").install(XS) end) -- xdcut15: the MOVE TUTOR (M3_cave_1F_2 TEACHER LADY): 40.65 list window 0xE5, 40.66 / 40.69 taught flags, 40.79 party screen, 37.36 / 37.37 / 0.152 (XDCUT15=0 = before)
  pcall(function() require("src.xd.XdCut16").install(XS) end) -- xdcut16: window 0xAF from data (40.58), 40.42 GBA trade no-link outcome, 40.63 photo continue (XDCUT16=0 = before)
end

return M
