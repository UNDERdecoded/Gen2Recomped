-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 130: THE BARGAIN SHOP (MARTTYPE 2) AND THE ROOFTOP SALE (4).
--
-- Both opened the standard BUY / SELL / QUIT counter with the Marts table's
-- row 0 (the cartridge reads its own tables for them, which the cache did
-- not carry).  Now, from field.gen2RomTables.bargain130 / rooftop130
-- (src/import/Gen2Marts130.lua), as BargainShop / RooftopSale do:
--
--   BARGAIN  intro line, straight into the buy list (the table's own
--            prices); one of each: picking an item asks "<item> costs
--            <price>. Want it?" (quantity 1), an item already bought this
--            visit gets the sold-out line; leaving after any purchase sets
--            the daily engine flag (the merchant is gone for the day); the
--            come-again line.
--   ROOFTOP  the welcome line, straight into the buy list (sale prices; the
--            second table once the Hall of Fame bit is set), quantity up to
--            99, the standard total / YES / NO; the come-again line.
-- No SELL on either.  Nothing here holds cartridge data.
local M = {}

local L128 = require("src.ui.Gen2RomLines128")

local function tables(game)
  local f = game and game.data and game.data.field
  return f and f.gen2RomTables or nil
end

function M.spec(game, mtype)
  local T = tables(game)
  if not T then return nil end
  if tonumber(mtype) == 2 then return T.bargain130 end
  if tonumber(mtype) == 4 then return T.rooftop130 end
  return nil
end

local function itemIdByIndex(data, n)
  data._g2m130Idx = data._g2m130Idx or {}
  local hit = data._g2m130Idx[n]
  if hit == nil then
    hit = false
    for id, it in pairs(data.items or {}) do
      if tonumber(it.index) == n then hit = id break end
    end
    data._g2m130Idx[n] = hit
  end
  return hit or nil
end

local function flagKey(row)
  if type(row) ~= "number" then return nil end
  return require("src.script.Gen2Flags").scriptFlag(row)
end

-- the stock this visit sells: { id, price } in the table's order
function M.stock(game, spec, mtype)
  local rows = spec.items
  if tonumber(mtype) == 4 and spec.itemsHof and spec.hofFlag then
    local key = flagKey(spec.hofFlag.row)
    if key and game.save and game.save.flags and game.save.flags[key] then rows = spec.itemsHof end
  end
  local out = {}
  for _, r in ipairs(rows or {}) do
    local id = itemIdByIndex(game.data, r.index)
    if id then out[#out + 1] = { id = id, price = r.price } end
  end
  return out
end

local function fill(game, text, name, qty, cost)
  if type(text) ~= "string" then return nil end
  return L128.fill(game, text, {
    hMoneyTemp = cost, wStringBuffer2 = name, wItemQuantityChange = qty,
    wItemQuantityChangeBuffer = qty, count = qty,
  }) or text
end

-- `pokemart 2|4, n`: true when this took the mart
function M.open(ctx, mtype, onQuit)
  local game = ctx and ctx.game
  if not game then return false end
  local spec = M.spec(game, mtype)
  if not (spec and spec.intro and spec.comeAgain and spec.lines) then return false end
  local bargain = tonumber(mtype) == 2
  local lines = spec.lines
  local stock = M.stock(game, spec, mtype)
  if #stock == 0 then return false end
  local Bag = require("src.inventory.Bag")
  local ChoiceBox = require("src.ui.ChoiceBox")
  local ListMenu = require("src.ui.ListMenu")
  local QuantityBox = require("src.ui.QuantityBox")
  local TextBox = require("src.render.TextBox")
  local Version = require("src.core.GameVersion")
  local sign = Version.moneySign and Version.moneySign("\194\165") or "\194\165"
  local sold, boughtAny = {}, false
  local items = {}
  for i, s in ipairs(stock) do
    local def = game.data.items[s.id]
    items[#items + 1] = { value = s.id, slot = i, label = def and def.name or tostring(s.id), right = sign .. tostring(s.price) }
  end
  local idle = bargain and "" or (lines.howMany or "")
  local list
  local function purchase(item, qty)
    local s = stock[item.slot]
    local def = game.data.items[s.id]
    local cost = qty * s.price
    if ctx then ctx.g2MoneyTemp = cost end
    list.footer = fill(game, lines.final, def and def.name or "", qty, cost) or ""
    game.stack:push(ChoiceBox.new(game, function(yes)
      if not yes then list.footer = idle return end
      if game.save.money < cost then list.footer = lines.noMoney or "" return end
      if not Bag.add(game.save, s.id, qty, game.data) then list.footer = lines.packFull or "" return end
      require("src.core.Sound").play(game.data, "Purchase")
      game.save.money = game.save.money - cost
      if bargain then sold[item.slot] = true end
      boughtAny = true
      list.footer = lines.thanks or ""
    end))
  end
  list = ListMenu.new(game, "BUY", items, {
    dialogue = true,
    money = function() return game.save.money end,
    footer = idle,
    onChoose = function(item)
      if bargain then
        -- BargainShopAskPurchaseQuantity: one, unless already bought
        if sold[item.slot] then list.footer = lines.soldOut or "" return end
        purchase(item, 1)
        return
      end
      list.footer = lines.howMany or ""
      local s = stock[item.slot]
      game.stack:push(QuantityBox.new(game, {
        max = 99, unitPrice = s.price,
        onDone = function(qty)
          if not qty then list.footer = idle return end
          purchase(item, qty)
        end,
      }))
    end,
  })
  local finished = false
  local function bye()
    if finished then return end
    finished = true
    -- BargainShop.skip_set: the daily flag only when something was bought
    if bargain and boughtAny and spec.dailyFlag then
      local key = flagKey(spec.dailyFlag.row)
      if key then game.save.flags = game.save.flags or {} game.save.flags[key] = true end
    end
    game.stack:push(TextBox.new(game, spec.comeAgain, function() if onQuit then onQuit() end end))
  end
  game.stack:push(TextBox.new(game, spec.intro, function()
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
