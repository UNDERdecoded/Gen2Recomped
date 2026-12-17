-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 38'S PIECES, installed with the room's natives (FieldScripts), after round 37's:
--   * the battle intro's send-out order from code (battle/Intro38: the
--     player's side first, then the foe's).

--   * THE LAB'S "UNKNOWN NATIVE" is 191 (ref, clip, frame, loop), 0x801C9DC4:
--     play a LIGHT SET's clip (kind 0x16; round 34's Event34 handles it in the
--     event rooms only). The lab floors' function 1 calls it once flag 2643 is
--     set (B2's 393 scene: the alarm, with music 1228): the alarm lights. In a
--     field room the port keeps the request (scripts.light191, by ref) for the
--     room-light drawing to use and answers 0, as the native does; the
--     lights' own animation is not drawn here (RECONSTRUCTED: no-op picture).

local M = {}
M.N = { LIGHT_PLAY = 191 }
M.stats = { light191 = 0 }

local function num(v) return type(v) == "number" and v or 0 end

function M.install(scripts, t)
  pcall(function() require("src.colosseum.battle.Intro38").install() end)
  pcall(function() require("src.colosseum.battle.Flow52").install() end) -- r52: the side's line goes up with its THROW
  if t and t[M.N.LIGHT_PLAY] == nil then
    local H = require("src.colosseum.ScriptNatives").HANDLED
    t[M.N.LIGHT_PLAY] = function(_, _, a)
      scripts.light191 = scripts.light191 or {}
      scripts.light191[num(a[2])] = { clip = num(a[3]), frame = num(a[4]), loop = num(a[5]) ~= 0 }
      M.stats.light191 = M.stats.light191 + 1
      return 0
    end
    H[M.N.LIGHT_PLAY] = true
  end
end

return M
