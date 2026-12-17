-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 31'S PIECES, installed with the room's natives (FieldScripts), after round 30's:
--   * the evolution scene's cries (field/Evo31);
--   * the name entry after a purification (field/Name31) is opened by field/Relic29's YES.

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Evo31").install() end)
end

return M
