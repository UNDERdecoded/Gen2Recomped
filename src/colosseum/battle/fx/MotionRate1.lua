-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE MODELS' MOTION SPEED (fx round 1).
--
-- FROM CODE (start.dol): a battle model's motion is played by 0x801DF070:
-- the clip from frame 0 (0x800ECCA8 / 0x800ECB74) at RATE 0.5 A TICK
-- (0x800EC9DC with r2 - 0x52D8 = 0.5; the material layer 0x800ECA78 too) -
-- the same rate as every other model (rooms, props, blinks). The .pkx
-- motion rows' timing words (the hit / end marks the sequences start on)
-- are ticks (60 a second): a mark of 124 is clip frame 62, 2.07 s in.
-- The port stepped battle clips at one frame a tick (twice the game's
-- speed) and waited mark / 2 ticks - every attack, hit and faint motion
-- played and ended in half the game's time.
-- Fix: the battle actors' clips step at 0.5 a tick; a motion event's wait
-- (BattleApp: max(0.35 s, mark / 2 / 60 s), capped) is measured on the same
-- clock, i.e. twice as long in real time.

local M = {}
M.RATE = 0.5
M.OFF = false
M.stats = { steps = 0 }

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxRate1 then return end
  BA._fxRate1 = true
  local oStep, oDone = BA.stepActor, BA.eventDone
  function BA:stepActor(a, dt)
    if M.OFF then return oStep(self, a, dt) end
    M.stats.steps = M.stats.steps + 1
    return oStep(self, a, dt * M.RATE)
  end
  function BA:eventDone(e, dt)
    if not M.OFF and e.t == "motion" and not e.done then
      -- the inner wait counts clip time: the event's start is moved so its age is the clip's
      e.fxRateT0 = e.fxRateT0 or e.t0
      e.t0 = self.t - (self.t - e.fxRateT0) * M.RATE
      local r = oDone(self, e, dt)
      e.t0 = e.fxRateT0
      return r
    end
    return oDone(self, e, dt)
  end
end

return M
