-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GOLD / SILVER / CRYSTAL / PRISM, ROUND 145: THE BUY LIST'S BOTTOM BOX.
--
-- MenuHeader_Buy's scrolling menu enables its third function, and on these
-- cartridges that function is UpdateItemDescription (Prism:
-- Mart_UpdateItemDescription, the "Pack x" count and then the same call): on
-- every cursor move the box along the bottom is cleared and the highlighted
-- item's description printed in it, and on the CANCEL row the scrolling menu
-- adds (its string read off ScrollingMenu_UpdateDisplay) the box stays blank.
-- The port kept the clerk's opening line there for the whole visit and had
-- no CANCEL row.  A line the mart prints after a question ("Here you are!
-- Thank you!", not enough money) stays until the cursor moves, which is when
-- BuyMenuLoop comes back round and repaints the description.  Whether the
-- cartridge does any of this is field.gen2RomTables.martDesc145
-- (src/import/Gen2Parity145.lua); Polished keeps its own screen (r137), and
-- lists that draw their own currency box (arcade tickets, BP) are left alone.
-- Nothing here holds cartridge data.
local Strings = require("src.core.Strings")

local M = {}

function M.tables(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  if GV.get and GV.get() == "polishedcrystal" then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.martDesc145
  return type(T) == "table" and T.desc and T or nil
end

-- ListMenu.new's seam: a BUY list gets the CANCEL row and the description box
function M.attach(list, opts)
  if not (list and opts and opts.dialogue and list.title == "BUY") then return end
  if list.polishedMart137 or opts.moneyDraw then return end
  local T = M.tables(list.game)
  if not T then return end
  list.martDesc145 = T
  list.md145base = opts.footer
  list.items[#list.items + 1] = { value = "__cancel145", label = T.cancel or Strings("CANCEL"), cancel145 = true }
  local choose = list.onChoose
  -- A on the CANCEL row is B (ScrollingMenu returns B_BUTTON for it)
  list.onChoose = function(item, l)
    if item and item.cancel145 then
      l = l or list
      if l.game.stack:top() == l then l.game.stack:pop() end
      if l.onCancel then l.onCancel() end
      return
    end
    if choose then return choose(item, l) end
  end
end

local function description(list, item)
  if not item or item.cancel145 then return nil end
  local def = list.game.data.items and list.game.data.items[item.value]
  local d = def and def.description
  return type(d) == "string" and d ~= "" and d or nil
end

-- ListMenu:draw's seam: what the bottom box holds now
function M.footer(list, footer)
  if not (list and list.martDesc145) then return footer end
  if list.game.stack:top() ~= list then
    -- a question is up (quantity, YES/NO): its line is the box's
    list.md145msg = nil
    return footer
  end
  local item = list.items and list.items[list.index]
  if footer == nil or footer == list.md145base then return description(list, item) end
  -- a line printed after a question stays until the cursor moves
  if not list.md145msg then list.md145msg = { index = list.index } end
  if list.md145msg.index ~= list.index then
    list.md145msg = nil
    list.footer = list.md145base
    return description(list, item)
  end
  return footer
end

return M
