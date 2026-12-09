-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM, ROUND 143: THE BATTLE ARCADE PRIZE EXCHANGE (`pokemart 6`).
--
-- The port opened it as the BUY / SELL / QUIT counter over the script's Marts
-- row at money prices.  On the cartridge, OpenMartDialog's type 6 is
-- BattleArcadeExchangeCorner: GetMart ignores the row and reads
-- BattleArcadePrizesAndCosts (item / price-in-tickets pairs), the intro line
-- goes straight into the buy list (MenuHeader_ArcadeBuy, the cost column
-- printed with TicketsString, the ticket balance top right --
-- PlaceArcadeTicketsTopRight), BattleArcadeMart_CheckArcadeTickets decides:
-- a price of 0 is the fixed cost it loads and buys one; any other price
-- divides the tickets into the most you can take (a quantity), then the
-- type's dialog group: the total, Yes / No, "not enough tickets", "no room",
-- the once-only prize's "already bought", "here you go"; the tickets
-- (wBattleArcadeTickets, three bytes) come off, and the come-again line on
-- the way out.  The tickets are the arcade's own WRAM bytes kept on
-- save.prismArcade141 (Gen2PrismArcade141).  Everything read is
-- field.gen2RomTables.prismArcadeMart143 (src/import/Gen2Parity143.lua).
-- Nothing here holds cartridge data.
local M = {}

local L128 = require("src.ui.Gen2RomLines128")

function M.spec(game, mtype)
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.prismArcadeMart143
  if type(T) ~= "table" or tonumber(mtype) ~= tonumber(T.type) then return nil end
  return T
end

local function arcade(game)
  local A = require("src.script.Gen2PrismArcade141")
  local T, s = A.tables(game), A.state(game.save)
  local at = T and T.ram and T.ram.wBattleArcadeTickets
  return s, at
end

function M.balance(game)
  local s, at = arcade(game)
  if not (s and at) then return 0 end
  local v = 0
  for i = 0, 2 do v = v * 256 + (tonumber(s.ram[at + i]) or 0) end
  return v
end

function M.setBalance(game, v)
  local s, at = arcade(game)
  if not (s and at) then return end
  v = math.max(0, math.min(0xFFFFFF, math.floor(v)))
  s.ram[at], s.ram[at + 1], s.ram[at + 2] = math.floor(v / 65536) % 256, math.floor(v / 256) % 256, v % 256
end

local function itemIdByIndex(data, n)
  for id, it in pairs(data.items or {}) do
    if tonumber(it.index) == n then return id end
  end
end

function M.stock(game, T)
  local out = {}
  for _, r in ipairs(T.rows or {}) do
    local id = itemIdByIndex(game.data, r.index)
    if id then
      local price = tonumber(r.price) or 0
      out[#out + 1] = { id = id, index = r.index, name = game.data.items[id].name, price = price,
                        cost = price == 0 and (tonumber(T.zeroPrice) or 0) or price, single = price == 0 }
    end
  end
  return out
end

-- the once-only prize: its flag bit, kept with the arcade's own bytes
local function onceFlag(game, T)
  local s = arcade(game)
  local o = T.once
  if not (s and o and o.flag) then return nil end
  return s, o.flag, 2 ^ (tonumber(o.bit) or 0)
end

function M.boughtOnce(game, T, st)
  if not (T.once and st.index == T.once.item) then return false end
  local s, a, b = onceFlag(game, T)
  return s and (math.floor((tonumber(s.ram[a]) or 0) / b) % 2 == 1) or false
end

local function markOnce(game, T, st)
  if not (T.once and st.index == T.once.item) then return end
  local s, a, b = onceFlag(game, T)
  if s and math.floor((tonumber(s.ram[a]) or 0) / b) % 2 == 0 then s.ram[a] = (tonumber(s.ram[a]) or 0) + b end
end

local function fill(game, text, name, qty, cost)
  if type(text) ~= "string" then return nil end
  return L128.fill(game, text, {
    hMoneyTemp = cost, hMoney = cost, FFC3 = cost, wStringBuffer2 = name, wStringBuffer1 = name,
    wItemQuantityChange = qty, wItemQuantityChangeBuffer = qty, count = qty,
  }) or text
end

