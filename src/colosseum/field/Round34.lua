-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 34'S PIECES, installed with the room's natives (FieldScripts), after round 33's:
--   * event rooms (the train rides): native 95 to an event floor plays it (field/Event34);
--   * the PC storage's box summaries and marks (field/Pc34);
--   * the world map's journey scene (field/World34).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Event34").install(scripts, t) end)
  pcall(function() require("src.colosseum.field.Pc34").install() end)
  pcall(function() require("src.colosseum.field.World34").install(scripts) end)
end

return M
