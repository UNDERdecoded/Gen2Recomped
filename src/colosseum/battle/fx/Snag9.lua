-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BALL AFTER THE LAST SHAKE (move fx round 9). fx/SnagFx1 plays front/Snag1's steps; its "-- fx r9" lines ask
-- this module how long a step is waited and what happens to the step's sequence afterwards.
--
-- FROM CODE (start.dol):
--   * the snag order 0x80213E94 calls the ball's 0x802087C0 in modes 0 (load the five ball sequences), 1 (SNATCH,
--     LAND, SHAKE x max(1, min(3, n)), MISS when n < 4 - each started with 0x801DA9E8 and waited with 0x801DA94C),
--     2 / 3 (n < 4: POKE OUT started with the break-out line, then waited) and 4 (0x801DA8C4 removes all five) - mode 4
--     runs LAST: after the caught thrower event 0x57 + line 0x771F + fanfare 0x3F6 (thrower phases 4 / 5 /
--     0x8026246C), or after POKE OUT. Until then the ball sequences stay loaded on the POKeMON's handler;
--   * 0x801DA94C ends at the sequence's first type-1 timer (fx/Fx8 waitLen) - SNATCH / LAND / SHAKE waited 180 / 85 /
--     80 ticks, the thrower's ATTACK 217 of 502 (the port waited every step to its last key);
--   * a sequence's update (0x801DB988) runs only while its done byte (+0x15) is 0: once the timer has set it, the
--     sequence stops where it is - its models are not removed until 0x801DA8C4;
--   * SHAKE is ONE loaded sequence started again (0x801DA9E8) for every shake: a new start replaces the last one.
-- Port: a ball step's sequence (LAND, SHAKE, MISS) holds at its end marker (its models drawn, frozen) and a new start
-- of the same sequence replaces it; everything held goes when POKE OUT has been waited or when the snag's events are
-- over (the first event that is not a snag step, a line or the caught POKeMON's removal). RECONSTRUCTED: that a held
-- model is still DRAWN (the draw walk is not traced; the frames match what the sequences leave on the ground).

local M = {}
M.ON = true
M.HOLD = { land = true, shake = true, miss = true }
M.stats = { held = 0, replaced = 0, released = 0 }

local function SP() return require("src.colosseum.battle.fx.SeqPlayer1") end

function M.waitOf(s)
  return (s and (s.waitLen or s.len)) or 0
end

local function release(self, keepId)
  for _, x in ipairs(self.fx1seqs or {}) do
    if x.snag9 and not x.release9 and (keepId == nil or x.id == keepId) then
      x.release9 = true
      M.stats.released = M.stats.released + 1
    end
  end
end
M.release = release

-- a snag step started its sequence
function M.onStep(self, e, s)
  if not M.ON or not s then return end
  -- the same sequence started again replaces the held one (one loaded sequence per kind)
  for _, x in ipairs(self.fx1seqs or {}) do
    if x ~= s and x.snag9 and not x.release9 and x.id == s.id then x.release9 = true; M.stats.replaced = M.stats.replaced + 1 end
  end
  s.snag9 = true
  if M.HOLD[e.step] then
    s.hold9 = M.waitOf(s)
    M.stats.held = M.stats.held + 1
  end
  self.fx9snag = true
end

-- a snag step has been waited
function M.onStepDone(self, e, s)
  if e.step == "pokeOut" then release(self); self.fx9snag = nil end
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxSnag9 then return end
  BA._fxSnag9 = true
  local P = SP()
  local oUp = P.update
  P.update = function(app, s)
    if s and s.release9 then return false end
    if M.ON and s and s.hold9 then
      local at = s.hold9
      if (app.t - s.t0) * P.TICK >= at then
        s.t0 = app.t - at / P.TICK -- the clock stays at the end marker
        oUp(app, s)
        return true
      end
    end
    return oUp(app, s)
  end
  local oNext = BA.next
  function BA:next(...)
    local r = oNext(self, ...)
    local e = self.cur
    if self.fx9snag and (e == nil or not (e.t == "snagseq" or e.t == "msg" or e.t == "faint")) then
      release(self)
      self.fx9snag = nil
    end
    return r
  end
end

return M
