-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 138: A BATTLE LEVEL-UP OF SEVERAL LEVELS.
--
-- The port ran Crystal's order once per level: "grew to level n", the stats
-- window, the moves.  Polished's GiveExperiencePoints (0F:$68CB) does not:
--   * the mon on the field: AnimateExpBar.LoopLevels fills the bar, plays
--     the level-up sound and prints "grew to level n" for EACH level
--   * a mon off the field (Exp. Share): one sound and one "grew to level"
--     line, with the final level
--   * then, once, the party stats are copied aside (the 12 bytes from
--     MON_MAXHP), UpdatePkmnStats runs at the final level and
--     PrintStatDifferences shows old -> final in one window (two pages)
--   * LevelUpHappinessMod runs once per mon, not once per level
--   * .level_loop then runs LearnLevelMoves for every level gained
-- The window is src/ui/Gen2StatDiff137.lua's; the order is the ROM's code,
-- not data.  Nothing in this file holds cartridge data.
local M = {}

local function polished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() == "polishedcrystal" or false
end

-- BattleState:awardExp's seam (applyShare): true when this queued the
-- level-up rows, false to leave the per-level loop to run
function M.run(battle, mon, name, levels)
  if not (polished() and battle and mon and levels and #levels > 0) then return false end
  local SD = require("src.ui.Gen2StatDiff137")
  local game = battle.game
  if not SD.tables(game and game.data) then return false end
  local first, last = levels[1], levels[#levels]
  local note = SD.notes[mon]
  local before = note and note[first] and note[first].before
  if not before then return false end
  local Sound = require("src.core.Sound")
  local Lines = require("src.ui.Gen2RomLines128")
  local Strings = require("src.core.Strings")
  local function grew(lv)
    battle:actNext(function() Sound.play(game.data, "Level_Up") end)
    battle:sayNext(Lines.grewToLevel(game, name, lv) or Strings("%s grew\nto level %d!", name, lv))
  end
  local active = battle.player and mon == battle.player.mon
  if active then
    for _, lv in ipairs(levels) do grew(lv) end
  else
    grew(last)
  end
  -- LevelUpHappinessMod: once
  require("src.world.PikachuFollower").modifyHappiness(game.save, "LEVELUP", mon)
  if not require("src.pokemon.Gen2Friendship").levelUp(game.data, game.save, mon) then
    require("src.pokemon.Evolution").changeHappiness(mon, "LEVELUP")
  end
  -- PrintStatDifferences: old -> final
  battle:uiNext(function()
    local StatBox = require("src.battle.BattleState").StatBox
    return StatBox.new(game, mon, nil, last, before)
  end)
  if active then battle:drainNext() end
  -- .level_loop: LearnLevelMoves for every level
  local Experience = require("src.battle.Experience")
  local def = require("src.pokemon.Gen2PolishedForms").def(battle.data, mon, battle.data.pokemon[mon.species])
  for _, lv in ipairs(levels) do
    for _, moveId in ipairs(Experience.movesLearnedAt(def, lv)) do battle:learnMove(mon, moveId) end
  end
  M.last = { mon = mon, levels = #levels, first = first, final = last, active = active and true or false }
  return true
end

return M
