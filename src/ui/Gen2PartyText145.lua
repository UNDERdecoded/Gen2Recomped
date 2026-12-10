-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 145: THE PARTY MENU'S LINE, FROM THE CARTRIDGE.
--
-- PrintPartyMenuText prints PartyMenuStrings[wPartyMenuActionText] in the
-- box under the party.  The port printed Gen 1's lines ("Use on which
-- one?", "Bring out which POKeMON?", "Use TM on which POKeMON?") or its own
-- "Choose a POKeMON." -- which on Prism also drew Crystal's capitals where
-- the cartridge spells "Choose a Pokemon." with $54.  The lines are
-- field.gen2RomTables.partyText145 (src/import/Gen2Parity145.lua); which one
-- a menu prints is the action value the caller stores, as the ROM's callers
-- do:
--   0  the START menu, the battle menu's PKMN, a script's party pick
--   1  an item used on a mon (UseItem / healing), Softboiled / Milk Drink
--   2  PickPartyMonInBattle (after a faint, the shift-mode switch)
--   3  a TM / HM (ChooseMonToLearnTMHM)
--   4  SWITCH's "Move to where?"
--   8  GiveItem
-- Those numbers are the cartridge's wPartyMenuActionText values (pret's
-- PARTYMENUACTION_* order), code constants, not data.  A picker with its own
-- prompt (the Battle Tower's, the Factory's) keeps it.
local M = {}

function M.lines(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.partyText145
  return type(T) == "table" and type(T.lines) == "table" and T.lines or nil
end

function M.action(menu)
  if menu.swapFrom then return 4 end
  if menu.softboiledFrom then return 1 end
  if menu.tmhm then return 3 end
  if menu.partyText145 then return menu.partyText145 end
  if menu.battle and menu.forceSwitch then return 2 end
  return 0
end

-- the line, or nil to leave the menu's own
function M.message(menu)
  if not menu then return nil end
  if menu.pickOnly and menu.pickPrompt ~= nil and not menu.swapFrom then return nil end
  local L = M.lines(menu.game)
  if not L then return nil end
  local s = L[M.action(menu)]
  if type(s) ~= "string" or s == "" then return nil end
  return s
end

return M
