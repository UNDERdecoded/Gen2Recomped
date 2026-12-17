-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 152: THE BATTLE HP BAR'S SPEED ON GOLD / SILVER / CRYSTAL.
--
-- src/core/Timing.lua prices the drain the way Gen 1's UpdateHPBar does: one
-- HP point per iteration, a frame per point on the player's HUD, two per
-- pixel.  Gold / Silver / Crystal animate the bar in _AnimateHPBar
-- (engine/battle/anim_hp_bar.asm) instead: each iteration moves the bar ONE
-- PIXEL (LongAnim_UpdateVariables steps the HP silently until the pixel
-- changes; the number jumps with it) and pays HPBarAnim_BGMapUpdate's
-- DelayFrames -- the same on both HUDs -- and AnimateHPBar wraps the loop in
-- WaitBGMap on each side.  Below the short-bar threshold the loop runs one
-- more, finished, iteration.  A 150 HP mon emptied: 48 pixels x 2 + 8 = 104
-- frames, not Gen 1's 252.
-- The numbers are field.gen2RomTables.hpBar152 (src/import/Gen2Parity152.lua).
local M = {}

function M.rules(game)
  local d = game and game.data
  local f = d and d.field
  local t = f and f.gen2RomTables
  local R = t and t.hpBar152
  -- r153: Polished / Prism read the same way (src/import/Gen2Parity153.lua hpBar153)
  if type(R) ~= "table" then R = t and t.hpBar153 end
  if type(R) ~= "table" or not (R.units and R.perStep and R.wait) then return nil end
  return R
end

local function units(R, hp, maxHP)
  if hp <= 0 or maxHP <= 0 then return 0 end
  local px = math.floor(hp * R.units / maxHP)
  if px < 1 then px = 1 end
  if R.min and px < R.min then px = R.min end
  return px
end

-- frames one HP step costs (nil = not this cartridge's rule)
function M.stepFrames(game, fromHP, toHP, maxHP)
  local R = M.rules(game)
  if not R then return nil end
  return math.abs(units(R, toHP, maxHP) - units(R, fromHP, maxHP)) * R.perStep
end

function M.closingFrames(game, maxHP)
  local R = M.rules(game)
  if not R then return nil end
  local extra = (R.short and maxHP and maxHP < R.short) and R.perStep or 0
  return R.wait + extra
end

-- the whole drain, for tests and budgets
function M.drainFrames(game, fromHP, toHP, maxHP)
  local R = M.rules(game)
  if not R then return nil end
  return math.abs(units(R, toHP, maxHP) - units(R, fromHP, maxHP)) * R.perStep + M.closingFrames(game, maxHP)
end

-- AnimateExpBar.LoopBarAnimation (field.gen2RomTables.expBar152): each run
-- of the bar -- one per level, the bar restarting from empty -- pays `start`
-- frames for its first two pixels, one fewer for the next two, down to
-- `floor`.  A pixel that does not follow the last one starts a new run.
function M.expStepFrames(battle, shown)
  local d = battle and battle.game and battle.game.data
  local t = d and d.field and d.field.gen2RomTables
  local E = t and t.expBar152
  if type(E) ~= "table" or not (E.start and E.floor) then return nil end
  if battle.expLast152 == nil or shown ~= battle.expLast152 + 1 then battle.expRun152 = 0 end
  local k = battle.expRun152 or 0
  battle.expRun152, battle.expLast152 = k + 1, shown
  return math.max(E.floor, E.start - math.floor(k / (E.perValue or 2)))
end

return M
