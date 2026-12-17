-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 3: installs this round's pieces (called from
-- battle/fx/Fx2.install; every piece guards itself).
--   * battle/fx/ParticleDraw1 (edited): the mirror wrap as one seam-free quad (the user's "+" split), the
--     subtract blend unweighted, the texture filters from the kind word.
--   * battle/fx/Attach3: effects on a locator joint follow its position reference (the Snag Ball in hand).
--   * battle/fx/CamAxes3: the game's battle axes (x) onto the port's (z): far-side camera mirror, world-placed shots / scenes.
--   * battle/fx/Hyper3: Hyper Mode's sequences start their shot and are waited for (0x80208404 phase 2).

local M = {}

function M.install(BA)
  pcall(function() require("src.colosseum.battle.fx.Attach3").install() end)
  pcall(function() require("src.colosseum.battle.fx.Hyper3").install(BA) end)
  pcall(function() require("src.colosseum.battle.fx.CamAxes3").install() end)
  pcall(function() require("src.colosseum.battle.fx.Fx4").install(BA) end) -- fx r4: type-4 commands 1..12 (battle/fx/Cmd4)
end

return M
