-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 37'S PIECES, installed with the room's natives (FieldScripts), after round 36's:
--   * the Shadow POKeMON Lab's DNA samples and DNA lock (field/Lab37: natives
--     203 / 204 / 205 / 207 and the lock screen);
--   * who starts which battle sequence (battle/Cam37Battle: the send-out's
--     open + out, the foe trainer's win / lose at the end).

local M = {}

function M.install(scripts, t)
  pcall(function() require("src.colosseum.field.Lab37").install(scripts, t) end)
  pcall(function() require("src.colosseum.battle.Cam37Battle").install() end)
end

return M
