-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- MOVE FX + BATTLE CAMERA, round 11: installs this round's pieces (called from battle/fx/Fx10.install; every piece
-- guards itself).
--   * battle/fx/Trail11: GPT1 trails (0xE8) / direction-aligned pictures and the tornado's orbit in the velocity
--     slots (the drain moves' rainbow beam).
--   * battle/fx/Box11: the send-out OUT shots frame the model's skinned box (Dolphin); other shots keep Shot6's.
--   * battle/fx/Side11 (+ Side11Import, needs a cacheVersion bump): each battle's mode row -> Side10's flag.

local M = {}

function M.install(BA)
  pcall(function() require("src.colosseum.battle.fx.Trail11").install() end)
  pcall(function() require("src.colosseum.battle.fx.Box11").install() end)
  pcall(function() require("src.colosseum.battle.fx.Side11").install() end)
  pcall(function() require("src.colosseum.battle.fx.Fx12").install(BA) end) -- fx r12
end

return M
