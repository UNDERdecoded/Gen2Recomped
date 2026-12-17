-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 151: the PACK's TM/HM pocket (engine/items/tmhm.asm).
--
--   BOX   TMHM_ShowTMMoveDescription prints the hovered machine's MOVE
--         description (PrintMoveDescription), on every cartridge.  Gold /
--         Silver / Crystal's TM items carry ItemDescriptions' "?", which is
--         what the app's box showed.
--   ROWS  TMHM_DisplayPocketItems (Gold / Silver / Crystal) prints the machine
--         number -- two digits with leading zeros for a TM, "H" and one digit
--         for an HM -- then the move's name three cells on; the count ("x")
--         only for TMs.  The app printed the item name ("TM01") and a count
--         on HMs.
--
--   PACK    the pack picture per gender (Kris's on Crystal, Prism's two).
--   BATTLE  the battle menu's FIGHT / PACK / RUN strings (BattleMenuHeader's
--           text): the app printed ITEM where every cartridge says PACK.
--
-- The descriptions are field.gen2RomTables.moveDesc151 (src/import/
-- Gen2Parity151.lua); move names are the imported moves.  Nothing here holds
-- cartridge data.
local M = {}

local function descs(game)
  local data = game and game.data
  local t = data and data.field and data.field.gen2RomTables
  return t and t.moveDesc151 or nil
end

function M.machineDesc(game, def)
  if not (type(def) == "table" and type(def.machine) == "table") then return nil end
  local D = descs(game)
  if not D then return nil end
  local mv = game.data.moves and game.data.moves[def.machine.move]
  local n = mv and tonumber(mv.index)
  return n and D[n] or nil
end

function M.machineRows(game, items)
  if not descs(game) then return end
  local GV = require("src.core.GameVersion")
  local v = GV.get()
  if not (v == "gold" or v == "silver" or v == "crystal") then return end
  for _, row in ipairs(items) do
    local def = game.data.items[row.value]
    local m = def and def.machine
    local mv = m and game.data.moves and game.data.moves[m.move]
    if mv and tonumber(m.number) then
      -- TMHMPocket_GetCurrentLineCoord: the number from column 5, the name
      -- three cells on, the cursor a column before; the count a row below
      -- at column 5 + 9
      row.labelX151, row.cursorX151 = 5 * 8, 4 * 8
      if m.kind == "HM" then
        row.label = ("H%d %s"):format(tonumber(m.number), mv.name or m.move)
        row.right = nil
      elseif m.kind == "TM" then
        row.label = ("%02d %s"):format(tonumber(m.number), mv.name or m.move)
        row.rightAt = { col = 14, below = 1 }
      end
    end
  end
end

-- the pack picture for this player's gender (field.gen2RomTables.packArt151):
-- Kris's pack on Crystal, both of Prism's (the importer wrote none for
-- Prism, whose DrawPackGFX has no pointer table); nil = the importer's own
local packCache = {}
function M.packImage(game, pocket)
  local data = game and game.data
  local t = data and data.field and data.field.gen2RomTables
  local R = t and t.packArt151
  if not R then return nil end
  local g = game.save and game.save.player and game.save.player.gender
  local set = R[g == "girl" and "girl" or "boy"]
  local hex = set and set[(pocket or 0) % 4]
  if type(hex) ~= "string" then return nil end
  if packCache[hex] ~= nil then return packCache[hex] or nil end
  packCache[hex] = false
  pcall(function()
    local raw = {}
    for b in hex:gmatch("%x%x") do raw[#raw + 1] = tonumber(b, 16) end
    local img = require("src.import.ImageWriter").decode2bpp(raw, 40, 24)
    packCache[hex] = love.graphics.newImage(img)
  end)
  return packCache[hex] or nil
end

-- the battle menu's FIGHT / PACK / RUN (field.gen2RomTables.battleMenu151)
function M.battleLabel(game, key)
  local data = game and game.data
  local t = data and data.field and data.field.gen2RomTables
  local R = t and t.battleMenu151
  local v = R and R[key]
  if type(v) == "string" and v ~= "" and not v:find("[<{]") then return v end
  return nil
end

return M
