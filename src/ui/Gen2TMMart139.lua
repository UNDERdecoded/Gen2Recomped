-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 139: THE TM MART (TMMart, mart type 9).
--
-- The port opened it as the BUY / SELL / QUIT counter over the Marts row
-- read one byte an item -- but a TM mart's row is `db n, (db machine - 1,
-- dw price) x n`, so the Goldenrod 5F and Celadon 3F counters listed bytes of
-- prices as items.  The cartridge runs:
--   * ReadMart (the rows, each with its own price), the intro line
--   * BuyTMMenu: the buy list (TMMenuDataHeader_Buy: the machine's name,
--     its price), the left column showing LoadTMHMIcon's disc in the
--     palette LoadTMHMIconPalette picks by the move's type
--   * TMMartAskPurchaseQuantity: a machine already owned answers "You
--     already have that TM." (CheckTMHM); otherwise one, at the row's price
--   * TMMartConfirmPurchase: "<TM> <move> will be <price>." + YES / NO, the
--     money (CompareMoney), ReceiveTMHM, the thanks line
--   * the come-again line
-- Every line, row, price, tile and colour is field.gen2RomTables.polished139
-- (src/import/Gen2Parity139.lua); nothing in this file holds cartridge data.
local M = {}

local function tables(data)
  local f = data and data.field
  local P = f and f.gen2RomTables and f.gen2RomTables.polished139
  return type(P) == "table" and P or nil
end
M.tables = tables

local function polished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() == "polishedcrystal" or false
end

-- the TM / HM item a machine number names (the extractor keys them by it)
local function machineItem(data, n)
  for id, it in pairs(data.items or {}) do
    if tonumber(it.machineNumber) == n then return id, it end
  end
  return nil
end
M.machineItem = machineItem

-- Gen2MartArt138's icon seam for a TM row: the disc and the type's colours
function M.icon(data, item)
  local P = tables(data)
  local I = P and P.tmIcon
  if not I then return nil end
  local def = item and not item.cancel137 and data.items and data.items[item.value]
  local n = def and tonumber(def.machineNumber)
  return I.gfx, n and I.pal and (I.pal[n] or I.pal[tostring(n)]) or nil
end

-- Gen2PolishedMart137.draw's seam for the top-left box: CheckTMHM's
-- Owned / Unowned (nothing on CANCEL, which ClearBox leaves empty)
function M.ownership(list, item)
  local P = tables(list and list.game and list.game.data)
  local O = P and P.tmMart and P.tmMart.owned
  if not (O and item and not item.cancel137) then return nil end
  local have = (list.game.save.inventory[item.value] or 0) > 0
  return { text = have and O.yes or O.no, x = O.x, y = O.y }
end

-- `pokemart <type>, n`: true when this took the mart
function M.open(ctx, index, mtype, onQuit)
  if not polished() then return false end
  local game = ctx and ctx.game
  local P = tables(game and game.data)
  local T = P and P.tmMart
  if not (T and T.intro and T.comeAgain and tonumber(mtype) == tonumber(T.type)) then return false end
  local rows = T.rows and (T.rows[tonumber(index)] or T.rows[tostring(index)])
  if type(rows) ~= "table" or #rows == 0 then return false end
  local data, save = game.data, game.save
  local L128 = require("src.ui.Gen2RomLines128")
  local ChoiceBox = require("src.ui.ChoiceBox")
  local ListMenu = require("src.ui.ListMenu")
  local TextBox = require("src.render.TextBox")
  local Bag = require("src.inventory.Bag")
  local GV = require("src.core.GameVersion")
  local sign = GV.moneySign and GV.moneySign("\194\165") or "\194\165"
  local lines = T.lines or {}
  local items = {}
  for i, r in ipairs(rows) do
    local id, def = machineItem(data, r.machine)
    if id then
      items[#items + 1] = { value = id, slot = i, label = def.name, right = sign .. tostring(r.price), price139 = r.price }
    end
  end
  if #items == 0 then return false end
  local list
  local function say(text, after)
    game.stack:push(TextBox.new(game, text or "", after))
  end
  local function choose(item)
    local def = data.items[item.value]
    -- TMMartAskPurchaseQuantity: CheckTMHM first
    if (save.inventory[item.value] or 0) > 0 then
      list.footer = T.alreadyHave or ""
      M.last = { already = item.value }
      return
    end
    local cost = item.price139
    local moveName = def and def.machine and data.moves[def.machine.move] and data.moves[def.machine.move].name or ""
    if ctx then ctx.g2MoneyTemp = cost end
    list.footer = L128.fill(game, lines.final or "", { wStringBuffer2 = def.name, wStringBuffer1 = moveName,
      hMoneyTemp = cost }) or lines.final or ""
    game.stack:push(ChoiceBox.new(game, function(yes)
      if not yes then list.footer = "" return end
      if (save.money or 0) < cost then list.footer = lines.noMoney or "" M.last = { noMoney = item.value } return end
      if not Bag.add(save, item.value, 1, data) then list.footer = lines.packFull or "" return end
      require("src.core.Sound").play(data, "Purchase")
      save.money = save.money - cost
      list.footer = lines.thanks or ""
      M.last = { bought = item.value, cost = cost }
    end))
  end
  list = ListMenu.new(game, "BUY", items, {
    dialogue = true,
    money = function() return save.money or 0 end,
    footer = "",
    tm139 = true,
    onChoose = choose,
  })
  local finished = false
  local function bye()
    if finished then return end
    finished = true
    say(T.comeAgain, function() if onQuit then onQuit() end end)
  end
  say(T.intro, function()
    local Watch = { isOpaque = false }
    function Watch.update()
      if game.stack:top() == Watch then game.stack:pop() bye() end
    end
    function Watch.draw() end
    game.stack:push(Watch)
    game.stack:push(list)
  end)
  M.opened = { index = index, rows = #items }
  return true
end

-- an object's inline `pokemart <type>, n` (no script to run g2_mart): the
-- same per-type counters the script path opens; false leaves the shop menu
function M.openInline(game, entry, onQuit)
  if not (polished() and entry and entry.martType and entry.martIndex) then return false end
  local ctx = { game = game, save = game.save }
  if M.open(ctx, entry.martIndex, entry.martType, onQuit) then return true end
  local okP, PM = pcall(require, "src.ui.Gen2PolishedMarts131")
  if okP and PM.open(ctx, entry.martIndex, entry.martType, onQuit) then return true end
  return false
end

return M
