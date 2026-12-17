-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 28'S PIECES, installed with the room's natives (FieldScripts), after round 27's:
--   * the P*DA's e-mail page in the game's windows 0x73-0x76, the arrival notice, the
--     automatic mails' rule (field/Mail28).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Mail28").install(scripts, t) end)
end

return M
