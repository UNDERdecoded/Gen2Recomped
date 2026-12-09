-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 131: MART TYPES 8 (BAZAAR), 10 (BLUE CARD), 12 (EXP.
-- CANDY) -- and any other type field.gen2RomTables.polishedMarts131 carries
-- (src/import/Gen2PolishedMarts131.lua).
--
-- None of them is the BUY / SELL / QUIT counter the port opened: the intro
-- line, straight into the buy list, the come-again line on the way out.
--   money   the script's Marts row at the items' own prices (Bazaar), the
--           dialog group's how-many / total / no-money / pack-full / thanks
--   points  the table's items at Blue Card points: one at a time, the total
--           line, YES, the points (save.g2BlueCard) paid
--   candy   the table's Exp. Candies at its prices, a quantity, money paid,
--           the count kept in save.g2ExpCandy131[id] (wCandyAmounts; the
--           cartridge refuses a purchase that would reach its cap, with the
--           pack-full line)
-- Nothing here holds cartridge data.
local M = {}

local L128 = require("src.ui.Gen2RomLines128")

local function spec(game, mtype)
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.polishedMarts131
  -- round 140: the Battle Tower mart (type 11) has its own reader
  local bt = require("src.ui.Gen2BTMart140").spec(game, mtype)
  if bt then return bt end
  if not T then return nil end
  return T[tonumber(mtype) or -1] or T[tostring(mtype)]
end
M.spec = spec

local function itemIdByIndex(data, n)
  for id, it in pairs(data.items or {}) do
    if tonumber(it.index) == n then return id end
  end
end

