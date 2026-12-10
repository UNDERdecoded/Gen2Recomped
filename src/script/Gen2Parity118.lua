-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2 HACK PARITY, ROUND 118: `wildoff` / `wildon`.
--
-- Script_wildoff / Script_wildon set and clear bit 5 of wStatusFlags, and
-- the overworld's RandomEncounter asks that bit before anything else
-- (CanUseSweetScent: `bit 5, a / jr nz, .no`).  Gold, Silver and Crystal
-- never run either command, so the port had them as no-ops.  Prism's
-- InitializeEventsScript OPENS on `wildoff`: a new game has no wild
-- encounters until the story's first scripted battle runs `wildon`.
--
-- The switch is honoured only on a cartridge whose new-game script carries
-- `wildoff` (field.gen2RomTables.wildOff, read off the player's ROM by
-- src/import/Gen2RomTables.lua); on every other cartridge both commands stay
-- the no-ops they were, so a misread byte elsewhere cannot switch wild
-- Pokemon off for good.  Nothing here holds cartridge data.
--
-- Gotcha kept from Gen2HackParity: a command's numeric return value is read
-- by ScriptRunner as a row to jump to, so every command returns nothing.

local Commands = require("src.script.Commands")

local M = {}

local function wildOff(game)
  game = game or package.loaded["src.core.Game"]
  local ok, v = pcall(function()
    return require("src.import.Gen2RomTables").get(game, "wildOff")
  end)
  return ok and v or nil
end
M.wildOff = wildOff

-- true while the cartridge's wStatusFlags bit 5 would be set
function M.encountersOff(save, game)
  if type(save) ~= "table" or not save.g2NoWild then return false end
  return wildOff(game) ~= nil
end

-- a new game: InitializeEventsScript's own `wildoff`
function M.seedNewGame(save, game)
  local w = wildOff(game)
  if type(save) == "table" and w and w.start then save.g2NoWild = true end
end

function Commands.g2_wild_switch(ctx, off)
  if not (ctx and ctx.save) or not wildOff(ctx.game) then return end
  ctx.save.g2NoWild = off and true or nil
end

return M
