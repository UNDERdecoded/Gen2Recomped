-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 147: THE SAVE'S LAST TWO DETAILS.
--
-- * The text speed.  Gold / Silver / Crystal print "SAVING... DON'T TURN OFF
--   THE POWER." and "<PLAYER> saved the game." with wOptions forced to a
--   fixed letter delay (pushed, set, printed, popped) -- medium whatever the
--   OPTION says.  Prism and Polished print at the player's speed.  The lines
--   and their delay are field.gen2RomTables.saveSpeed147.
-- * NO.  SaveMenu's `.refused` returns carry, and StartMenu_Save hands back
--   0 -- StartMenu's `.Reopen` -- on all five: the START menu comes back, it
--   does not drop to the map.  (That return code is the cartridge's menu
--   flow, read here as code, not data.)
-- (src/import/Gen2Parity147.lua)  Nothing here holds cartridge data.
local M = {}

function M.speedFor(game, text)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.saveSpeed147
  if type(T) ~= "table" or type(T.lines) ~= "table" then return nil end
  for _, l in ipairs(T.lines) do
    if l.text == text then return tonumber(l.delay) end
  end
  return nil
end

-- a save line's TextBox: the cartridge's forced speed, if it has one
function M.dress(game, box, text)
  local d = M.speedFor(game, text)
  if d and d > 0 and box then box.textSpeed147 = d end
  return box
end

-- NO on the save question: back to the START menu
function M.refused(game)
  local okS, Screens = pcall(require, "src.ui.Screens")
  if okS and Screens and Screens.push then
    local ok, err = pcall(Screens.push, game, "StartMenu")
    if not ok then print("[save147] " .. tostring(err)) end
  end
end

return M
