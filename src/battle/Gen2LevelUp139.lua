-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 139: A BATTLE LEVEL-UP OF ONE OR SEVERAL LEVELS.
--
-- The port ran one "grew to level" line, one stats box and the move checks
-- per level.  All five Gen 2 cartridges (Gold / Silver 0F:6C74, Crystal
-- 0F:6E3B, Prism 0F:680A, Polished 0F:68CB) do this instead:
--   * the mon on the field: AnimateExpBar.LoopLevels, per level gained --
--     the bar runs to its end, wBattleMonLevel = that level, PrintPlayerHUD
--     (the HUD's <LV> steps up; HP is still the old HP / old max),
--     SFX_HIT_END_OF_EXP_BAR, "grew to level n"; then .FinishExpBar fills
--     from empty to the final length
--   * a mon off the field: one SFX_HIT_END_OF_EXP_BAR and one "grew to
--     level" line at the final level
--   * then once: the party stats recomputed, the battle mon's HP / max HP
--     copied in and UpdatePlayerHUD (no drain), LevelUpHappinessMod, the
--     stats box (GSC / Prism: PrintTempMonStats' final stats, see
--     src/ui/Gen2StatBox139.lua; Polished: PrintStatDifferences, round 137)
--   * .level_loop: LearnLevelMoves for every level gained
-- The order is the ROM's code, read and compared per cartridge in round 139;
-- nothing in this file holds cartridge data.
local M = {}

local GEN2 = { gold = true, silver = true, crystal = true, prism = true, polishedcrystal = true }

local function version()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() or nil
end

function M.applies()
  return GEN2[version() or ""] == true
end

-- applyShare's capture, taken before Experience.apply touches the mon
function M.capture(mon)
  if not (M.applies() and mon and mon.stats) then return nil end
  return { level = mon.level, hp = mon.hp, maxHP = mon.stats.hp }
end

-- SFX_HIT_END_OF_EXP_BAR by the port's sound name; Level_Up where a dataset
-- has no such row
local function ding(game)
  local Sound = require("src.core.Sound")
  local sfx = game and game.data and game.data.audio and game.data.audio.sfx
  if sfx and sfx.Sfx_HitEndOfExpBar then
    Sound.play(game.data, "Sfx_HitEndOfExpBar")
    M.lastSound = "Sfx_HitEndOfExpBar"
  else
    Sound.play(game.data, "Level_Up")
    M.lastSound = "Level_Up"
  end
end

-- BattleState:awardExp's seam: true when this queued the whole level-up
function M.run(battle, mon, name, levels, expBefore, pre)
  if not (M.applies() and battle and mon and levels and #levels > 0 and pre) then return false end
  local game = battle.game
  local v = version()
  local first, last = levels[1], levels[#levels]
  local polishedBefore
  if v == "polishedcrystal" then
    local SD = require("src.ui.Gen2StatDiff137")
    if not SD.tables(game and game.data) then return false end
    local note = SD.notes[mon]
    polishedBefore = note and note[first] and note[first].before
    if not polishedBefore then return false end
  end
  local Lines = require("src.ui.Gen2RomLines128")
  local Strings = require("src.core.Strings")
  local HudTiles = require("src.render.HudTiles")
  local function grewText(lv)
    return Lines.grewToLevel(game, name, lv) or Strings("%s grew\nto level %d!", name, lv)
  end
  local hud = battle.player
  local active = hud and mon == hud.mon
  local trace = { mon = mon, first = first, final = last, levels = #levels, active = active and true or false,
                  hudLevels = {}, grew = {} }
  if active then
    -- the HUD keeps the old level and HP until AnimateExpBar / the stat copy
    local old = {}
    for k, s in pairs(mon.stats) do old[k] = s end
    old.hp = pre.maxHP
    hud.hudLevel139 = pre.level
    hud.hudStats139 = old
    hud.shownHP = math.min(pre.hp, pre.maxHP)
    local len = HudTiles.geometry().expBarTiles * 8
    -- the bar holds its old length through the "gained" box (expBarNext's pin)
    battle.expShown = expBefore or 0
    battle.expHold = 0
    for i, lv in ipairs(levels) do
      if i > 1 then
        battle:actNext(function() battle.expShown = 0 battle.expHold = 0 battle.expTarget139 = len end)
      else
        battle:actNext(function() battle.expTarget139 = len end)
      end
      battle.nextInsert = (battle.nextInsert or 0) + 1
      table.insert(battle.queue, battle.nextInsert, { expBar = true })
      battle:actNext(function()
        hud.hudLevel139 = lv
        trace.hudLevels[#trace.hudLevels + 1] = lv
        ding(game)
      end)
      trace.grew[#trace.grew + 1] = lv
      battle:sayNext(grewText(lv))
    end
    -- .FinishExpBar: from empty to the final length
    battle:actNext(function()
      battle.expShown = 0 battle.expHold = 0 battle.expTarget139 = nil
    end)
    battle.nextInsert = (battle.nextInsert or 0) + 1
    table.insert(battle.queue, battle.nextInsert, { expBar = true })
    -- the new HP / max HP copied in, UpdatePlayerHUD: no drain
    battle:actNext(function()
      hud.hudLevel139, hud.hudStats139 = nil, nil
      hud.shownHP = mon.hp
      trace.hudSnapHP = mon.hp
    end)
  else
    battle:actNext(function() ding(game) end)
    trace.grew[#trace.grew + 1] = last
    battle:sayNext(grewText(last))
  end
  -- LevelUpHappinessMod: once per gain
  require("src.world.PikachuFollower").modifyHappiness(game.save, "LEVELUP", mon)
  if not require("src.pokemon.Gen2Friendship").levelUp(game.data, game.save, mon) then
    require("src.pokemon.Evolution").changeHappiness(mon, "LEVELUP")
  end
  -- the stats box: once, the final stats
  battle:uiNext(function()
    local StatBox = require("src.battle.BattleState").StatBox
    trace.boxes = (trace.boxes or 0) + 1
    local box = StatBox.new(game, mon, nil, last, polishedBefore)
    trace.box = box
    return box
  end)
  -- .level_loop: LearnLevelMoves for every level
  local Experience = require("src.battle.Experience")
  local def = require("src.pokemon.Gen2PolishedForms").def(battle.data, mon, battle.data.pokemon[mon.species])
  for _, lv in ipairs(levels) do
    for _, moveId in ipairs(Experience.movesLearnedAt(def, lv)) do battle:learnMove(mon, moveId) end
  end
  M.last = trace
  M.history = M.history or {}
  M.history[#M.history + 1] = trace
  return true
end

return M
