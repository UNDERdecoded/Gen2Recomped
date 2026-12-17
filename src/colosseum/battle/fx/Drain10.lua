-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE DRAIN STREAM WITH THE USER AT FULL HP (move fx round 10). battle/fx/Drain6 starts the drain class's phase 1
-- (the user's kind-3 "_special" sequence: the stream into the user) on the user's HP going UP; a user at full HP gets
-- no HP rise, so the stream never played. The game's phase 1 is an attackanimation of the absorb script (0x80226FD4
-- with the phase byte 0x8038FFF9, fx round 8) that runs whatever the HP does: Dolphin's BATTLE NOW (fx5 movie f3,
-- LUDICOLO 140 / 140 using GIGA DRAIN) shows the stream into the full-HP user with "SHUCKLE had its energy drained!".
-- Here: when the drained line (Drain8.TEXT_DRAINED) comes up and Drain6 has not started the stream for this move,
-- it is started then (before the line's text, as the script's order has it).

local M = {}
M.OFF = false
M.stats = { started = 0 }

function M.onEvent(self, e)
  if M.OFF or not (e and e.t == "msg") then return end
  local D8 = require("src.colosseum.battle.fx.Drain8")
  if e.id ~= D8.TEXT_DRAINED then return end
  local d = self.fx6drain
  if not d or d.done then return end
  local D6 = require("src.colosseum.battle.fx.Drain6")
  local before = D6.stats.started
  -- Drain6's own start, as if the user's HP had risen (the stream's sequence, its shot)
  pcall(D6.onEvent, self, { t = "hp", mon = d.user, from = 0, to = 1 })
  if D6.stats.started > before then M.stats.started = M.stats.started + 1 end
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxDrain10 then return end
  BA._fxDrain10 = true
  local oNext = BA.next
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if e then
      local ok, err = pcall(M.onEvent, self, e)
      if not ok then M.lastError = tostring(err) end
    end
    return r
  end
end

return M
