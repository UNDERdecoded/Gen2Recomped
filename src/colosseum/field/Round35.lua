-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 35'S PIECES, installed with the room's natives (FieldScripts), after round 34's:
--   * battle moves run their particle banks (battle/Ps35Battle on Ps35);
--   * the world map journey's bike dust (field/Bike35).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.battle.Ps35Battle").install() end)
  pcall(function() require("src.colosseum.field.Bike35").install() end)
end

return M
