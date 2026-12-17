-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE THROWN BALL'S OWN INDEX AND SITUATION (round 40). No love.* in the rules.
--
-- Round 39 ported the code's catch formula (battle/Catch39, 0x80213E94) but
-- battle/Battle19 still handed it a float bonus from a table that only knew
-- items 1-4 (MASTER / ULTRA / GREAT / POKe): a NET, NEST, TIMER, REPEAT,
-- DIVE, LUXURY or PREMIER BALL was thrown as a POKe BALL. The code switches
-- on the ball's index (the item's +0x1E, the item row's `v` in the cache;
-- the table at 0x80399FF4) and reads its situation itself:
--   * TIMER (index 10, 0x80214130): 0x801F54A4(0, 0, 0x0C, 0) - the battle's
--     turn counter - plus 10, kept to a byte, at most 40 (tenths);
--   * NEST (8): 40 - the target's level, at least 10;
--   * NET (6): 30 on a WATER (11) or BUG (6) target (0x80207AE0);
--   * DIVE (7) / REPEAT (9): by the battle terrain / the caught register (not
--     tracked by the port yet: they count 10, as before).
-- RECONSTRUCTED: the turn counter is taken as the turns the port has run
-- before this one (Battle19's stats.turns: 0 on the first turn).

local C39 = require("src.colosseum.battle.Catch39")

local M = {}
M.stats = { throws = 0, byBall = {} }

-- the ball index of a bag item (the item row's v = +0x1E; nil when it is not a ball)
function M.ballIndex(items, id)
  local it = items and items[id]
  if not it then return nil end
  local v = tonumber(it.v)
  if v and v >= 1 and v <= 12 then return v end
  return nil
end

-- the code's TIMER value for a turn counter: (turns + 10) kept to a byte, at most 40
function M.timerMult(turns)
  local v = ((turns or 0) + 10) % 256
  if v > 40 then v = 40 end
  return v
end

-- the situation the code reads for target m on turn `turns`
function M.ctx(m, turns)
  return { turns = turns or 0, level = m and m.level, types = m and m.types }
end

-- the chance of one throw (0..1), for the driver and the notes
function M.chance(m, ball, turns)
  if not m then return 0 end
  return C39.chance(m.max or 1, m.hp or 0, m.rate or 0, ball, m.status, M.ctx(m, turns))
end

function M.install()
  local B = require("src.colosseum.battle.Battle19")
  if B._catch40 then return end
  C39.install()
  B._catch40 = true
  -- TIMER through the code's byte / cap (Catch39.multiplier has the min(40, turns + 10))
  local oMult = C39.multiplier
  C39.multiplier = function(ball, ctx)
    if ball == 10 then return M.timerMult(ctx and ctx.turns) end
    return oMult(ball, ctx)
  end
  local cur -- the throw being made: { ball, ctx }
  local oCatch = B.catch
  function B.catch(maxHp, hp, rate, bonus, status, rand)
    if cur and cur.ball then
      return C39.catch(maxHp, hp, rate, cur.ball, status, rand, cur.ctx)
    end
    return oCatch(maxHp, hp, rate, bonus, status, rand)
  end
  local oBall = B.doBall
  function B.doBall(self, ch, ev)
    local s = self.f and self.f.scripts and self.f.scripts.shop
    local items = s and s.items and s:items()
    local ball = M.ballIndex(items and items.items, ch.item)
    local m = ch.target
    cur = ball and { ball = ball, ctx = M.ctx(m, self.stats and self.stats.turns) } or nil
    if cur then
      M.stats.throws = M.stats.throws + 1
      M.stats.byBall[ball] = (M.stats.byBall[ball] or 0) + 1
      M.stats.lastMult = C39.multiplier(ball, cur.ctx)
      M.stats.lastTurns = cur.ctx.turns
    end
    local ok, err = pcall(oBall, self, ch, ev)
    cur = nil
    if not ok then error(err, 0) end
  end
end

return M
