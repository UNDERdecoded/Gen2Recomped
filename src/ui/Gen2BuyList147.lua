-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GOLD / SILVER / CRYSTAL / PRISM, ROUND 147: THE BUY LIST'S ROWS.
--
-- BuyMenu blanks the whole screen (BlankScreen) and runs MenuHeader_Buy's
-- scrolling menu straight onto it -- no frame: ScrollingMenu never calls
-- InitScrollingMenu, so the white screen, the money box and the text box are
-- all there is.  What the port had wrong was where the rows go: the menu
-- starts one row and one column in from the header's corner (1,3), so the
-- names sit on rows 4 / 6 / 8 / 10 with the cursor in column 1, and the price
-- routine prints a row BELOW its name, `cols` cells along (PrintBCDNumber,
-- right-aligned in its 7 cells: "    ¥300" ends in column 16).  The port put
-- the names a row higher and the price beside the name at the right edge.
-- The scroll arrows go in the header's right column (▲ on its top row once
-- scrolled, ▼ on its bottom row while four goods fill the box).  Every number
-- is field.gen2RomTables.buyList147 (src/import/Gen2Parity147.lua).
-- Nothing here holds cartridge data.
local Font = require("src.render.Font")

local M = {}

function M.tables(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.buyList147
  return type(T) == "table" and T.first and T.price and T.cursor and T or nil
end

local function cells(s)
  return math.floor((Font.width(s) or 0) / 8 + 0.5)
end

-- ListMenu.new's seam (after the r145 CANCEL row): only the lists r145
-- dressed (GSC / Prism money buy lists)
function M.attach(list)
  if not (list and list.martDesc145 and list.title == "BUY") then return end
  local T = M.tables(list.game)
  if not T then return end
  local nameCol = T.left + T.first.dx
  local firstRow = T.top + T.first.dy
  local step = T.step or 2
  -- ListMenu draws row r at listTop + r * 16: only a two-row step fits it
  if step ~= 2 then return end
  list.buyList147 = {
    listTop = (firstRow - step) * 8,
    listX = nameCol * 8,
    cursorX = (T.left + T.cursor.dx) * 8,
  }
  local off = T.price.offset or 0
  local col = nameCol + off % 20
  local below = math.floor(off / 20)
  local width = T.price.width or 7
  for _, item in ipairs(list.items or {}) do
    if item.right and not item.cancel145 and not item.rightAt then
      local s = tostring(item.right)
      if not T.price.leftAlign then
        local pad = width - cells(s)
        if pad > 0 then s = string.rep(" ", pad) .. s end
      end
      item.right = s
      item.rightAt = { col = col, below = below }
    end
  end
end

-- ListMenu:draw's seam after the rows: the scroll arrows
function M.arrows(list)
  local T = M.tables(list.game)
  if not (T and list.buyList147) then return end
  love.graphics.setColor(0, 0, 0, 1)
  local scroll = list.scroll or 0
  if T.upArrow and scroll > 0 then
    if type(T.upArrowRows) == "table" then
      -- the tile LoadFontsExtra put under that code, pixel by pixel
      for r, bits in ipairs(T.upArrowRows) do
        for c = 0, 7 do
          if math.floor(bits / 2 ^ (7 - c)) % 2 == 1 then
            love.graphics.rectangle("fill", T.right * 8 + c, T.top * 8 + r - 1, 1, 1)
          end
        end
      end
    else
      Font.drawCode(T.upArrow, T.right * 8, T.top * 8)
    end
  end
  -- the rows filled without reaching the CANCEL row (the last item)
  if T.downArrow and scroll + (list.rows or 4) < #(list.items or {}) then
    Font.drawCode(T.downArrow, T.right * 8, T.bottom * 8)
  end
end

return M
