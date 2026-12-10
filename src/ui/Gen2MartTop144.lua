-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 144: THE BUY SCREEN'S TOP-LEFT BOX.
--
-- The port wrote "BUY" in the corner of every buy list.  Prism's buy screens
-- draw none: Mart_PlaceMoneyTopRight (and the arcade's
-- PlaceArcadeTicketsTopRight) end in PlaceItemQuantityTopLeft, a box in the
-- top-left corner holding a line it prints in the VWF font ("Pack x"), and
-- the scrolling menu's third function, Mart_UpdateItemDescription, prints how
-- many of the highlighted item the pack holds right after it, every time the
-- cursor moves.  Box, line, cell and digits are field.gen2RomTables
-- .prismMart144 (src/import/Gen2Parity144.lua).  The VWF line is drawn in the
-- port's fixed-width font, squeezed into the cells the cartridge gives it.
-- Nothing here holds cartridge data.
local Font = require("src.render.Font")

local M = {}

function M.tables(game)
  local GV = require("src.core.GameVersion")
  if not (GV.get and GV.get() == "prism") then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.prismMart144
  return type(T) == "table" and T.box and T.label and T or nil
end

-- ListMenu:draw's seam for the title: true when this drew the corner
function M.draw(list)
  if not (list and list.title == "BUY" and list.dialogue) then return false end
  -- r146: Gold / Silver / Crystal draw nothing there (src/ui/Gen2MartTitle146.lua)
  do
    local okT, T146 = pcall(require, "src.ui.Gen2MartTitle146")
    if okT and T146.suppress(list) then return true end
  end
  local T = M.tables(list.game)
  if not T then return false end
  local B = T.box
  Font.drawBox(B.x1, B.y1, B.x2 - B.x1 + 1, B.y2 - B.y1 + 1)
  love.graphics.setColor(0, 0, 0, 1)
  local dy = T.labelAt and T.labelAt.dy or 1
  local lx, ly = (B.x1 + 1) * 8, (B.y1 + dy) * 8
  -- the cells up to the count's first one (the VWF tiles' span)
  local room = ((T.count and T.count.col or B.x1 + 6) - (B.x1 + 1)) * 8
  local w = Font.width(T.label)
  if w > room and room > 0 then
    love.graphics.push()
    love.graphics.translate(lx, ly)
    love.graphics.scale(room / w, 1)
    Font.draw(T.label, 0, 0)
    love.graphics.pop()
  else
    Font.draw(T.label, lx, ly)
  end
  local item = list.items and list.items[list.index]
  local C = T.count
  -- r145: the CANCEL row clears the count (Mart_UpdateItemDescription's four spaces)
  if C and item and item.value ~= nil and not item.cancel145 then
    local inv = list.game.save and list.game.save.inventory or {}
    local n = math.max(0, math.floor(tonumber(inv[item.value]) or 0))
    local s = tostring(n)
    local right = (C.col + (tonumber(C.digits) or 4)) * 8
    Font.draw(s, right - Font.width(s), C.row * 8)
  end
  return true
end

return M
