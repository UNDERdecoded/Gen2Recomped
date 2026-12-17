-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 39'S PIECES, installed with the room's natives (FieldScripts), after round 38's:
--   * the battle camera's model box from the posed vertices (battle/Box39);
--   * (import side, not installed here: Skin39's envelope model matrix and
--     Catch39's catch formula, which battle/Battle19 uses through its hook).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.battle.Box39").install() end)
  pcall(function() require("src.colosseum.battle.Catch39").install() end)
end

return M
