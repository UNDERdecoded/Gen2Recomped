-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A FAINTED POKeMON LEAVES THE FIELD (fx round 1 follow-up, user bug: the
-- port faded it out; the game has its own removal).
--
-- FROM CODE (start.dol): the battle script command table 0x8027A00C (Gen 3's
-- numbering) and the faint scripts the faint check (command 0x19,
-- 0x80224158) jumps to (0x803786F4 / 0x80378703 / 0x80378712, one per
-- battler kind):
--   1A b      0x80224060 "do faint animation": (a substitute's removal first,
--             event 0xA4) stop the battler's sequences (0x802086B0), load and
--             START the battler's ball's DOWN-IN sequence (0x8020912C phases
--             0 / 1; the ball's row 0x80367AF0 +0x10, wzx_<ball>_downin). Its
--             head's motion word is 10 = the FAINT motion (0x801DD100), and its
--             records: a screen filter key, the ball / beam model scenes, the
--             beam's particles, the stage dimmed 128 -> 58 -> 128, the
--             POKeMON's colour 128 -> 75 -> 0 (it goes black into the ball),
--             two sounds; the camera from its head (Cam36Battle).
--   56 b      0x8021EE48: the battler's cry (0x802036D4 -> sound call 0x80166A50)
--   10 id     the "<mon> fainted!" line (0x7544 / 0x7545 / 0x7701 by battler)
--   12 00 40  wait for the line, 64 ticks
--   1B b      0x80223F1C "clear effects on faint": WAIT until the down-in has
--             played out (phase 2: 0x801DA94C each frame, 0x801DA8C4), then
--             phase 3 takes the battler off (0x801DA4E8), the HP box goes
--             (0x80205B8C), the faint's bookkeeping.
-- So the line runs WHILE the POKeMON is being recalled, and the POKeMON and
-- its box leave only when the down-in is over. Port: the faint motion event
-- starts the down-in (SeqPlayer1) and the cry and ends at once; the line
-- plays; the "faint" event waits for the down-in, then removes the POKeMON
-- and its box (no fade). The cry is the species' own (field/Evo31.cry, the
-- same species field the evolution scene uses: RECONSTRUCTED link). Type-2
-- model scenes (the ball and its beam) are not ported yet (fx round 2).

local SP = require("src.colosseum.battle.fx.SeqPlayer1")

local M = {}
M.OFF = false
M.MAX_WAIT = 8 -- seconds: the "faint" event never waits longer for the down-in
M.stats = { downins = 0, missing = 0, cries = 0, waits = 0 }

local function downinId(self, m)
  local D = SP.data(self.f)
  if not (D and D.names) then return nil end
  local ball = (m.src and m.src.member and m.src.member.ball) or "monsterball"
  return D.names["wzx_" .. tostring(ball) .. "_downin"] or D.names["wzx_monsterball_downin"]
end
M.downinId = downinId

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxFaint1 then return end
  BA._fxFaint1 = true
  pcall(function() require("src.colosseum.battle.fx.KoOrder1").EARLY_FADE = false end)
  local oNext, oDone, oUpdate = BA.next, BA.eventDone, BA.update

  -- a down-in that has played out leaves its POKeMON in the ball (the line may still be up)
  function BA:update(dt, ...)
    local r = oUpdate(self, dt, ...)
    if self.fxDownin then
      for m, s in pairs(self.fxDownin) do
        if (self.t - s.t0) * SP.TICK >= s.len then local a = self.actors[m]; if a then a.hidden = true end end
      end
    end
    return r
  end

  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if not M.OFF and e and e.t == "motion" and e.motion == "faint" and e.mon then
      local a = self.actors[e.mon]
      local id = a and downinId(self, e.mon)
      local s = id and SP.new(self, id, a)
      if s then
        self.fx1seqs = self.fx1seqs or {}
        self.fx1seqs[#self.fx1seqs + 1] = s
        self.fxDownin = self.fxDownin or {}
        self.fxDownin[e.mon] = s
        e.fxDownin = s
        M.stats.downins = M.stats.downins + 1
        -- the sequence's own camera shot (0x801DBCCC -> 0x801D30BC)
        local CD = require("src.colosseum.battle.BattleCam36").data(self.f)
        local C = require("src.colosseum.battle.Cam36Battle")
        if CD and CD.seqs and CD.seqs[id] and not C.OFF then pcall(C.start, self, a, e.mon.side or 1, CD.seqs[id], "faint") end
        -- 56 b: the cry
        if not SP.MUTE then
          local ok = pcall(require("src.colosseum.field.Evo31").cry, self.f, e.mon.species)
          if ok then M.stats.cries = M.stats.cries + 1 end
        end
      else
        M.stats.missing = M.stats.missing + 1
      end
    end
    return r
  end

  function BA:eventDone(e, dt)
    if not M.OFF and e.t == "motion" and e.fxDownin then
      -- 1A / 56 do not wait: the line follows at once
      return (self.t - e.t0) >= 0.05
    end
    if not M.OFF and e.t == "faint" and e.mon and self.fxDownin and self.fxDownin[e.mon] and not e.caught then
      local s = self.fxDownin[e.mon]
      local a = self.actors[e.mon]
      -- 1B: wait for the down-in to play out, then the POKeMON and its box leave
      if (self.t - s.t0) * SP.TICK < s.len and (self.t - s.t0) < M.MAX_WAIT then M.stats.waits = M.stats.waits + 1; return false end
      if a then a.hidden, a.fading, a.fxGone = true, 1, true end
      self.fxDownin[e.mon] = nil
      return true
    end
    return oDone(self, e, dt)
  end
end

return M
