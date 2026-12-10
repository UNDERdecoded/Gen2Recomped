-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 132: THE BLUE CARD MART'S POINTS BOX.
--
-- Round 131's Blue Card counter drew the mart's money box, so it read "P20"
-- with a money sign in front of the points.  The cartridge's
-- PlaceBlueCardPointsTopRight draws its own Textbox, PrintNum's the balance
-- right-aligned in its digits and puts its suffix after it; the buy list's
-- PrintPointCosts does the same for each row.  The coordinates, widths and
-- strings are field.gen2RomTables.blueCardBox132 (src/import/Gen2Parity132.lua).
-- Nothing here holds cartridge data.
local M = {}

local function box(game)
  local f = game and game.data and game.data.field
  local t = f and f.gen2RomTables and f.gen2RomTables.blueCardBox132
  return type(t) == "table" and t.box and t.num and t or nil
end
M.box = box

-- PrintNum without leading zeros: right-aligned in `digits` columns
local function padded(n, digits)
  local s = tostring(math.max(0, math.floor(tonumber(n) or 0)))
  if digits and #s < digits then s = string.rep(" ", digits - #s) .. s end
  return s
end
M.padded = padded

-- a buy-list row's cost text, nil without the table
function M.cost(game, price)
  local B = box(game)
  if not (B and B.row) then return nil end
  return padded(price, B.row.digits) .. (B.row.suffix or "")
end

-- the ListMenu moneyDraw for the points box, nil without the table
function M.drawer(game, balance)
  local B = box(game)
  if not B then return nil end
  return function()
    local Font = require("src.render.Font")
    Font.drawBox(B.box.x, B.box.y, B.box.w, B.box.h)
    love.graphics.setColor(0, 0, 0, 1)
    local digits = tonumber(B.num.digits) or 3
    local num = tostring(math.max(0, math.floor(tonumber(balance()) or 0)))
    local right = (B.num.x + digits) * 8
    Font.draw(num, right - Font.width(num), B.num.y * 8)
    if B.suffix and B.suffix ~= "" then Font.draw(B.suffix, right, B.num.y * 8) end
  end
end

return M
