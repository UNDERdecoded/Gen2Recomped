-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 148: AskOverwriteSaveFile.
--
-- After the save question (and before a CHANGE BOX save) the cartridge
-- looks at the save already on it.  None: it saves.  Someone else's (another
-- player ID -- a NEW GAME started over a file): "There is another save file.
-- Is it OK to overwrite?" (Polished: "Warning! There is a save file from
-- another game...", asked with the cursor on NO).  This player's own: Gold,
-- Silver and Crystal ask "There is already a save file. Is it OK to
-- overwrite?" every time; Prism and Polished go straight on.  The port saved
-- without asking.  The lines and how they are asked come from the ROM
-- (field.gen2RomTables.overwrite148, src/import/Gen2Parity148.lua); the
-- YES/NO sits at SaveTheGame_yesorno's spot (round 147's yesNo147).
-- Nothing here holds cartridge data.
local M = {}

function M.tables(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.overwrite148
  return type(T) == "table" and T or nil
end

-- the save on disk's player ID, or nil (no save, or unreadable)
function M.diskId(game)
  if M._diskId then return M._diskId(game) end
  local okS, SaveData = pcall(require, "src.core.SaveData")
  if not okS then return nil end
  local okL, disk = pcall(SaveData.load)
  if not (okL and type(disk) == "table" and type(disk.player) == "table") then return nil end
  return disk.player.id
end

-- which line, if any, the cartridge asks for this save
function M.question(game)
  local T = M.tables(game)
  if not T then return nil end
  local disk = M.diskId(game)
  if disk == nil then return nil end
  local mine = game.save and game.save.player and game.save.player.id
  if mine ~= nil and disk == mine then
    return T.sameText, T.sameAsk
  end
  return T.otherText, T.otherAsk, T.noYes
end

-- ask when the cartridge would, then `go` (YES / nothing asked) or `refuse`
function M.check(game, go, refuse)
  local text, ask, noYes = M.question(game)
  if type(text) ~= "string" or text == "" then return go() end
  local TextBox = require("src.render.TextBox")
  local YN = require("src.ui.Gen2YesNo147")
  local cb = YN.box(game, ask == "SaveTheGame_yesorno" and ask or nil)
  game.stack:push(TextBox.new(game, text, nil, {
    choiceBox = cb,
    defaultNo = noYes or nil,
    choice = function(yes)
      if yes then go() else refuse() end
    end,
  }))
end

return M
