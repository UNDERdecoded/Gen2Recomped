-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 30'S PIECES, installed with the room's natives (FieldScripts), after round 29's:
--   * native 111: the player is steering (field/Move30) - the lab's map flag after grandpa's talk;
--   * the evolution after a won battle, its scene and the forget-a-move menu (field/Evo30).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Move30").install(scripts, t) end)
  pcall(function() require("src.colosseum.field.Evo30").install(scripts) end)
end

return M
