-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 49'S PIECES, installed with the room's natives (FieldScripts), after round 48's:
--   * battle/Ev49: EV gain from the species' disc yields (Round49Import).
-- (Colo48's round-49 parts - the card's screen-pass cull, intro_zako, the trainer's own entrance, the class
-- songs - live in battle/Colo48 itself; the ride's end is field/FieldScene8's native 168.)
local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.battle.Ev49").install() end)
end

return M
