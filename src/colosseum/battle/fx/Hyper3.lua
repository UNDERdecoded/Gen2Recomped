-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- HYPER MODE'S RED SMOKE SHOWN AS THE GAME SHOWS IT (fx round 3, user bug: "the
-- red shadow smoke of Hyper Mode is not shown"). STORY r45's battle/Hyper45
-- starts the right sequences through SeqPlayer1 (0x80208404's kinds: 1 = effect
-- 0x88 wzx_hyper_pokemon_battle at the entry, 2 = effect 0x57 at the end of
-- the turn - on the USA disc that row is wzx_noeffect_damage, an empty
-- sequence: the reminder is the line alone). What was missing, FROM CODE
-- (0x8022EDEC modes 0 / 1, the callers at 0x8022EF54 .. 0x8022F148):
--   * every 0x80208404 run is load (phase 0), START (1), the line, WAIT (2:
--     0x801DA94C until the sequence has played out) and STOP (3) - the move
--     goes on only after the smoke has ended; the port let the move start
--     at once, so its camera / sequences covered the smoke;
--   * a sequence's start starts its shot (0x801DBCCC -> 0x801D30BC: the
--     sequence's camera at the POKeMON); the port kept the idle shot (often
--     the foe) while the smoke played on the player's POKeMON.
-- Here: the sequence's shot is started with it, and the events after it (its
-- line first: it stays up meanwhile) wait until it has played out (at most
-- SeqPlayer1.MAX_TIME).
-- Not a looping aura: nothing in the battle code restarts it while the
-- POKeMON stays in Hyper Mode (the HP box's look is the FRONT END's).

local M = {}
M.OFF = false
M.stats = { shots = 0, holds = 0 }

function M.install(BA)
  local okH, Hy = pcall(require, "src.colosseum.battle.Hyper45")
  if not okH or Hy._fx3 then return end
  Hy._fx3 = true
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local oSeq = Hy.seq
  Hy.seq = function(self, m, kind, ...)
    local before = self.fx1seqs and #self.fx1seqs or 0
    local ok = oSeq(self, m, kind, ...)
    if ok and not M.OFF then
      local s = self.fx1seqs and self.fx1seqs[#self.fx1seqs]
      if s and #self.fx1seqs > before then
        self.fx3hold = s
        local a = self.actors and self.actors[m]
        local C = require("src.colosseum.battle.Cam36Battle")
        local D = require("src.colosseum.battle.BattleCam36").data(self.f)
        if a and D and not C.OFF then
          pcall(C.start, self, a, m.side or 1, D.seqs and D.seqs[s.id], "idle")
          M.stats.shots = M.stats.shots + 1
        end
      end
    end
    return ok
  end
  BA = BA or require("src.colosseum.battle.BattleApp")
  local oDone = BA.eventDone
  function BA:eventDone(e, dt)
    local done = oDone(self, e, dt)
    local s = self.fx3hold
    if done and s and not M.OFF and e and e.t ~= "hyper20" then
      local live = false
      for _, x in ipairs(self.fx1seqs or {}) do if x == s then live = true end end
      if live and (self.t - s.t0) < SP.MAX_TIME then
        M.stats.holds = M.stats.holds + 1
        return false
      end
      self.fx3hold = nil
    end
    return done
  end
end

return M
