-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 48'S PIECES, installed with the room's natives (FieldScripts), after round 47's:
--   * battle/Colo48: the colosseum challenges' presentation in battle (crowd, round name,
--     fly-over, trainer entrance, battle music) from the battle / field / kind rows.
--   * field/Ending48: after the credits the post-game starts at the Outskirt Stand (native 95's
--     floor change, the restart place), not at the title.
--   * battle/Charge48: two-turn moves charge on the first turn (event.charge for fx's Class5).
local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.battle.Colo48").install() end)
  pcall(function() require("src.colosseum.field.Ending48").install() end)
  pcall(function() require("src.colosseum.battle.Charge48").install() end)
end

return M
