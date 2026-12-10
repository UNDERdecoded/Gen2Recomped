-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 129: THE HERB SHOP AND THE PHARMACY SPEAK THEIR OWN LINES.
--
-- `pokemart <type>, <id>` carries a mart TYPE, and the lowering dropped it,
-- so Goldenrod's Herbal Lady and Cianwood's pharmacist opened the standard
-- BUY / SELL / QUIT counter.  OpenMartDialog (engine/items/mart.asm) does
-- something else for them: no menu, an intro line, straight into the buy
-- list, the "come again" line on the way out -- and GetMartDialogGroup
-- swaps the whole buy dialogue (how many / the total / no money / pack
-- full / thanks) for the shop's own.  Those lines carry
-- {RAM:hMoneyTemp} (the total), {RAM:wItemQuantityChange} and
-- {RAM:wStringBuffer2}, filled here from the purchase; the total is also
-- left in the script context (ctx.g2MoneyTemp), as hMoneyTemp keeps it.
--
-- Types 1 (MARTTYPE_BITTER) and 3 (MARTTYPE_PHARMACIST) on Gold / Silver /
-- Crystal.  The other types keep the standard counter: the Bargain Shop's
-- and the rooftop sale's stock and prices live in their own tables, which
-- the cache does not carry yet.  The text keys are the cartridges' labels;
-- nothing here holds cartridge data.
local M = {}

local L128 = require("src.ui.Gen2RomLines128")

M.TYPES = {
  [1] = { intro = "HerbShopLadyIntroText", howMany = "HerbalLadyHowManyText",
          final = "HerbalLadyFinalPriceText", noMoney = "HerbalLadyNoMoneyText",
          packFull = "HerbalLadyPackFullText", thanks = "HerbalLadyThanksText",
          comeAgain = "HerbalLadyComeAgainText" },
  [3] = { intro = "PharmacyIntroText", howMany = "PharmacyHowManyText",
          final = "PharmacyFinalPriceText", noMoney = "PharmacyNoMoneyText",
          packFull = "PharmacyPackFullText", thanks = "PharmacyThanksText",
          comeAgain = "PharmacyComeAgainText" },
}

local GSC = { gold = true, silver = true, crystal = true }

local function version()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() or nil
end

-- the line for `key`: the underscored label first (the one the mart prints)
function M.text(data, key)
  local T = data and data.text or {}
  local t = T["_" .. key]
  if type(t) ~= "string" then t = T[key] end
  if type(t) == "string" and t ~= "" then return t end
  return nil
end

-- this mart type's lines, when this cartridge has every one of them
function M.lines(data, mtype, ver)
  local spec = M.TYPES[tonumber(mtype) or -1]
  if not spec then return nil end
  if not GSC[ver or version() or ""] then return nil end
  local out = {}
  for role, key in pairs(spec) do
    local t = M.text(data, key)
    if not t then return nil end
    out[role] = t
  end
  return out
end

-- {RAM:hMoneyTemp} / {RAM:wItemQuantityChange} / {RAM:wStringBuffer2}
function M.fill(game, text, itemName, qty, cost)
  return L128.fill(game, text, {
    hMoneyTemp = cost, wItemQuantityChange = qty, wItemQuantityChangeBuffer = qty,
    wStringBuffer2 = itemName, count = qty,
  })
end

local function buyList(game, stock, lines, ctx, onClose)
  local Bag = require("src.inventory.Bag")
  local ChoiceBox = require("src.ui.ChoiceBox")
  local ListMenu = require("src.ui.ListMenu")
  local QuantityBox = require("src.ui.QuantityBox")
  local Version = require("src.core.GameVersion")
  local sign = Version.moneySign and Version.moneySign("\194\165") or "\194\165"
  local items = {}
  for _, id in ipairs(stock) do
    local def = game.data.items[id]
    if def then
      items[#items + 1] = { value = id, label = def.name, right = sign .. tostring(def.price or 0) }
    end
  end
  local list
  list = ListMenu.new(game, "BUY", items, {
    dialogue = true,
    money = function() return game.save.money end,
    footer = lines.howMany,
    onChoose = function(item)
      local def = game.data.items[item.value]
      local unit = math.max(0, tonumber(def and def.price) or 0)
      if game.save.money < unit then
        list.footer = lines.noMoney
        return
      end
      list.footer = lines.howMany
      local affordable = math.min(99, math.floor(game.save.money / math.max(1, unit)))
      game.stack:push(QuantityBox.new(game, {
        max = affordable,
        unitPrice = unit,
        onDone = function(qty)
          if not qty then list.footer = lines.howMany return end
          local cost = qty * unit
          if ctx then ctx.g2MoneyTemp = cost end -- hMoneyTemp holds the total
          list.footer = M.fill(game, lines.final, def.name, qty, cost) or lines.final
          game.stack:push(ChoiceBox.new(game, function(yes)
            if not yes then list.footer = lines.howMany return end
            if game.save.money < cost then list.footer = lines.noMoney return end
            if not Bag.add(game.save, item.value, qty, game.data) then
              list.footer = lines.packFull
              return
            end
            require("src.core.Sound").play(game.data, "Purchase")
            game.save.money = game.save.money - cost
            list.footer = lines.thanks
          end))
        end,
      }))
    end,
  })
  return list
end

-- the script's `pokemart` for these types: true when this took the mart
function M.open(ctx, stock, mtype, onQuit)
  local game = ctx and ctx.game
  if not game then return false end
  local lines = M.lines(game.data, mtype)
  if not lines then return false end
  -- RUN MODES: MART ITEMS, as ShopMenu.new applies it
  local okR, RunHooks = pcall(require, "src.runmodes.RunHooks")
  if okR and RunHooks and RunHooks.martStock then stock = RunHooks.martStock(game, stock) end
  local TextBox = require("src.render.TextBox")
  local finished = false
  local function bye()
    if finished then return end
    finished = true
    game.stack:push(TextBox.new(game, lines.comeAgain, function()
      if onQuit then onQuit() end
    end))
  end
  game.stack:push(TextBox.new(game, lines.intro, function()
    local list = buyList(game, stock, lines, ctx)
    -- the list leaves the stack on B; watch for it from a thin state below
    local Watch = { isOpaque = false }
    function Watch.update()
      if game.stack:top() == Watch then
        game.stack:pop()
        bye()
      end
    end
    function Watch.draw() end
    game.stack:push(Watch)
    game.stack:push(list)
  end))
  return true
end

return M
