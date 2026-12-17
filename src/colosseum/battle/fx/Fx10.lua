-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 10: installs this round's pieces (called from battle/fx/Fx9.install; every piece
-- guards itself).
--   * battle/fx/Side10: the camera's mirror / yaw sign is the battle's mode flag for every handler (not the side).
--   * battle/fx/Sphere10: GPT1 shape 8 from code (a cone with an inward speed: the drain stream).
--   * battle/fx/Drain10: the drain stream also when the user's HP does not rise (full HP), at the drained line.

local M = {}

function M.install(BA)
  pcall(function() require("src.colosseum.battle.fx.Side10").install() end)
  pcall(function() require("src.colosseum.battle.fx.Sphere10").install() end)
  pcall(function() require("src.colosseum.battle.fx.Drain10").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.Fx11").install(BA) end) -- fx r11
end

return M
