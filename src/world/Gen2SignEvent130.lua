-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 130: THE MAP-NAME SIGN GOES WHEN ANYTHING HAPPENS.
--
-- Crystal's and Polished Crystal's PlayerEvents zero wLandmarkSignTimer after every
-- player event except a map connection and turning on the spot (read off the
-- ROM: field.gen2RomTables.signEvent130, src/import/Gen2Parity130.lua).  So
-- the sign is gone the moment the START menu opens, a talk or a sign starts,
-- a script runs, a trainer sees the player, a battle begins -- and it does
-- not come back.  The port froze it under every menu and YES / NO box.
--
-- check(ow, game) runs from the overworld's draw: on a cartridge that has the
-- rule, a sign still up while anything sits on top of the overworld is
-- dropped.  (A connection crossing pushes nothing and runs no
-- script, so its sign stays, as on the cartridge.)  Nothing here holds
-- cartridge data.
local M = {}

function M.rule(game)
  local f = game and game.data and game.data.field
  local t = f and f.gen2RomTables
  return t and t.signEvent130 or nil
end

function M.check(ow, game)
  local sign = ow and ow.mapNameSign
  if not sign or sign.gen4 or sign.emerald or sign.frlg then return false end
  if not M.rule(game) then return false end
  -- anything on top of the overworld (a menu, a text box, a battle) came from
  -- a player event; a running script alone may be a map callback, which the
  -- cartridge runs inside map setup, not as a player event, so it keeps it
  local busy = game.stack and game.stack.top and game.stack:top() ~= ow
  if busy then
    ow.mapNameSign = nil -- xor a / ld [wLandmarkSignTimer], a
    return true
  end
  return false
end

return M
