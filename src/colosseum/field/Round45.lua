-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 45'S PIECES, installed with the room's natives (FieldScripts), after round 44's:
--   * field/Summary45: a Shadow member's summary info page is window 0x55 with the
--     five-segment heart gauge, the heart line and the hidden nature (from code).
--   * field/Scent45: the scents from the bag (heart action 4, Hyper Mode cleared).
--   * battle/Hyper45: Hyper Mode / CALL / the send-out heart drop as the code does them.
--   * field/Colo45: native 97's character part (the colosseums' entrances on lifts / gates).
--   * field/Ending45: native 95 to the credits floor plays movie/staffroll.thp (Round45Import).
local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Summary45").install() end)
  pcall(function() require("src.colosseum.field.Scent45").install() end)
  pcall(function() require("src.colosseum.battle.Hyper45").install() end)
  pcall(function() require("src.colosseum.field.Colo45").install(scripts, t) end)
  pcall(function() require("src.colosseum.field.Ending45").install() end)
end

return M
