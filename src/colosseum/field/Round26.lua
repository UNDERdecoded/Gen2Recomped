-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 26'S PIECES, installed with the room's natives (FieldScripts):
--   * item numbers through the game's own lookup array (field/Items26),
--   * the e-files' cover question + file text (field/Efile26),
--   * the prize's player-level term and x2 multiplier (battle/Prize26),
--   * the trainer AI's item judgement from code (battle/Battle26AI),
--   * gift POKeMON without listed moves get their level-up moves (field/Gift26),
--   * native 170, an actor touching a line (field/Line26).

local M = {}

function M.install(scripts, t)
  local f = scripts and scripts.f
  pcall(function() require("src.colosseum.field.Items26").install(f and f.cache) end)
  pcall(function() require("src.colosseum.field.Efile26").install() end)
  pcall(function() require("src.colosseum.battle.Prize26").install(require("src.colosseum.battle.BattleApp")) end)
  pcall(function() require("src.colosseum.battle.Battle26AI").install(require("src.colosseum.battle.BattleApp")) end)
  pcall(function() require("src.colosseum.field.Gift26").install(scripts) end)
  pcall(function() require("src.colosseum.field.Line26").natives(scripts, t) end)
end

return M
