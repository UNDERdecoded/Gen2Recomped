-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ FIX-PLUS round 1 (user 2026-12-20: "the prologue's battles lack the normal Colosseum battle presentation -
-- animations, camera, intro"): THE BATTLE PRESENTATION WITHOUT A DISC ROOM FIRST.
--
-- The battle's presentation pieces (the move sequences Wzx33, the particles Ps35Battle, the battle cameras Cam36 / Cam37,
-- the send-out order and the throw Intro38 / Flow52, the colosseum entrance Colo48, the boxes, the fx rounds ...) are
-- installed by field/FieldScripts:natives() - that is, when the first DISC room's script loads. A COLOSSEUM+ run that
-- starts in a + room (the prologue P1's hideout rooms: no disc script; a + CONTINUE in a + room) fought its battles
-- without them: a fixed wide camera, no trainer motion, no ball throw, the POKeMON simply there. Battle Mode had the same
-- gap and installs them itself (front/BattleMode5.installBattle); PlusBattle.start now does the same through M.ensure
-- (every piece's install is idempotent - a disc room loading later installs nothing twice).
-- No game data here.

local M = {}
M.stats = { ensured = 0 }
M.done = false

function M.ensure(f)
  if not (f and f.cache) then return end -- (a real field: the battle data come from its cache; a test's bare field gets none)
  if not M.done then
    M.done = true
    pcall(function() require("src.colosseum.front.BattleMode5").installBattle() end)
    for _, name in ipairs({ "src.colosseum.battle.Colo48", "src.colosseum.battle.Charge48", "src.colosseum.battle.Ev49", "src.colosseum.battle.Weather1" }) do
      pcall(function() require(name).install() end)
    end
    M.stats.ensured = M.stats.ensured + 1
  end
  -- the battle's room objects (field/Robj36: per field)
  if f and not f._fixplusRobj then
    f._fixplusRobj = true
    pcall(function() require("src.colosseum.field.Robj36").install(f) end)
  end
end

return M
