-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 119: the park minigame's battle rules and Prism's own
-- TryEnemyFlee.  The numbers are field.prismParity.park119 / flee119
-- (src/import/Gen2PrismField119.lua); off Prism, or on an older cache,
-- nothing here does anything.
--
--   THE PARK'S BALLS   while the park game runs (the flag
--                      InitializeParkMinigame raises -- here, save.g2Park),
--                      CalculateModifiedCatchRate ends in
--                      ParkMinigameMultiplier: every ball's catch rate x 3/2
--                      (the Master Ball never reaches it)
--   TryEnemyFlee       a wild Pokemon may run before it acts.  Never while
--                      trapped (the player's Mean Look), asleep or frozen.
--                      In the park: never until a ball has wobbled at least
--                      once -- the byte it reads is $FF when the Pokemon comes
--                      out and "wobbles - 1" after each ball that failed --
--                      then when two Random bytes fall under (high * 256 +
--                      catch rate) x (that byte + 256 - cut), low 16 bits.
--                      Elsewhere: the species list's own percentage
--                      (RandomPercentage).  Prism has no "always flees" list,
--                      so its roamer stays to fight -- the port's Crystal rule
--                      had it leave after one turn.
local M = {}

local function prism(data, key)
  local f = data and data.field
  local p = f and f.prismParity
  return p and p[key] or nil
end

local function isPrism()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get() == "prism" or false
end

-- the park game is running (wStatusFlags2's park bit)
function M.parkActive(battle)
  if not isPrism() then return false end
  local data = battle and battle.data
  local P = prism(data, "park119")
  local save = battle and battle.game and battle.game.save
  return (P and P.flag and save and save.g2Park ~= nil) and true or false
end

-- ParkMinigameMultiplier on the catch rate the ball is thrown at
function M.catchRate(battle, ball, rate)
  if not M.parkActive(battle) then return rate end
  local c = prism(battle.data, "park119").catch
  if not c then return rate end
  local base = tonumber(rate) or (battle.enemy and battle.enemy.def and tonumber(battle.enemy.def.catchRate))
  if not base then return rate end
  -- hProduct + (hProduct >> 1)
  return base + math.floor(base * (c.num - c.den) / c.den)
end

-- the byte TryEnemyFlee's park arm reads: $FF on the way in, then the last
-- failed ball's wobbles - 1 (ItemBall: `ld a, [wobbles] / dec a / ld [..], a`)
function M.noteBall(battle, caught, shakes)
  if caught or not battle then return end
  battle.pr119Shakes = ((tonumber(shakes) or 0) - 1) % 256
end

-- wrap the one place every ball goes through
local installed = false
function M.install()
  if installed then return end
  installed = true
  local BS = require("src.battle.BattleState")
  local raw = BS.catchAttempt
  BS.catchAttempt = function(self, ball, rateOverride)
    if M.parkActive(self) then
      local def = self.ballDef and self:ballDef(ball)
      if not (def and def.autoCatch) then rateOverride = M.catchRate(self, ball, rateOverride) end
    end
    local caught, shakes = raw(self, ball, rateOverride)
    if isPrism() then M.noteBall(self, caught, shakes) end
    return caught, shakes
  end
end

-- ---------------------------------------------------------------------------
-- TryEnemyFlee.  true when the Pokemon ran (the caller skips its action)
function M.rules(battle)
  if not isPrism() then return nil end
  return prism(battle and battle.data, "flee119")
end

local function rng(battle, lo, hi)
  return (battle.rng or love.math.random)(lo, hi)
end

function M.wantsToFlee(battle)
  local F = M.rules(battle)
  if not F then return false end
  if battle.kind ~= "wild" or battle.result then return false end
  local enemy = battle.enemy
  local mon = enemy and enemy.mon
  if not (mon and (tonumber(mon.hp) or 0) > 0) then return false end
  if enemy.trapped then return false end
  if mon.status == "SLP" or mon.status == "FRZ" then return false end
  if M.parkActive(battle) and F.park then
    local v = battle.pr119Shakes or 0xFF
    if v >= F.park.cut then return false end
    local rate = tonumber(enemy.def and enemy.def.catchRate) or 0
    local product = (F.park.high * 256 + rate) * ((v - F.park.cut) % 256)
    local r = rng(battle, 0, 255) * 256 + rng(battle, 0, 255)
    return r < product % 65536
  end
  local pct = F.list and F.list[mon.species]
  if not pct then return false end
  return rng(battle, 0, 99) < pct
end

-- executeAction, before the enemy acts: the flee, said the way the roamer's is
function M.beforeEnemyAction(battle)
  if not M.rules(battle) then return false end
  battle.g2FleeRom = true
  if not M.wantsToFlee(battle) then return false end
  battle.g2FleeNow = true
  battle:roamerFlees()
  battle.g2FleeNow = nil
  return battle.result ~= nil
end

return M