-- the balance box (PlaceArcadeTicketsTopRight)
function M.drawer(game, T)
  local B = T.box
  if not (B and B.x1 and B.y1) then return nil end
  return function()
    local Font = require("src.render.Font")
    Font.drawBox(B.x1, B.y1, B.x2 - B.x1 + 1, B.y2 - B.y1 + 1)
    love.graphics.setColor(0, 0, 0, 1)
    -- the label goes on the frame's top row (`inc hl` past the corner, then
    -- PlaceText), the number one row down
    -- (the label's tiles replace the frame's there, so the frame is blanked under it)
    if T.boxLabel then
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.rectangle("fill", (B.x1 + 1) * 8, B.y1 * 8, Font.width(T.boxLabel), 8)
      love.graphics.setColor(0, 0, 0, 1)
      Font.draw(T.boxLabel, (B.x1 + 1) * 8, B.y1 * 8)
    end
    local at = T.numberAt or { col = B.x1 + 1, row = B.y1 + 1 }
    local num = tostring(M.balance(game))
    local right = (at.col + (tonumber(T.digits) or 6)) * 8
    Font.draw(num, right - Font.width(num), at.row * 8)
  end
end

-- `pokemart 6, n` on Prism: true when this took the mart
function M.open(ctx, index, mtype, onQuit)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.get() == "prism") then return false end
  local game = ctx and ctx.game
  local T = M.spec(game, mtype)
  if not (T and T.intro) then return false end
  local stock = M.stock(game, T)
  if #stock == 0 then return false end
  local lines = T.lines or {}
  local Bag = require("src.inventory.Bag")
  local ChoiceBox = require("src.ui.ChoiceBox")
  local ListMenu = require("src.ui.ListMenu")
  local QuantityBox = require("src.ui.QuantityBox")
  local TextBox = require("src.render.TextBox")
  local save = game.save
  local suffix = T.suffix or ""
  local items = {}
  for i, st in ipairs(stock) do
    -- the cost on the row under the name, flush right (the buy menu's
    -- PrintNonMoneyBCDPrice + TicketsString)
    local right = tostring(st.cost) .. suffix
    local cols = math.ceil(require("src.render.Font").width(right) / 8)
    items[#items + 1] = { value = st.id, slot = i, label = st.name, right = right,
                          rightAt = { col = math.max(0, 20 - cols), below = 1 } }
  end
  local idle = ""
  local list
  local function purchase(st, qty)
    local cost = qty * st.cost
    if ctx then ctx.g2MoneyTemp = cost end
    list.footer = fill(game, lines.final, st.name, qty, cost) or ""
    game.stack:push(ChoiceBox.new(game, function(yes)
      if not yes then list.footer = idle return end
      if M.boughtOnce(game, T, st) then list.footer = lines.alreadyBought or "" return end
      if M.balance(game) < cost then list.footer = lines.noMoney or "" return end
      if not Bag.add(save, st.id, qty, game.data) then list.footer = lines.packFull or "" return end
      markOnce(game, T, st)
      require("src.core.Sound").play(game.data, "Purchase")
      M.setBalance(game, M.balance(game) - cost)
      list.footer = fill(game, lines.thanks, st.name, qty, cost) or ""
      pcall(function() require("src.core.Logger").info(("arcademart143: bought %d %s for %d tickets, %d left")
        :format(qty, tostring(st.id), cost, M.balance(game))) end)
    end))
  end
  list = ListMenu.new(game, "BUY", items, {
    dialogue = true,
    money = function() return M.balance(game) end,
    moneyDraw = M.drawer(game, T),
    footer = idle,
    onChoose = function(item)
      local st = stock[item.slot]
      -- BattleArcadeMart_CheckArcadeTickets / BattleTower_Arcade_GetMaxStackSize
      local most = st.cost > 0 and math.floor(M.balance(game) / st.cost) or 0
      if most < 1 then list.footer = lines.noMoney or "" return end
      if st.single then purchase(st, 1) return end
      list.footer = fill(game, lines.howMany, st.name, 1, st.cost) or ""
      local qbox = QuantityBox.new(game, {
        max = math.min(99, most),
        -- r144: SelectQuantityToBuy_CustomPrice: BuyItem's box with the total
        unitPrice = st.cost,
        onDone = function(qty)
          if not qty then list.footer = idle return end
          purchase(st, qty)
        end,
      })
      local P144 = game.data.field.gen2RomTables and game.data.field.gen2RomTables.prismMart144
      if type(P144) == "table" and P144.signless then qbox.signless144 = true end
      game.stack:push(qbox)
    end,
  })
  local finished = false
  local function bye()
    if finished then return end
    finished = true
    if T.comeAgain then
      game.stack:push(TextBox.new(game, T.comeAgain, function() if onQuit then onQuit() end end))
    elseif onQuit then onQuit() end
  end
  game.stack:push(TextBox.new(game, T.intro, function()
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

-- an object whose own command is `pokemart 6, n` (OverworldController's
-- inline-mart branch)
function M.openInline(game, entry, onQuit)
  if not (entry and entry.martType) then return false end
  return M.open({ game = game, save = game.save }, entry.martIndex, entry.martType, onQuit)
end

return M
