-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 27'S PIECES, installed with the room's natives (FieldScripts):
--   * native 173 (an e-mail arrives), the P*DA's e-mail entry (reading a mail
--     sets its flag), the world map's unlock rule (field/Mail27),
--   * a new POKeMON's first moves by the game's constructor (field/Gift27).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Mail27").install(scripts, t) end)
  pcall(function() require("src.colosseum.field.Gift27").install() end)
end

return M
