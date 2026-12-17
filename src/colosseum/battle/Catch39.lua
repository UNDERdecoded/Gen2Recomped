-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE SNAG / CATCH FORMULA FROM CODE (round 39). No love.* in the rules.
--
-- start.dol 0x80213E94 (the ball's throw in battle), read this round:
--   * the ball's multiplier in tenths by its ball index (the item's +0x1E;
--     a switch through the table at 0x80399FF4): 1 MASTER caught at once,
--     2 ULTRA 20, 3 GREAT 15, 4 POKe / 5 SAFARI 10, 6 NET 30 on a WATER or
--     BUG target (types 11 / 6 by the type checks; else 10), 7 DIVE 35 on the
--     battle terrains 3, 4 and 5 (else 10), 8 NEST max(10, 40 - level),
--     9 REPEAT 30 when the species is registered caught (else 10), 10 TIMER
--     min(40, turns + 10), 11 LUXURY / 12 PREMIER 10, 0 = 0. A battle of
--     kind 0x11 also catches at once.
--   * the catch rate: a SHADOW POKeMON's from the Shadow table
--     (0x801EEE44), any other from the species row;
--   * odds = floor(floor(rate * mult / 10) * (3 * maxHP - 2 * HP) / (3 * maxHP))
--     (integer divisions, in that order);
--   * status 7 / 8 (freeze / sleep): odds * 2; status 3-6 (poison, bad
--     poison, paralysis, burn): floor(odds * 15 / 10);
--   * odds >= 255: caught (4 shakes); else
--     b = floor(0xFFFF0 / floor(sqrt(floor(sqrt(floor(0xFF0000 / odds)))))),
--     the float square roots truncated to integers each time, and up to four
--     16-bit random numbers: each one under b is one shake; four = caught.
-- Round 19's port had the order of the divisions and the square roots in
-- floats and the ball bonus as a float (1.5): for low catch rates (RAIKOU:
-- the Shadow table's 3) the code's floor(3 * 15 / 10) = 4 makes a GREAT BALL
-- a little worse than 4.5 - the misses were the legendary's catch rate, not
-- a broken formula (see PROGRESS.md round 39 for the odds).

local M = {}

M.MULT = { [0] = 0, [1] = 10, [2] = 20, [3] = 15, [4] = 10, [5] = 10, [6] = 10, [7] = 10, [8] = 10, [9] = 10, [10] = 10, [11] = 10, [12] = 10 }
M.MASTER = 1
M.STATUS_X2 = { slp = true, frz = true }
M.STATUS_X15 = { psn = true, tox = true, par = true, brn = true }
M.stats = { throws = 0, caught = 0 }

-- the ball multiplier (tenths) with the situational balls; ctx = { types = {t1, t2},
-- terrain, level, registered, turns }
function M.multiplier(ball, ctx)
  ctx = ctx or {}
  if ball == 6 then
    for _, t in ipairs(ctx.types or {}) do if t == 11 or t == 6 then return 30 end end
    return 10
  elseif ball == 7 then
    local tr = ctx.terrain
    return (tr == 3 or tr == 4 or tr == 5) and 35 or 10
  elseif ball == 8 then
    local lv = ctx.level or 40
    return lv < 40 and math.max(10, 40 - lv) or 10
  elseif ball == 9 then
    return ctx.registered and 30 or 10
  elseif ball == 10 then
    return math.min(40, (ctx.turns or 0) + 10)
  end
  return M.MULT[ball] or 10
end

-- the odds before the shake test (integer, as the code computes them)
function M.odds(maxHp, hp, rate, mult, status)
  local m3 = 3 * maxHp
  if m3 <= 0 then return 0 end
  local a = math.floor((rate or 0) * mult / 10)
  local odds = math.floor(a * (m3 - 2 * hp) / m3)
  if M.STATUS_X2[status or ""] then odds = odds * 2
  elseif M.STATUS_X15[status or ""] then odds = math.floor(odds * 15 / 10) end
  return odds
end

-- the shake threshold b for odds 1..254
function M.threshold(odds)
  if odds <= 0 then return 0 end
  local q = math.floor(0xFF0000 / odds)
  local s1 = math.floor(math.sqrt(q))
  local s2 = math.floor(math.sqrt(s1))
  if s2 <= 0 then return 0x10000 end
  return math.floor(0xFFFF0 / s2)
end

-- (caught, shakes); rand(n) -> 0..n-1
function M.catch(maxHp, hp, rate, ball, status, rand, ctx)
  M.stats.throws = M.stats.throws + 1
  if ball == M.MASTER or (ctx and ctx.battleKind == 0x11) then M.stats.caught = M.stats.caught + 1; return true, 4 end
  local odds = M.odds(maxHp, hp, rate, M.multiplier(ball, ctx), status)
  if odds >= 255 then M.stats.caught = M.stats.caught + 1; return true, 4 end
  local b = M.threshold(odds)
  local shakes = 0
  M.stats.last = { hp = hp, max = maxHp, rate = rate, ball = ball, status = status, odds = odds, b = b, draws = {} }
  while shakes < 4 do
    local r = rand(65536)
    M.stats.last.draws[#M.stats.last.draws + 1] = r
    if r >= b then return false, shakes end
    shakes = shakes + 1
  end
  M.stats.caught = M.stats.caught + 1
  return true, 4
end

-- the chance of a catch (0..1) for a throw, for the notes and the driver's decisions
function M.chance(maxHp, hp, rate, ball, status, ctx)
  if ball == M.MASTER then return 1 end
  local odds = M.odds(maxHp, hp, rate, M.multiplier(ball, ctx), status)
  if odds >= 255 then return 1 end
  return (math.min(65536, M.threshold(odds)) / 65536) ^ 4
end

-- Battle19.catch (round 19: a float bonus 1 / 1.5 / 2 / 255) -> the code's formula by ball item
local BONUS_TO_BALL = { [255] = 1, [2] = 2, [1.5] = 3, [1] = 4 }
function M.install()
  local B = require("src.colosseum.battle.Battle19")
  if B._catch39 then return end
  B._catch39 = true
  function B.catch(maxHp, hp, rate, bonus, status, rand)
    return M.catch(maxHp, hp, rate, BONUS_TO_BALL[bonus] or 4, status, rand)
  end
end

return M
