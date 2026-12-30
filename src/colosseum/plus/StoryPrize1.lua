-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- HEART OF ORRE: THE STORY'S OWN TRAINERS PAY LIKE THE ADDED ONES (user request: "keep heart of orres extra prize money and
-- make the rest of the trainers use heart of orres style"). The added trainers' prizes (data/trainers, 577 that pay) follow
-- the level, not the trainer's class: a median of ~40 a level up to Lv 30, ~95 a level from the forties on. A story
-- battle in a Heart of Orre run pays the same: the highest level x M.rate, never less than the disc's own prize. MT. BATTLE's
-- trainers, who pay nothing on the disc, are paid too; the few battles that are no trainer fights (kinds 10 and up) are not.
-- A Colosseum's rounds still go into its running total. Plain Colosseum: the disc's prizes (battle/Prize25), untouched.

local M = {}
M.LOW, M.HIGH = 40, 95        -- $ a level
M.FROM, M.TO = 30, 45         -- the levels between which it rises
M.LAST_KIND = 9               -- battle kinds 1..9 = trainers

function M.live()
  local PB = package.loaded["src.colosseum.plus.PlusBoot"]
  return type(PB) == "table" and PB.active ~= nil
end

function M.rate(lv)
  local k = math.max(0, math.min(1, (lv - M.FROM) / (M.TO - M.FROM)))
  return M.LOW + (M.HIGH - M.LOW) * k
end

-- kind = the battle's kind row number, lv = the foe's highest level, disc = the disc's prize, mult = the AMULET COIN's 1 / 2
function M.prize(kind, lv, disc, mult)
  if not M.live() or not kind or kind < 1 or kind > M.LAST_KIND or (lv or 0) <= 0 then return disc end
  return math.max(disc, math.floor(lv * M.rate(lv) / 10 + 0.5) * 10 * (mult or 1))
end

return M
