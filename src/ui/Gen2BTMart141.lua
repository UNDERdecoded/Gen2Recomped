-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 141: THE BATTLE TOWER MART'S QUANTITY BOX.
--
-- BT_SelectQuantityToBuy loads BTBuyItem_MenuDataHeader, whose box is the
-- money mart's but whose display routine (BTDisplayPurchaseCost) prints the
-- cost with PrintNum's plain format -- no money sign, its own digit count --
-- and then " BP".  Round 140 opened the BP mart through the money mart's box,
-- so the cost read "¥" + seven digits.  field.gen2RomTables.polishedBT141.qty
-- (src/import/Gen2Parity141.lua) carries the box, the digits and the suffix.
-- Nothing here holds cartridge data.
local Font = require("src.render.Font")

local M = {}

local function spec(game)
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.polishedBT141
  return type(T) == "table" and type(T.qty) == "table" and T.qty or nil
end
M.spec = spec

-- tag a QuantityBox as the BP mart's (Gen2PolishedMarts131); returns the box
function M.mark(isBp, game, box)
  if isBp and box then box.bp141 = spec(game) end
  return box
end

-- Gen2Qty138.draw's seam: the box, "x" and the count where the money box puts
-- them, then the cost right-aligned in `digits` and the suffix
function M.drawQty(box)
  local Q = box.bp141
  local T = box.q138
  if not (Q and T) then return false end
  Font.drawBox(Q.x1, Q.y1, Q.x2 - Q.x1 + 1, Q.y2 - Q.y1 + 1)
  love.graphics.setColor(0, 0, 0, 1)
  local cx, cy = Q.x1 + (T.dx or 1), Q.y1 + (T.dy or 1)
  local digits = T.digits or 2
  local fmt = T.zeros and ("%0" .. digits .. "d") or ("%" .. digits .. "d")
  Font.draw((T.glyph or "×") .. fmt:format(box.qty), cx * 8, cy * 8)
  if box.unitPrice then
    -- DisplayPurchasePriceCommon: `inc hl` off the count's last digit, then
    -- PrintNum (the cell Gen2Qty138 puts the money sign in)
    local first = cx + 1 + digits
    local s = tostring(box.qty * box.unitPrice)
    local right = (first + (Q.digits or 5)) * 8
    Font.draw(s, right - Font.width(s), cy * 8)
    if Q.suffix then Font.draw(Q.suffix, right, cy * 8) end
  end
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
