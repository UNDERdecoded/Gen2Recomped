-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE KNOCK-OUT ORDER (fx round 1, user bug: the foe's HP box and face picture
-- vanished before its HP bar reached 0).
--
-- CAUSE (port): BattleRules runs the whole turn before the queue plays, so a
-- fainted POKeMON's slot in `sides[k].active` already holds its replacement
-- (or nothing) while the queue is still showing the hit. The HP boxes are
-- drawn from `sides[k].active`, so the fainted POKeMON's box (with its face)
-- left at the start of the turn and the replacement's box (or none) showed
-- instead. Fix: a DISPLAY ROSTER per side that only the queue changes (the
-- intro's "appear", a "switch" when it plays); the HP boxes are drawn from it.
--
-- FROM CODE (start.dol):
--   * the HP drain: 0x80011CF0 (called by the battle's HP update 0x80226914)
--     sets the box's animation: old HP, length = |old - new| * 100 / max HP
--     frames (at least 1), time 0; 0x800129A8 adds 1 a frame until time >
--     length; 0x80011EA4 draws HP = old + (new - old) * time / length (linear).
--     A full bar drains in 100 frames; the port drained every change in 0.6 s.
-- RECONSTRUCTED (Gen 3's faint script order, the Colosseum battle script is
-- not read): the faint motion plays with the box still up, the POKeMON fades
-- out and its box leaves at the end of the motion, then "<mon> fainted!".
-- The port showed the line first and removed the box after it.

local M = {}
M.FADE = 0.4 -- seconds of the fade after the faint motion (RECONSTRUCTED)
M.EARLY_FADE = true -- off when battle/fx/FaintFx1 runs the game's own removal (the ball's DOWN-IN sequence)
M.FPS = 60
M.stats = { drains = 0, faintsEarly = 0, rosterDraws = 0, switches = 0 }

-- the drain's length in frames (0x80011CF0) and seconds (the time runs to length + 1)
function M.drainFrames(from, to, max)
  local n = math.floor(math.abs((from or 0) - (to or 0)) * 100 / math.max(1, max or 1))
  if n < 1 then n = 1 end
  return n
end
function M.drainSeconds(from, to, max) return (M.drainFrames(from, to, max) + 1) / M.FPS end

-- the display roster: a copy of each side's active list, changed only by queue events
local function roster(self)
  if not self.fxRoster then
    self.fxRoster = {}
    for k = 1, 2 do
      local t = {}
      for i, m in ipairs(self.b.sides[k].active) do t[i] = m end
      self.fxRoster[k] = t
    end
  end
  return self.fxRoster
end
M.roster = roster

-- run fn with sides[k].active swapped for the display roster
function M.withRoster(self, fn, ...)
  local r = roster(self)
  local saved = {}
  for k = 1, 2 do saved[k] = self.b.sides[k].active; self.b.sides[k].active = r[k] end
  local ok, a, b = pcall(fn, ...)
  for k = 1, 2 do self.b.sides[k].active = saved[k] end
  if not ok then M.lastError = tostring(a) end
  return a, b
end

function M.install(BA)
  BA = BA or require("src.colosseum.battle.BattleApp")
  if BA._fxKo1 then return end
  BA._fxKo1 = true
  local oNext, oDone, oBoxes = BA.next, BA.eventDone, BA.hpBoxes

  function BA:next(...)
    if self.b then roster(self) end -- taken before the first event (the rules have not run a turn yet)
    local r = oNext(self, ...)
    local e = self.cur
    if e and self.fxRoster then
      if e.t == "appear" and e.side then
        local t = {}
        for i, m in ipairs(self.b.sides[e.side].active) do t[i] = m end
        self.fxRoster[e.side] = t
      elseif e.t == "switch" and e.side and e.mon then
        local t = self.fxRoster[e.side]
        local slot = e.slot
        if not slot then for i, m in ipairs(t) do if m == e.out then slot = i end end end
        e.fxSlot = slot or (#t + 1)
        t[e.fxSlot] = e.mon
        M.stats.switches = M.stats.switches + 1
      elseif e.t == "hp" and e.mon then
        e.fxDur = M.drainSeconds(e.from, e.to, e.mon.max)
        M.stats.drains = M.stats.drains + 1
      elseif e.t == "faint" and e.mon then
        local a = self.actors[e.mon]
        -- already faded and hidden at the end of its faint motion: nothing more to show
        if a and a.fxGone then a.hidden = true; a.fading = 1; e.done = true end
      end
    end
    return r
  end

  function BA:eventDone(e, dt)
    if e.t == "hp" and e.fxDur then
      -- the drain at the game's speed: the inner code lerps over 0.6 s, so its start is moved
      e.fxT0 = e.fxT0 or e.t0
      local k = math.min(1, (self.t - e.fxT0) / e.fxDur)
      e.t0 = self.t - 0.6 * k - (k >= 1 and 1 or 0) -- (past the end: float rounding never reaches 1)
      return oDone(self, e, dt)
    end
    if M.EARLY_FADE and e.t == "motion" and e.motion == "faint" and not e.done then
      local a = self.actors[e.mon]
      if a and not e.fxFade then
        if not oDone(self, e, dt) then return false end
        e.fxFade = self.t -- the motion is over: fade out, the box leaves with it
      end
      if a and e.fxFade then
        local k = math.min(1, (self.t - e.fxFade) / M.FADE)
        a.fading = k
        if k >= 1 then a.hidden, a.fxGone = true, true; M.stats.faintsEarly = M.stats.faintsEarly + 1; return true end
        return false
      end
    end
    return oDone(self, e, dt)
  end

  function BA:hpBoxes(W, ui)
    if not (self.b and self.fxRoster) then return oBoxes(self, W, ui) end
    M.stats.rosterDraws = M.stats.rosterDraws + 1
    -- the player's KO pick (Battle19) swaps the switch event's POKeMON after it started
    local c = self.cur
    if c and c.t == "switch" and c.fxSlot and c.side and self.fxRoster[c.side] then self.fxRoster[c.side][c.fxSlot] = c.mon end
    return M.withRoster(self, oBoxes, self, W, ui)
  end
end

return M
