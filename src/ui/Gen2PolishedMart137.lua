-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 137: THE MART'S BUY SCREEN.
--
-- Polished's BuyMenu is its own full screen (BuyMenu_InitGFX), not Crystal's
-- list over the map: a "Bag xN" box top-left (how many of the highlighted
-- item the pack holds), the money box top-right, a five-cell column on the
-- left (the shop art and the item's icon), the list with NO frame of its own
-- (BuyMenuLoop never calls InitScrollingMenu, so the MenuHeader's coords are
-- only where ScrollingMenu writes: the cursor at x1, names one right, two
-- rows each, the price -- or the Blue Card's points -- one row down at name +
-- spacing + the routine's step), the CANCEL row the scrolling menu adds, and
-- the item's description in the box along the bottom, repainted on every
-- move.  Every cell is field.gen2RomTables.polished137.mart
-- (src/import/Gen2Parity137.lua).  The left column's art and the item icons
-- are not imported yet: the column is left blank.  Nothing here holds
-- cartridge data.
local Font = require("src.render.Font")
local Strings = require("src.core.Strings")

local M = {}

local function polished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() == "polishedcrystal" or false
end

function M.tables(data)
  if not polished() then return nil end
  local f = data and data.field
  local P = f and f.gen2RomTables and f.gen2RomTables.polished137
  local T = P and P.mart
  return type(T) == "table" and T.headers and T.headers.money and T.scroll and T or nil
end

local function kindOf(list, opts)
  local first = list.items and list.items[1]
  if first and type(first.value) == "string" and first.value:find("^candy") then return "candy" end
  if opts and opts.moneyDraw then return "points" end
  -- round 139: the TM mart's list (TMMenuDataHeader_Buy; src/ui/Gen2TMMart139.lua)
  if opts and opts.tm139 then return "tm" end
  return "money"
end

-- ListMenu.new's seam (a BUY list on Polished): the layout, the CANCEL row
function M.attach(list, opts)
  local T = M.tables(list.game and list.game.data)
  if not T then return end
  local kind = kindOf(list, opts)
  local H = T.headers[kind] or T.headers.money
  list.polishedMart137 = { T = T, H = H, kind = kind }
  list.rows = tonumber(H.rows) or list.rows
  -- ScrollingMenu's own last row (ScrollingMenu_CancelString): A on it is B
  list.items[#list.items + 1] = { value = "__cancel137", label = Strings("CANCEL"), cancel137 = true }
  local choose = list.onChoose
  list.onChoose = function(item, l)
    if item and item.cancel137 then
      local top = l.game.stack:top()
      if top == l then l.game.stack:pop() end
      if l.onCancel then l.onCancel() end
      return
    end
    if choose then return choose(item, l) end
  end
end

local function cell(H, S, k, extra)
  local first = (H.flags or 0) >= 0x80 and (S.firstFlag7 or 1) or (S.first or 21)
  local p = H.y1 * 20 + H.x1 + first + k * (S.step or 40) + (extra or 0)
  return p % 20, math.floor(p / 20)
end
M._cell = cell

local function bagCount(list, item)
  if not item or item.cancel137 then return nil end
  local save = list.game.save
  if type(item.value) == "string" and item.value:find("^candy") then
    local jar = save.g2ExpCandy131 or {}
    return tonumber(jar[tonumber(item.value:match("%d+"))]) or 0
  end
  return tonumber(save.inventory and save.inventory[item.value]) or 0
end

local function description(list, item)
  if not item or item.cancel137 then return nil end
  local def = list.game.data.items and list.game.data.items[item.value]
  local text = def and def.description
  if type(text) == "string" and text ~= "" then return text end
  -- round 138: an Exp. Candy's own line (src/ui/Gen2MartArt138.lua)
  local okC, c = pcall(require("src.ui.Gen2MartArt138").candyDescription, list, item)
  if okC and c then return c end
  return nil
end

-- the bottom box: the clerk's line while a question is up or just answered,
-- the highlighted item's description while browsing
local function bottomText(list, item)
  local footer = list.footer
  if type(footer) == "function" then
    local ok, t = pcall(footer, list, item)
    footer = ok and t or nil
  end
  local st = list.pm137state
  if not st or st.index ~= list.index then
    st = { index = list.index, footer = footer }
    list.pm137state = st
  end
  if list.game.stack:top() ~= list or footer ~= st.footer then return footer end
  return description(list, item)
end

function M.draw(list)
  local L = list.polishedMart137
  local T, H, S = L.T, L.H, L.T.scroll
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)
  local item = list.items[list.index]
  -- the "Bag xN" box
  local bb = T.bagBox
  if bb then Font.drawBox(bb.x, bb.y, bb.w, bb.h) end
  love.graphics.setColor(0, 0, 0, 1)
  local n = bagCount(list, item)
  -- round 139: the TM mart prints Owned / Unowned there instead
  -- (UpdateTMHMDescriptionAndOwnership; src/ui/Gen2TMMart139.lua)
  if L.kind == "tm" then
    n = nil
    local okO, own = pcall(require("src.ui.Gen2TMMart139").ownership, list, item)
    if okO and own then Font.draw(own.text, own.x * 8, own.y * 8) end
  end
  if n and T.bag then
    Font.draw(T.bagLabel or "Bag", T.bag.x * 8, T.bag.y * 8)
    local C = T.count or { x = 5, y = 1, digits = 4 }
    local digits = C.digits or 4
    local s = ("%" .. digits .. "d"):format(n)
    Font.draw(s, C.x * 8, C.y * 8)
    -- the "x" over the first cell, one left when that cell holds a digit
    local xAt = (s:sub(1, 1) ~= " ") and (C.x - 1) or C.x
    -- clear the cell first: the space PrintNum left (or "Bag"'s trailing one)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", xAt * 8, C.y * 8, 8, 8)
    love.graphics.setColor(0, 0, 0, 1)
    Font.draw(T.countGlyph or "x", xAt * 8, C.y * 8)
  end
  -- round 138: the left column -- shop art and the item's icon
  -- (src/ui/Gen2MartArt138.lua)
  pcall(require("src.ui.Gen2MartArt138").draw, list, item)
  love.graphics.setColor(0, 0, 0, 1)
  -- the list: no frame; names, prices (a row down), the cursor in column x1
  for k = 0, list.rows - 1 do
    local i = list.scroll + k + 1
    local it = list.items[i]
    if not it then break end
    local nx, ny = cell(H, S, k)
    Font.draw(it.label, nx * 8, ny * 8)
    if it.right and not it.cancel137 then
      local px, py = cell(H, S, k, (H.spacing or 0) + (T.price or 16))
      if L.kind == "points" then
        Font.draw(it.right, px * 8, py * 8)
      else
        -- PrintBCDNumber: the sign and 2 x n digits, right-aligned in the field
        local cells = 1 + 2 * ((T.priceFlags or 3) % 32)
        Font.draw(it.right, (px + cells) * 8 - Font.width(it.right), py * 8)
      end
    end
    if i == list.index then
      local Theme = require("src.ui.Theme")
      -- round 138: the cursor column's palette (_CGB_BuyMenu's box)
      local okI, ink = pcall(require("src.ui.Gen2MartArt138").inkAt, list, H.x1, ny)
      local drew = false
      if okI and ink then
        local okD, d = pcall(require("src.ui.Gen2MartArt138").drawCursor, Theme.cursor, H.x1 * 8, ny * 8, ink)
        drew = okD and d
      end
      if not drew then Font.drawCode(Theme.cursor, H.x1 * 8, ny * 8) end
    end
  end
  -- the scroll arrows (MenuData bit 4): up at (x2, y1), down at (x2, y2)
  if (H.mdFlags or 0) % 32 >= 16 then
    if list.scroll > 0 then
      love.graphics.polygon("fill", H.x2 * 8 + 1, H.y1 * 8 + 6, H.x2 * 8 + 7, H.y1 * 8 + 6, H.x2 * 8 + 4, H.y1 * 8 + 2)
    end
    if list.scroll + list.rows < #list.items then
      love.graphics.polygon("fill", H.x2 * 8 + 1, H.y2 * 8 + 2, H.x2 * 8 + 7, H.y2 * 8 + 2, H.x2 * 8 + 4, H.y2 * 8 + 6)
    end
  end
  -- the money box (PlaceMoneyTopRight), or the Blue Card's points box
  if list.moneyDraw then
    list.moneyDraw(list)
  else
    local mb = list.game.data.field and list.game.data.field.gen2RomTables
      and list.game.data.field.gen2RomTables.moneyBox124 or nil
    if mb then
      Font.drawBox(mb.left, mb.top, mb.right - mb.left + 1, mb.bottom - mb.top + 1)
    else
      Font.drawBox(11, 0, 9, 3)
    end
    love.graphics.setColor(0, 0, 0, 1)
    local sign = require("src.core.GameVersion").moneySign()
    local money = ("%s%d"):format(sign, list.money and list.money() or 0)
    Font.draw(money, 152 - Font.width(money), 8)
  end
  -- the bottom box: description / the clerk
  local db = T.descBox or { x = 0, y = 12, w = 20, h = 6 }
  Font.drawBox(db.x, db.y, db.w, db.h)
  love.graphics.setColor(0, 0, 0, 1)
  local text = bottomText(list, item)
  if text and text ~= "" then
    local flat = {}
    for _, page in ipairs(require("src.render.TextBox").paginate(text)) do
      for _, line in ipairs(page) do flat[#flat + 1] = line end
    end
    local d = T.desc or { x = 1, y = 14 }
    local y = d.y * 8
    for i = math.max(1, #flat - 1), #flat do
      Font.draw(flat[i], d.x * 8, y)
      y = y + 16
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return M
