-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL: THE SPECIALS OF ITS STAT MODEL (Gen2PolishedStats).
--
--   special Special_HyperTrain     Celadon's Mr. Hyper.  SelectMonFromParty
--                                  (backing out answers 0; an egg prints
--                                  TextCantTrainEgg), TrainWhichStat and the
--                                  3x2 stat menu, then the level / effort
--                                  gate and the bit; 1 when a stat was
--                                  trained (the script then takes a Bottle
--                                  Cap), 0 otherwise
--   special FixPlayerEVsAndStats   MODERN EVs: every party mon trimmed into
--                                  510 and its stats recalculated
--
-- The menu's box, labels and every line printed come from the player's ROM
-- (field.polished.stats110.hyper, src/import/Gen2PolishedStatTables).
local Commands = require("src.script.Commands")

local M = {}

function M.install(H)
  local setVar = H.setVar
  local PS = require("src.pokemon.Gen2PolishedStats")

  local function hyper(ctx)
    local t = PS.tables(ctx.game and ctx.game.data)
    return t and t.hyper or nil
  end

  local function say(ctx, text)
    if type(text) == "string" and text ~= "" then Commands.show_text(ctx, text) end
  end

  -- the 3x2 menu; answers c = 1..6 (column-major, Special_HyperTrain's
  -- `ld a, [wMenuCursorY] / dec [wMenuCursorX] / jr z / add 3`) or nil
  local function pickStat(ctx, h)
    local game, runner = ctx.game, ctx.runner
    local menu = h.menu
    if not (game and runner and menu) then return nil end
    local picked
    game.stack:push(require("src.ui.Gen2GridMenu").new(game, {
      tx = menu.x1, ty = menu.y1, tw = menu.x2 - menu.x1 + 1, th = menu.y2 - menu.y1 + 1,
      rows = menu.rows, cols = menu.cols, spacing = menu.spacing, labels = menu.labels,
      onSelect = function(row, col) picked = row + (col - 1) * menu.rows runner:resume() end,
      onCancel = function() runner:resume() end,
    }))
    runner:yield()
    return picked
  end

  function Commands.g2_pc_hyper_train(ctx)
    local data = ctx.game and ctx.game.data
    local h = hyper(ctx)
    if not (h and PS.active(data)) then return setVar(ctx, 0) end
    local mon = H.pickPartyMon(ctx)
    if not mon then return setVar(ctx, 0) end
    if mon.isEgg or mon.egg then
      say(ctx, h.texts and h.texts.egg)
      return setVar(ctx, 0)
    end
    H.adoptPicked(ctx, mon)
    say(ctx, h.texts and h.texts.which)
    local c = pickStat(ctx, h)
    if not c then return setVar(ctx, 0) end
    local why = PS.hyperTrain(data, mon, c)
    if why == "ok" then return setVar(ctx, 1) end
    say(ctx, h.texts and h.texts[why])
    return setVar(ctx, 0)
  end
  H.SPECIALS.Special_HyperTrain = "g2_pc_hyper_train"

  -- FixPlayerEVsAndStats (03:$5d71): FixPlayerEVs (MODERN only), then
  -- UpdatePkmnStats for every party mon
  function Commands.g2_pc_fix_evs_and_stats(ctx)
    local data = ctx.game and ctx.game.data
    if not PS.active(data) then return end
    for _, mon in ipairs(ctx.save and ctx.save.party or {}) do
      if type(mon) == "table" and not (mon.isEgg or mon.egg) then
        if type(mon.statExp) == "table" and mon.statExp.spdef ~= nil then PS.fixEVs(mon.statExp, data) end
        PS.recalc(mon, data)
      end
    end
  end
  H.SPECIALS.FixPlayerEVsAndStats = "g2_pc_fix_evs_and_stats"
end

return M
