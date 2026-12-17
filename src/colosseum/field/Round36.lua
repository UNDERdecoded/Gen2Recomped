-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 36'S PIECES, installed with the room's natives (FieldScripts), after round 35's:
--   * the battle camera (battle/Cam36Battle on battle/BattleCam36);
--   * every character model's joint constraints (field/Robj36).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.battle.Cam36Battle").install() end)
  pcall(function() require("src.colosseum.field.Robj36").install(scripts and scripts.f) end)
end

return M
