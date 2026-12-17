-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 12: installs this round's pieces (called from battle/fx/Fx11.install; every piece
-- guards itself).
--   * battle/fx/Ptcl12 (+ Ptcl12Import, needs a cacheVersion bump): the POKeMON models' own particles (MOLTRES's
--     flames, CHARIZARD's tail, the gas POKeMON ...) in battle, in the summary / PC pictures and on the field.

local M = {}

function M.install(BA)
  pcall(function() require("src.colosseum.battle.fx.Ptcl12").install() end)
end

return M