-- { id, name, price } in list order
function M.stock(game, s, index)
  local data = game.data
  local out = {}
  -- round 140: a table keyed by the script's Marts row (BTMart)
  local rows = s.rows or require("src.ui.Gen2BTMart140").rows(s, index)
  if rows then
    for _, r in ipairs(rows) do
      if s.kind == "candy" then
        local name = s.candyNames and (s.candyNames[r.index] or s.candyNames[tostring(r.index)])
        out[#out + 1] = { candy = r.index, name = name or ("#" .. r.index), price = r.price }
      else
        local id = itemIdByIndex(data, r.index)
        if id then out[#out + 1] = { id = id, name = data.items[id].name, price = r.price } end
      end
    end
  else
    local pool = data.map_scripts
    for _, id in ipairs((pool and pool.marts and pool.marts[index]) or {}) do
      local def = data.items[id]
      if def then out[#out + 1] = { id = id, name = def.name, price = tonumber(def.price) or 0 } end
    end
  end
  return out
end

local function fill(game, text, name, qty, cost)
  if type(text) ~= "string" then return nil end
  return L128.fill(game, text, {
    hMoneyTemp = cost, wStringBuffer2 = name, wItemQuantityChange = qty,
    -- (round 140) the BT mart's total names the register by address
    FFB3 = cost,
    -- (round 136) MartConfirmPurchase's GetItemName puts the name in buffer 1
    -- for the Blue Card's "<item>? / Is that right?"
    wStringBuffer1 = name,
    wItemQuantityChangeBuffer = qty, count = qty,
  }) or text
end

function M.candies(save)
  save.g2ExpCandy131 = save.g2ExpCandy131 or {}
  return save.g2ExpCandy131
end

-- `pokemart <type>, n`: true when this took the mart
function M.open(ctx, index, mtype, onQuit)
  local ok, GV = pcall(require, "src.core.GameVersion")
  if not (ok and GV.get() == "polishedcrystal") then return false end
  local game = ctx and ctx.game
  local s = spec(game, mtype)
  if not (s and s.intro and s.comeAgain) then return false end
  local lines = s.lines or {}
  local stock = M.stock(game, s, index)
  if #stock == 0 then return false end
  local Bag = require("src.inventory.Bag")
  local ChoiceBox = require("src.ui.ChoiceBox")
  local ListMenu = require("src.ui.ListMenu")
  local QuantityBox = require("src.ui.QuantityBox")
  local TextBox = require("src.render.TextBox")
  local save = game.save
  local points = s.kind == "points"
  -- round 140: Battle Points (Gen2BTMart140)
  local bp = s.kind == "bp"
  local BT = bp and require("src.ui.Gen2BTMart140") or nil
  local sign = GV.moneySign and GV.moneySign("\194\165") or "\194\165"
  local function balance()
    if bp then return BT.balance(save) end
    if points then return tonumber(save.g2BlueCard) or 0 end
    return save.money or 0
  end
  -- r132: the Blue Card's own points box and cost column (blueCardBox132)
  local P132 = points and require("src.ui.Gen2BlueCard132") or nil
  -- r136: where PrintPointCosts puts the cost (polished136.blueCard)
  local BC = points and game.data.field and game.data.field.gen2RomTables
    and game.data.field.gen2RomTables.polished136 and game.data.field.gen2RomTables.polished136.blueCard or nil
  local items = {}
  for i, st in ipairs(stock) do
    items[#items + 1] = { value = st.id or ("candy" .. st.candy), slot = i, label = st.name,
      right = bp and BT.cost(s, st.price)
        or points and ((P132 and P132.cost(game, st.price)) or (tostring(st.price) .. "P")) or (sign .. tostring(st.price)),
      rightAt = BC and BC.col and { col = BC.col, below = BC.below or 0 } or nil }
  end
  local idle = (s.quantity == "qty" and lines.howMany) or ""
  local list
  local function purchase(item, qty)
    local st = stock[item.slot]
    local cost = qty * st.price
    if ctx then ctx.g2MoneyTemp = cost end
    list.footer = fill(game, lines.final, st.name, qty, cost) or ""
    game.stack:push(ChoiceBox.new(game, function(yes)
      if not yes then list.footer = idle return end
      if balance() < cost then list.footer = lines.noMoney or "" return end
      if s.kind == "candy" then
        local jar = M.candies(save)
        local have = tonumber(jar[st.candy]) or 0
        if have + qty > (tonumber(s.candyCap) or 99) then list.footer = lines.packFull or "" return end
        jar[st.candy] = have + qty
      elseif not Bag.add(save, st.id, qty, game.data) then
        list.footer = lines.packFull or "" return
      end
      require("src.core.Sound").play(game.data, "Purchase")
      if bp then BT.spend(save, cost)
      elseif points then save.g2BlueCard = balance() - cost else save.money = save.money - cost end
      list.footer = lines.thanks or ""
    end))
  end
  list = ListMenu.new(game, "BUY", items, {
    dialogue = true,
    money = function() return balance() end,
    moneyDraw = (BT and BT.drawer(game, s)) or (P132 and P132.drawer(game, balance)) or nil,
    footer = idle,
    onChoose = function(item)
      if s.quantity ~= "qty" then purchase(item, 1) return end
      list.footer = lines.howMany or ""
      local st = stock[item.slot]
      -- round 141: the BP mart's own quantity box (Gen2BTMart141)
      game.stack:push(require("src.ui.Gen2BTMart141").mark(bp, game, QuantityBox.new(game, {
        max = bp and BT.maxQty(save, st.price) or 99, unitPrice = st.price,
        onDone = function(qty)
          if not qty then list.footer = idle return end
          purchase(item, qty)
        end,
      })))
    end,
  })
  local finished = false
  local function bye()
    if finished then return end
    finished = true
    game.stack:push(TextBox.new(game, s.comeAgain, function() if onQuit then onQuit() end end))
  end
  game.stack:push(TextBox.new(game, s.intro, function()
    local Watch = { isOpaque = false }
    function Watch.update()
      if game.stack:top() == Watch then game.stack:pop() bye() end
    end
    function Watch.draw() end
    game.stack:push(Watch)
    game.stack:push(list)
  end))
  return true
end

return M
