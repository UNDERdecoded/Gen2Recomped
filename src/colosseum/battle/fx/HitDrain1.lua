-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE HP BAR DROPS AT THE HIT (fx round 1 follow-up, user bug: the bar only
-- drained after the target's knock-back motion had played out).
--
-- FROM CODE (start.dol), the damaging moves' hit script in the battle
-- script table 0x8027A00C (Gen 3's numbering):
--   09        0x80226FD4: the move's animation - the attacker's sequence
--             plays out, the defender's damage sequence STARTS (no wait)
--   0A 05     0x80226F0C: wait until the playing sequence's clock reaches
--             its motion's role-5 timing word (0x801DA5C4 -> 0x801DB3F8: for a
--             damage sequence, motion 8, word 0 - 0 on the rows looked at:
--             no wait)
--   0E, 5C b, 3A   (bookkeeping, the hit's own sound / flash checks)
--   0B b      0x80226914: the HP update - starts the HP box's drain
--             (0x80011CF0) and goes on WITHOUT waiting for it
--   0D        the critical-hit line (0x7631), 12 00 40 its wait
--   0F        the effectiveness / result line, 12 00 40
--   0C b      0x802267E8: data HP update; waits for the battle's sequences
--             (0x801DA5C4(6)) before the faint check
--   0A 06     wait until the damage sequence has ended
-- So the drain runs WITH the knock-back from the hit's first frame, the
-- critical / effectiveness lines show while it runs, and nothing after them
-- (the faint check, the next move) starts before the drain and the damage
-- sequence / motion are over.
-- Port: when a target's damage motion starts, the next "hp" event for that
-- POKeMON (before any other motion) is taken out of the queue and drained in
-- parallel (KoOrder1's length rule, 0x80011CF0); the motion event ends at
-- once; result lines may play meanwhile; any other event waits for the
-- drain and for the damage motion's own wait. RECONSTRUCTED: which lines
-- count as the hit's result lines (crit 30257, super / not very effective
-- 30263 / 30262 - the port's ids for 0D / 0F).

local M = {}
M.OFF = false
M.RESULT_LINES = { [30257] = true, [30263] = true, [30262] = true }
M.stats = { parallel = 0, held = 0 }

-- is the hit still under way (a parallel drain, or the damage motion's own wait)?
local oDoneRef
local function busy(self)
  if M.release29 and M.release29(self) then return false end -- xd40b29: XD multi-hit pacing (src/xd/Xd40Hit29.lua; XD only)
  if self.fxDrains and #self.fxDrains > 0 then return true end
  local h = self.fxHitHold
  if h and oDoneRef then
    local ok, done = pcall(oDoneRef, self, h, 0)
    if ok and not done then return true end
    self.fxHitHold = nil
  end
  return false
end
M.busy = busy

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxHit1 then return end
  BA._fxHit1 = true
  local K = require("src.colosseum.battle.fx.KoOrder1")
  local oNext, oDone, oUpdate = BA.next, BA.eventDone, BA.update
  oDoneRef = oDone


  function BA:next(...)
    if not M.OFF and busy(self) then
      local q = self.queue[1]
      local allowed = q and q.t == "msg" and M.RESULT_LINES[q.id]
      if not allowed then
        self.cur = nil
        M.stats.held = M.stats.held + 1
        return
      end
    end
    local r = oNext(self, ...)
    local e = self.cur
    if not M.OFF and e and e.t == "motion" and e.motion == "damage" and e.mon then
      -- 0B right after the damage sequence starts: the drain runs with the knock-back
      for i, q in ipairs(self.queue) do
        if q.t == "motion" or q.t == "faint" or q.t == "switch" then break end
        if q.t == "hp" and q.mon == e.mon then
          table.remove(self.queue, i)
          q.fxT0, q.fxDur = self.t, K.drainSeconds(q.from, q.to, q.mon.max)
          q.mon.disp = q.from
          self.fxDrains = self.fxDrains or {}
          self.fxDrains[#self.fxDrains + 1] = q
          e.fxParallel = true
          M.stats.parallel = M.stats.parallel + 1
          break
        end
      end
    end
    return r
  end

  function BA:eventDone(e, dt)
    if e.fxParallel and not e.fxHeld then
      -- the script does not wait for the knock-back here: the event ends, its wait gates what follows
      e.fxHeld = true
      self.fxHitHold = e
      return true
    end
    return oDone(self, e, dt)
  end

  function BA:update(dt, ...)
    if self.fxDrains and #self.fxDrains > 0 then
      local keep = {}
      for _, q in ipairs(self.fxDrains) do
        local k = math.min(1, (self.t - q.fxT0) / q.fxDur)
        local v = q.from + (q.to - q.from) * k
        q.mon.disp, q.mon.shown = v, nil
        if k < 1 then keep[#keep + 1] = q else q.mon.disp = q.to end
      end
      self.fxDrains = keep
    end
    return oUpdate(self, dt, ...)
  end
end

return M
