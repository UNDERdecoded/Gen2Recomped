-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 40'S PIECES, installed with the room's natives (FieldScripts), after round 39's:
--   * the thrown ball's own index and situation (battle/Catch40: TIMER by the
--     battle's turns, NEST by level, NET by type - they were thrown as POKe BALLs).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.battle.Catch40").install() end)
end

return M
