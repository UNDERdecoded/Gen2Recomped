-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 29'S PIECES, installed with the room's natives (FieldScripts), after round 28's:
--   * the e-mail picture viewer (window 0x77, field/Mail29);
--   * the Relic Stone: natives 242 / 194 and the purification (field/Relic29);
--   * native 169 holds while a talk / battle / message runs (field/Sight29).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Mail29").install() end)
  pcall(function() require("src.colosseum.field.Relic29").install(scripts, t) end)
  pcall(function() require("src.colosseum.field.Sight29").install(scripts, t) end)
end

return M
