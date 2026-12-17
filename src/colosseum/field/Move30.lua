-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- NATIVE 111: "IS THE PLAYER STEERING?" (round 30, from code).
--
-- start.dol 0x801CB2B8 (no arguments) looks up the pad record whose id is 1
-- (0x80401C10, 0x6C-byte records found by their +0x00 id - the id every
-- field / menu reader passes, 64 call sites; it is NOT the second port as
-- round 29 read it) and answers 1 when the held buttons' low four bits
-- (+0x24: the D-pad) are not 0, or the main stick's X (+0x26) or Y (+0x27)
-- is beyond +-2 (0x800F7A7C / 0x800F7A08); else 0.
--
-- Story use: Agate's grandparents' house (M3_houseC_1F). Grandpa's talk after
-- Mt. Battle sets the script's global 1; the room's main loop waits for
-- global 1 AND native 111 - the moment Wes moves off after the talk - and
-- then plays the follow-up lines and sets the lab's map flag and its
-- companion flag. Before round 30 the native was not handled (0), so the
-- lab never appeared on the world map.
--
-- The port's pad is Field:readMove (keyboard arrows / WASD, a gamepad's left
-- stick past its 0.2 dead zone, the touch stick): any direction = 1. The
-- game's +-2 stick threshold is finer than the port's dead zone (the port's
-- own choice, so a resting stick does not count).

local M = {}
M.N = 111
M.stats = { calls = 0, yes = 0 }

-- 1 when the player holds a direction (field f), else 0; pure for tests
function M.steering(f)
  if not f or type(f.readMove) ~= "function" then return 0 end
  local ok, ix, iy, mag = pcall(f.readMove, f)
  if not ok then return 0 end
  if (tonumber(mag) or 0) > 0 or (tonumber(ix) or 0) ~= 0 or (tonumber(iy) or 0) ~= 0 then return 1 end
  return 0
end

function M.install(scripts, t)
  local f = scripts.f
  t[M.N] = function()
    M.stats.calls = M.stats.calls + 1
    local r = M.steering(f)
    if r == 1 then M.stats.yes = M.stats.yes + 1 end
    return r
  end
end

return M
