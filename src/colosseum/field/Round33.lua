-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 33'S PIECES, installed with the room's natives (FieldScripts), after round 32's:
--   * the character step in the game's order + native 180 (field/Move33);
--   * the PC's POKeMON storage (field/Pc33);
--   * battle moves' effects from the move -> sequence table (battle/Wzx33).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Move33").install(scripts, t) end)
  pcall(function() require("src.colosseum.field.Pc33").install(scripts, t) end)
  pcall(function() require("src.colosseum.battle.Wzx33").install() end)
end

return M
