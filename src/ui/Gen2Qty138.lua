-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL / PRISM, ROUND 138: THE BUY / SELL / TOSS QUANTITY BOX.
--
-- QuantityBox is Red / Blue's DisplayChooseQuantityMenu (up / down only, the
-- priced box at row 9).  These two cartridges run BuySellToss instead:
--   * left / right step by the routine's own `add a, n` (ten): right caps at
--     the maximum, left stops at 1 (`sub n + 1 / jr nc / xor a / inc a`)
--   * up / down step by one and wrap, as before
--   * the box is the routine's MenuHeader -- TossItem's with no price,
--     BuyItem's / SellItem's with one (along the bottom on both cartridges)
--   * inside it: the "x" one cell in (`ld de, n / add hl, de`), the count in
--     PrintNum's format, the price straight after it in PrintNum's money
--     format (the sign against the first digit, right-aligned in the field)
-- Every number here is field.gen2RomTables.qty138 (src/import/Gen2Parity138.lua);
-- nothing in this file holds cartridge data.
local Font = require("src.render.Font")

local M = {}

local function tables(game)
  local GV = require("src.core.GameVersion")
  local v = GV.get and GV.get()
  -- round 139: Gold / Silver / Crystal run the same BuySellToss
  -- (field.gen2RomTables.qty139, src/import/Gen2Parity139.lua)
  local key = (v == "gold" or v == "silver" or v == "crystal") and "qty139"
    or ((v == "polishedcrystal" or v == "prism") and "qty138")
  if not key then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables[key]
  return type(T) == "table" and T.step and T.toss and T.buy and T or nil
end
M.tables = tables

-- round 139: GSC's buy ceiling (qty139.buyMax), nil elsewhere
function M.buyMax(game)
  local GV = require("src.core.GameVersion")
  local v = GV.get and GV.get()
  if v ~= "gold" and v ~= "silver" and v ~= "crystal" then return nil end
  local T = tables(game)
  return T and tonumber(T.buyMax) or nil
end

-- round 139: a GSC cartridge's own mart line by its label (nil elsewhere)
function M.gscText(game, key)
  local GV = require("src.core.GameVersion")
  local v = GV.get and GV.get()
  if v ~= "gold" and v ~= "silver" and v ~= "crystal" then return nil end
  local t = game and game.data and game.data.text
  local s = t and t[key]
  return type(s) == "string" and s or nil
end

-- QuantityBox.new's seam
function M.attach(box, game, opts)
  local T = tables(game)
  if not T then return nil end
  box.q138 = T
  return T
end

-- QuantityBox:update's seam: true when this handled the frame
function M.update(box)
  local T = box.q138
  if not T then return false end
  local input = box.game.input
  if input:wasPressed("left") then
    box.qty = math.max(1, box.qty - T.step)
    return true
  elseif input:wasPressed("right") then
    box.qty = math.min(box.max, box.qty + T.step)
    return true
  end
  return false
end

-- QuantityBox:draw's seam
function M.draw(box)
  local T = box.q138
  if not T then return false end
  -- round 141: the BP mart's own box (Gen2BTMart141)
  if box.bp141 then
    local ok, r = pcall(require("src.ui.Gen2BTMart141").drawQty, box)
    if ok and r then return true end
  end
  local h = box.unitPrice and (T.buy or T.sell) or T.toss
  Font.drawBox(h.x1, h.y1, h.x2 - h.x1 + 1, h.y2 - h.y1 + 1)
  love.graphics.setColor(0, 0, 0, 1)
  local cx, cy = h.x1 + (T.dx or 1), h.y1 + (T.dy or 1)
  local digits = T.digits or 2
  local fmt = T.zeros and ("%0" .. digits .. "d") or ("%" .. digits .. "d")
  Font.draw((T.glyph or "×") .. fmt:format(box.qty), cx * 8, cy * 8)
  if box.unitPrice then
    local P = T.price or { digits = 7 }
    local sign = require("src.core.GameVersion").moneySign()
    -- r144: the Prism arcade's total is tickets: PrintNum without the money
    -- flag, no sign and no cell for one (src/import/Gen2Parity144.lua)
    if box.signless144 then sign = "" end
    local s = sign .. tostring(box.qty * box.unitPrice)
    -- the field: the sign's cell and the digits, after the count
    local first = cx + 1 + digits
    local right = (first + (box.signless144 and 0 or 1) + (P.digits or 7)) * 8
    Font.draw(s, right - Font.width(s), cy * 8)
  end
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
