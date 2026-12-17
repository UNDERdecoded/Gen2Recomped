-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 154: THE PLAYER'S PC AS THE CARTRIDGE LISTS IT, AND ITS MAIL BOX.
--
-- ROWS   PlayersPCMenuData (field.gen2RomTables.playersPC154, src/import/
--        Gen2Parity154.lua): the box from its menu_coords and the rows of
--        .WhichPC's set 0 -- the one PokemonCenterPC's `ld b, 0` picks:
--        WITHDRAW ITEM, DEPOSIT ITEM, TOSS ITEM, MAIL BOX, LOG OFF -- each
--        with the cartridge's label.  DECORATION (the bedroom set only) is
--        not modelled by the port and is never offered.
--
-- MAIL BOX  MailboxPC (mailboxPC154): an empty box says _EmptyMailboxText;
--        else the list (TopMenuHeader's box, its rows, then CANCEL) of the
--        mail sent from the party menu (save.mailbox153, src/ui/
--        Gen2MoveScreen153.lua), each row the mail's author, and the
--        submenu (SubMenuHeader / SubMenuData):
--          READ MAIL    the port keeps no message or stationery: back to the list
--          PUT IN PACK  MailMessageLostText, YES -> the item to the PACK
--                       (MailPackFullText when it has no room, else
--                       MailClearedPutAwayText), off the list
--          ATTACH MAIL  pick a party mon: an EGG -> MailEggText, one holding
--                       an item -> MailAlreadyHoldingItemText, else it holds
--                       the mail (MailMovedFromBoxText)
--          CANCEL
-- Nothing in this file holds cartridge data.
local M = {}

local function rom(game)
  local d = game and game.data
  local f = d and d.field
  return f and f.gen2RomTables or nil
end

local function usable(s)
  return type(s) == "string" and s ~= "" and not s:find("[<{]")
end

local function at(T, k)
  if type(T) ~= "table" then return nil end
  local v = T[k]
  if v == nil then v = T[tostring(k)] end
  return v
end

local function text(game, keys, buffer)
  local t = game.data.text or {}
  for _, k in ipairs(keys) do
    local v = t[k]
    if type(v) == "string" and v ~= "" and not v:find("{GEN2_TEXT", 1, true) then
      if buffer then v = v:gsub("{RAM:[%w_]+}", function() return buffer end) end
      return v
    end
  end
  return nil
end

local function say(game, s, done)
  if s then game.stack:push(require("src.render.TextBox").new(game, s, done))
  elseif done then done() end
end

local function ask(game, s, onYes, onNo)
  if not s then if onYes then onYes() end return end
  game.stack:push(require("src.render.TextBox").new(game, s, nil, { choice = function(yes)
    if yes then if onYes then onYes() end elseif onNo then onNo() end
  end }))
end

local function itemName(game, id)
  local def = game.data.items and game.data.items[id]
  return def and def.name or tostring(id)
end

-- ------------------------------------------------------------ the mail box
function M.mailbox(game)
  local T = at(rom(game), "mailboxPC154")
  local save = game.save
  save.mailbox153 = save.mailbox153 or {}
  local box = save.mailbox153
  if #box == 0 then
    say(game, text(game, { "_EmptyMailboxText", "_PlayerMailBoxMenu.EmptyMailboxText" }))
    return
  end
  local Menu = require("src.ui.Menu")
  local L = type(T) == "table" and at(T, "list") or { 8, 1, 18, 10 }
  local S = type(T) == "table" and at(T, "sub") or { 0, 0, 13, 9 }
  local labels = type(T) == "table" and at(T, "labels") or {}
  local rows = tonumber(type(T) == "table" and at(T, "rows")) or 4
  local function lab(k, fb) local v = at(labels, k) return usable(v) and v or fb end
  local list
  local function rebuild()
    local items = {}
    for i, m in ipairs(box) do
      items[#items + 1] = { label = m.author or (save.player and save.player.name) or itemName(game, m.item),
        keepOpen = true, onSelect = function() M.mailSubmenu(game, i, list, rebuild) end }
    end
    -- the scrolling menu's own CANCEL row
    -- (the label MonMenuOptionStrings gives CANCEL, monSubmenu153's last
    -- plain row: the same word in each cartridge's own case)
    local cancel
    local S153 = at(rom(game), "monSubmenu153")
    local plain = S153 and at(at(S153, "rows"), "plain")
    if type(plain) == "table" then
      for k = 1, 12 do
        local rw = at(plain, k)
        if type(rw) ~= "table" then break end
        if rw.role == "cancel" and usable(rw.label) then cancel = rw.label end
      end
    end
    items[#items + 1] = { label = cancel or "CANCEL" }
    return items
  end
  local l, t, r, b = at(L, 1), at(L, 2), at(L, 3), at(L, 4)
  list = Menu.new(game, rebuild(), { tx = l, ty = t, tw = r - l + 1, th = b - t + 1, maxVisible = rows, topRow154 = 2,
    noGrow152 = true, noSound = true })
  list.rebuild154 = function()
    list.items = rebuild()
    if list.index > #list.items then list.index = #list.items end
    if list.clampScroll then pcall(list.clampScroll, list) end
    if #box == 0 then game.stack:pop() end
  end
  list.subBox154, list.subLabels154 = S, { lab(1, "READ MAIL"), lab(2, "PUT IN PACK"), lab(3, "ATTACH MAIL"), lab(4, "CANCEL") }
  game.stack:push(list)
  return list
end

function M.mailSubmenu(game, i, list, _)
  local save = game.save
  local box = save.mailbox153 or {}
  local mail = box[i]
  if not mail then return end
  local Menu = require("src.ui.Menu")
  local Bag = require("src.inventory.Bag")
  local S = list.subBox154 or { 0, 0, 13, 9 }
  local names = list.subLabels154 or {}
  local function done() if list.rebuild154 then list.rebuild154() end end
  local function putInPack()
    ask(game, text(game, { "MailboxPC.MailMessageLostText", "MailboxPC.MessageLostText", "_MailMessageLostText", "MailMessageLostText" }), function()
      if not Bag.add(save, mail.item, 1, game.data) then
        say(game, text(game, { "MailboxPC.MailPackFullText", "MailboxPC.PackFullText", "_MailPackFullText", "MailPackFullText" }), done)
        return
      end
      table.remove(box, i)
      say(game, text(game, { "MailboxPC.MailClearedPutAwayText", "MailboxPC.PutAwayText", "_MailClearedPutAwayText", "ClearedMailPutAwayText" }), done)
    end, done)
  end
  local function attach()
    local Party = require("src.pokemon.Party")
    require("src.ui.Screens").push(game, "PartyMenu", {
      pickOnly = true,
      onCancel = function() done() end,
      onSwitch = function(mon)
        local name = mon.nickname or (game.data.pokemon[mon.species] or {}).name or "?"
        if Party.isEgg(mon) then
          say(game, text(game, { "MailboxPC.MailEggText", "MailboxPC.EggText", "_MailEggText", "MailEggText" }), done)
        elseif mon.item then
          say(game, text(game, { "MailboxPC.MailAlreadyHoldingItemText", "MailboxPC.HoldingMailText", "_MailAlreadyHoldingItemText", "MailAlreadyHoldingItemText" }), done)
        else
          mon.item = mail.item
          table.remove(box, i)
          say(game, text(game, { "MailboxPC.MailMovedFromBoxText", "MailboxPC.MailMovedText", "_MailMovedFromBoxText", "MailMovedFromBoxText" }, name), done)
        end
      end,
    })
  end
  local l, t, r, b = at(S, 1), at(S, 2), at(S, 3), at(S, 4)
  game.stack:push(Menu.new(game, {
    { label = names[1] or "READ MAIL" },
    { label = names[2] or "PUT IN PACK", onSelect = putInPack },
    { label = names[3] or "ATTACH MAIL", onSelect = attach },
    { label = names[4] or "CANCEL" },
  }, { tx = l, ty = t, tw = r - l + 1, th = b - t + 1, noGrow152 = true, noSound = true }))
end

-- ------------------------------------------------------------ the rows
local ACTIONS = { [0] = "withdraw", [1] = "deposit", [2] = "toss", [3] = "mailbox", [4] = "decoration", [5] = "turnoff", [6] = "logoff" }

-- PlayerPC.new's items + Menu opts, rebuilt from the cartridge's set 0;
-- returns nil (keep the port's rows) when the import has no table
function M.rows(game, handlers, house)
  local T = at(rom(game), "playersPC154")
  if type(T) ~= "table" then return nil end
  -- r155: the bedroom PC (PlayersHousePC) takes .WhichPC's second set --
  -- DECORATION and TURN OFF where the Pokemon Center's has LOG OFF
  local set = at(at(T, "sets"), house and 2 or 1) or at(at(T, "sets"), 1)
  local labels = at(T, "labels")
  local B = at(T, "box")
  if type(set) ~= "table" or type(labels) ~= "table" or type(B) ~= "table" then return nil end
  local items = {}
  for k = 1, 8 do
    local idx = tonumber(at(set, k))
    if not idx then break end
    local act = ACTIONS[idx]
    local label = at(labels, idx + 1)
    if not usable(label) then return nil end
    if act == "mailbox" and at(rom(game), "mailboxPC154") then
      items[#items + 1] = { label = label, keepOpen = true, onSelect = function() M.mailbox(game) end }
    elseif act == "logoff" or act == "turnoff" then
      items[#items + 1] = { label = label }
    elseif handlers[act] then
      items[#items + 1] = { label = label, keepOpen = true, onSelect = handlers[act] }
    end
  end
  if #items == 0 then return nil end
  local l, t, r, b = at(B, 1), at(B, 2), at(B, 3), at(B, 4)
  return items, { tx = l, ty = t, tw = r - l + 1, th = b - t + 1, noSound = true, noGrow152 = true, topRow154 = 2 }
end

return M
