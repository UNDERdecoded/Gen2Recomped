-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 43: LOOPING CHARACTER PATHS (user report: Phenac's boy who chases the
-- CASTFORM round the pond stands still).
--
-- The characters that walk a route do it from their row's BEHAVIOUR function
-- (the character row's +0x10, run by FieldScene11): native 72 (who, n) starts
-- a path, 73 (who, x, y, z) adds a point, 74 (who, mode) starts it, 69 (who,
-- f) sets its speed, then a loop of native 71 (one frame each).
--
-- Read in start.dol (USA):
--   * native 74 = 0x80183E5C: the path object's +0x6A (the point index) = 0,
--     +0x58 (speed) = the default, +0x55 = 1, and +0x54 (the MODE) = 3 when
--     the argument is non-zero, else 2.
--   * the per-frame path step (0x8018524C, reached from the character update's
--     switch on +0x54 at 0x80181938: modes 2 and 3 both call it, with r4 = 0
--     / 1): when the index (+0x6A) reaches the point count (+0x68), MODE 3
--     sets the index back to 0 (0x80185528) - the walk goes on round the
--     points for ever; mode 2 ends the path.
--   * native 69 = 0x80184948 stores its float at +0x58 (the path speed); the
--     scripts call it AFTER native 74 (which resets it).
-- The port's native 74 (FieldCutscene) ignored the mode: every path ended
-- after one lap. Phenac's pond: the boy (row 7, behaviour fn 10, when story
-- flags 993 and 996 are set) and the CASTFORM (row 24, fn 34) both run a
-- 36-point circle in mode 1 -> 3.
--
-- No game data here.

local M = {}
M.stats = { loops = 0, laps = 0 }
M.ENABLED = true -- false: the old one-lap paths (comparison runs)

local function num(v) return type(v) == "number" and v or 0 end

-- the PATH_GO native wrapped: remember the mode on the character
function M.installNatives(scripts, t)
  local C = require("src.colosseum.field.FieldCutscene")
  local n = C.N and C.N.PATH_GO or 74
  local o = t and t[n]
  if not o or M._wrapped[t] then return end
  M._wrapped[t] = true
  t[n] = function(vm, th, a, recv)
    local r = o(vm, th, a, recv)
    local cut = scripts and scripts.cut
    local who = cut and cut:who(a[2], a[3])
    if who then
      who.pathLoop = num(a[4]) ~= 0 and who.path or nil
      if who.pathLoop then M.stats.loops = M.stats.loops + 1 end
    end
    return r
  end
end
M._wrapped = setmetatable({}, { __mode = "k" })

-- the walker: a looping path starts over at its first point (0x80185528)
function M.installWalker()
  local C = require("src.colosseum.field.FieldCutscene")
  if C._path43 then return end
  C._path43 = true
  local oMove = C.moveActor
  function C:moveActor(a, dt)
    local loop = a.pathLoop
    local r = oMove(self, a, dt)
    if loop and M.ENABLED and a.path == nil and a.move == nil and a.pathLoop == loop then
      a.path, a.pathIx = loop, 1
      M.stats.laps = M.stats.laps + 1
    end
    return r
  end
end

function M.install(scripts, t)
  M.installWalker()
  M.installNatives(scripts, t)
  -- a new path (72) or a single move (61) ends the loop
  for _, k in ipairs({ 72, 61 }) do
    local o = t and t[k]
    if o and not M._wrapped2[o] then
      local f = function(vm, th, a, recv)
        local cut = scripts and scripts.cut
        local who = cut and cut:who(a[2], a[3])
        if who then who.pathLoop = nil end
        return o(vm, th, a, recv)
      end
      M._wrapped2[f] = true
      t[k] = f
    end
  end
end
M._wrapped2 = setmetatable({}, { __mode = "k" })

return M
