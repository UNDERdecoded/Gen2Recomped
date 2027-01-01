-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 150: THE REST OF BILL'S PC'S INPUT (ManageBoxes).
--
-- Round 149's core (src/ui/Gen2PolishedPC149.lua) hands its update and draw
-- here once field.gen2RomTables.polishedPC150 is imported:
--   * the cursor walks only where BillsPC_CursorPosValid lets it (the box
--     name row spans the box's columns, the party column its three rows),
--     START jumps to the box name, LEFT / RIGHT on the name change box
--     (BillsPC_ChangeBox, no save)
--   * SELECT cycles the cursor mode (menu / quick switch / item; holding a
--     mon it only toggles the first two) -- its colour and sign come along
--   * A on the box name opens the box menu (Change / Rename / Theme /
--     Release / Cancel): Change and Theme are ScrollingMenus over the
--     screen ("Pick a Box to change to." / "Please pick a theme."), the
--     theme previewed live; Release (all) asks twice and frees every mon the
--     box may lose
--   * the Item row opens the item menu the held item picks (Give / Cancel,
--     Move / Bag / Cancel, Move / Take / Read / Cancel)
--   * the checks print the cartridge's lines: a full party or box, the last
--     healthy mon, an Egg that cannot be released or hold an item, mail
--   * B asks "Continue Box operations?" (YES stays, NO leaves)
-- Every word, box and list is field.gen2RomTables.polishedPC150 /
-- polishedPC149; nothing here holds cartridge data.
-- NOT PORTED: Move (an item carried on the cursor), Read (mail), the quick
-- animations.
local Boxes = require("src.pokemon.Boxes")
local Sound = require("src.core.Sound")
local Art = require("src.ui.Gen2PolishedPCArt150")

local M = {}

local function input(self, k) return self.game.input:wasPressed(k) end
local function isEgg(mon) return require("src.pokemon.Party").isEgg(mon) end

local function line(self, key, fallback)
  local L = self.T150 and self.T150.menus and self.T150.menus.lines or {}
  return L[key] or fallback
end

local function monName(game, mon)
  local def = game.data.pokemon[mon.species]
  return mon.nickname or (def and def.name) or "?"
end

-- a line in a text box over the screen, then `after`
local function say(self, text, after)
  local TextBox = require("src.render.TextBox")
  self.game.stack:push(TextBox.new(self.game, text, after))
end
M._say = say

local function ask(self, text, fn, defaultNo)
  local TextBox = require("src.render.TextBox")
  local YN = require("src.ui.Gen2YesNo147")
  local cb = YN.box(self.game, nil)
  self.game.stack:push(TextBox.new(self.game, text, nil, { choiceBox = cb, defaultNo = defaultNo, choice = fn }))
end

local function fill(text, mon, game)
  if not text then return nil end
  local n = mon and monName(game, mon) or ""
  return (text:gsub("{RAM:[^}]*}", n))
end

-- ------------------------------------------------------------ checks
-- CheckCurPartyMonFainted's answer: no other party mon that can fight
function M.lastHealthy(self, index)
  local party = self.game.save.party
  for i, m in ipairs(party) do
    -- HP only on the cartridge, but GiveEgg / the Day-Care leave an Egg at 0 HP
    if i ~= index and (m.hp or 0) > 0 and not isEgg(m) then return false end
  end
  return true
end

local function hasMail(game, mon)
  local it = mon.item and game.data.items and game.data.items[mon.item]
  return type(it) == "table" and tostring(it.key or ""):upper():find("MAIL", 1, true) ~= nil
end

-- BillsPC_CanReleaseMon: 0 ok, 1 last healthy, 2 egg, 4 empty
function M.canRelease(self, s)
  local mon = self:monAt(s)
  if not mon then return 4 end
  if s.party and M.lastHealthy(self, s.index) then return 1 end
  if isEgg(mon) then return 2 end
  return 0
end

-- the room / healthy-mon checks BillsPC_SwapStorage makes before a mon
-- leaves one list for another; nil when it may go, else the line
function M.moveBlocked(self, fromSlot, toSlot, mon, other)
  local game = self.game
  if fromSlot.party and toSlot.box and not other then
    if M.lastHealthy(self, fromSlot.index) then return line(self, "lastMon", require("src.core.Strings")("That's your last\nhealthy Pokémon!")) end
    if #Boxes.active(game.save) >= Boxes.capacity() then return line(self, "boxFull", "The Box is full.") end
  end
  if fromSlot.party and toSlot.box and other and (other.hp or 0) <= 0 and M.lastHealthy(self, fromSlot.index) then
    return line(self, "lastMon", require("src.core.Strings")("That's your last\nhealthy Pokémon!"))
  end
  if fromSlot.box and toSlot.party and not other and #game.save.party >= 6 then
    return line(self, "partyFull", "The party is full.")
  end
  return nil
end

-- ------------------------------------------------------------ the menu roles
function M.act(self, role, s)
  local game = self.game
  local mon = self:monAt(s)
  if role == "withdraw" then
    if #game.save.party >= 6 then return say(self, line(self, "partyFull", "The party is full.")) end
    return self:act(role, s)
  elseif role == "deposit" then
    local why = M.moveBlocked(self, s, { box = true }, mon, nil)
    if why then return say(self, why) end
    local box = Boxes.active(game.save)
    table.remove(game.save.party, s.index)
    table.insert(box, mon)
    Sound.playCry(game.data, mon.species)
    self:loadPic()
    return
  elseif role == "switch" then
    self.held = { slot = s, mon = mon, box = game.save.currentBox }
    self:loadPic()
    return
  elseif role == "release" then
    local r = M.canRelease(self, s)
    if r == 1 then return say(self, line(self, "lastMon", require("src.core.Strings")("That's your last\nhealthy Pokémon!"))) end
    if r == 2 then return say(self, line(self, "cantReleaseEgg", require("src.core.Strings")("You can't release\nan Egg!"))) end
    if r ~= 0 then return end
    return ask(self, fill(line(self, "reallyRelease", require("src.core.Strings")("Really release\n{RAM:x}?")), mon, game), function(yes)
      if not yes then return end
      local l = self:listOf(s)
      if l and l[s.index] == mon then table.remove(l, s.index) end
      self:loadPic()
      local bye = line(self, "releasedOutside")
      if bye then say(self, fill(bye, mon, game)) end
    end, true)
  elseif role == "item" then
    return M.openItemMenu(self, s)
  elseif role == "give" then
    return require("src.ui.Screens").push(game, "BagMenu", { giveTo = mon })
  elseif role == "take" or role == "bag" then
    local held = mon and mon.item
    if not held then return end
    local nm = (game.data.items[held] or {}).name or tostring(held)
    local _, err = require("src.inventory.Bag").takeHeld(game.save, mon, game.data)
    if err == "full" then return say(self, line(self, "packFull", "The Bag is full...")) end
    local t = line(self, "movedToPack", require("src.core.Strings")("Moved {RAM:x}\nto Bag."))
    return say(self, (t:gsub("{RAM:[^}]*}", function() return nm end)))
  elseif role == "change" then
    return M.openList(self, "change")
  elseif role == "theme" then
    return M.openList(self, "theme")
  elseif role == "rename" then
    return M.rename(self)
  elseif role == "releaseall" then
    return M.releaseAll(self)
  elseif role == "summary" then
    return self:act(role, s)
  end
end

function M.openItemMenu(self, s)
  local game = self.game
  local mon = self:monAt(s)
  if not mon then return end
  if isEgg(mon) then return say(self, line(self, "eggItem", require("src.core.Strings")("Eggs can't hold\nitems."))) end
  local m = self.T150.menus or {}
  local h = (not mon.item or mon.item == 0) and m.none or (hasMail(game, mon) and m.mail or m.item)
  if not h then return end
  self.menu = { header = h, index = 1, slot = s }
end

function M.rename(self)
  local game = self.game
  local okN, Naming = pcall(require, "src.ui.NamingScreen")
  if not (okN and Naming and Naming.new) then return end
  local i = game.save.currentBox
  local okS, scr = pcall(Naming.new, game, {
    title = "Box name?", maxLen = 8, default = require("src.pokemon.BoxNames").name(game, i),
    onDone = function(name)
      if type(name) == "string" and name ~= "" then
        game.save.boxNames = game.save.boxNames or {}
        game.save.boxNames[i] = name
      end
    end,
  })
  if okS and scr then game.stack:push(scr) end
end

function M.releaseAll(self)
  local game = self.game
  ask(self, line(self, "reallyReleaseBox", require("src.core.Strings")("Really release all\nPokémon in this Box?")), function(yes)
    if not yes then return end
    ask(self, line(self, "cantRecall", require("src.core.Strings")("You can't recall\nreleased Pokémon.")), function(yes2)
      if not yes2 then return end
      local box = Boxes.active(game.save)
      local released, kept = 0, 0
      for i = #box, 1, -1 do
        if isEgg(box[i]) then kept = kept + 1 else table.remove(box, i) released = released + 1 end
      end
      self:loadPic()
      if released + kept == 0 then return say(self, line(self, "nothingThere", require("src.core.Strings")("There's nothing\nthere."))) end
      if released == 0 then return say(self, line(self, "nothingReleased", require("src.core.Strings")("Nothing was\nreleased."))) end
      local t = line(self, "releasedX", require("src.core.Strings")("Released\n{RAM:x} Pokémon."))
      say(self, (t:gsub("{RAM:[^}]*}", tostring(released))))
    end, true)
  end, true)
end

-- ------------------------------------------------------------ scrolling lists
function M.openList(self, kind)
  local m = self.T150.menus and self.T150.menus[kind]
  if not m then return end
  local count = kind == "theme" and (self.T150.themeCount or 1) or (m.count or Boxes.count())
  local cur = kind == "theme" and Art.themeOf(self.game, self.T150) + 1 or (tonumber(self.game.save.currentBox) or 1)
  self.list = { kind = kind, header = m, count = count, index = cur, top = math.max(1, math.min(cur, count - (m.rows or 6) + 1)) }
  if kind == "theme" then self.previewTheme = cur - 1 end
end

function M.listLabel(self, i)
  local L = self.list
  if L.kind == "theme" then
    local t = self.T150.themes[i - 1]
    return t and t.name or tostring(i)
  end
  return require("src.pokemon.BoxNames").name(self.game, i) or ("Box " .. i)
end

function M.updateList(self)
  local L = self.list
  local rows = L.header.rows or 6
  if input(self, "up") and L.index > 1 then L.index = L.index - 1
  elseif input(self, "down") and L.index < L.count then L.index = L.index + 1
  elseif input(self, "b") then
    self.list, self.previewTheme = nil, nil
    return
  elseif input(self, "a") then
    local game = self.game
    if L.kind == "theme" then
      game.save.boxThemes = game.save.boxThemes or {}
      game.save.boxThemes[tonumber(game.save.currentBox) or 1] = L.index - 1
    else
      game.save.currentBox = L.index
    end
    self.list, self.previewTheme = nil, nil
    self:loadPic()
    return
  else return end
  if L.index < L.top then L.top = L.index end
  if L.index > L.top + rows - 1 then L.top = L.index - rows + 1 end
  if L.kind == "theme" then self.previewTheme = L.index - 1 end
end

-- ------------------------------------------------------------ update
-- true when this handled the frame
function M.update(self)
  if self.list then M.updateList(self) return true end
  if self.menu then
    local m = self.menu
    local items = m.header.items
    if input(self, "up") and m.index > 1 then m.index = m.index - 1
    elseif input(self, "down") and m.index < #items then m.index = m.index + 1
    elseif input(self, "b") then self.menu = nil
    elseif input(self, "a") then
      local role = require("src.ui.Gen2PolishedPC149").ROLE[m.header.ids[m.index]]
      self.menu = nil
      if role and role ~= "cancel" then M.act(self, role, m.slot) end
    end
    return true
  end
  if input(self, "b") then
    if self.held then self.held = nil self:loadPic() return true end
    ask(self, line(self, "continue", require("src.core.Strings")("Continue Box\noperations?")), function(yes)
      if not yes then self:close() end
    end)
    return true
  end
  if input(self, "select") then
    local mode = self.cursorMode or 0
    if self.held then
      if mode ~= 2 then self.cursorMode = 1 - mode end
    else
      self.cursorMode = (mode + 1) % 3
    end
    return true
  end
  if input(self, "start") then
    self.row = 0
    if self.col < self.T.party.cols then self.col = self.T.party.cols end
    self:loadPic()
    return true
  end
  if input(self, "a") then
    local s = self:slot()
    if not s then return true end
    if s.title then
      local h = self.T.menus and self.T.menus.box
      if h then self.menu = { header = h, index = 1, slot = s } end
      return true
    end
    if self.held then
      local h = self.held
      local fromList = h.slot.party and self.game.save.party or (Boxes.ensure(self.game.save)[h.box] or {})
      local other = self:listOf(s)[s.index]
      if fromList ~= self:listOf(s) then
        local why = M.moveBlocked(self, h.slot, s, h.mon, other)
        if why then return say(self, why) or true end
      end
      self:drop(s)
      return true
    end
    local mon = self:monAt(s)
    if not mon then return true end
    local mode = self.cursorMode or 0
    if mode == 1 then M.act(self, "switch", s) return true end
    if mode == 2 then M.openItemMenu(self, s) return true end
    local h = s.party and self.T.menus.party or self.T.menus.storage
    if h then self.menu = { header = h, index = 1, slot = s } end
    return true
  end
  local r, c = self.row, self.col
  if input(self, "up") then r = r - 1
  elseif input(self, "down") then r = r + 1
  elseif input(self, "left") then
    if r == 0 then self:changeBox(-1) return true end
    c = c - 1
  elseif input(self, "right") then
    if r == 0 then self:changeBox(1) return true end
    c = c + 1
  else return true end
  local maxRow = self.T.box.rows
  local maxCol = self.T.party.cols + self.T.box.cols - 1
  if r < 0 or r > maxRow or c < 0 or c > maxCol then return true end
  if not self:slot(r, c) then return true end
  self.row, self.col = r, c
  self:loadPic()
  return true
end

-- ------------------------------------------------------------ draw
function M.draw(self)
  Art.draw(self)
  local H = require("src.ui.Gen2BillsPC148")._h
  if self.menu then
    H.drawMenu(self.menu.header, self.menu.header.items, self.menu.index)
  end
  local L = self.list
  if L then
    local Font = require("src.render.Font")
    -- the prompt in the bottom box first (PrintText), the list over it
    local prompt = line(self, L.kind == "theme" and "pickTheme" or "pickBox")
    if prompt then
      H.white(0, 12, 20, 6)
      Font.drawBox(0, 12, 20, 6)
      love.graphics.setColor(0, 0, 0, 1)
      local n = 0
      for ln in (prompt .. "\n"):gmatch("(.-)\n") do H.txt(ln, 1, 14 + n * 2) n = n + 1 end
    end
    local h = L.header
    local w, ht = h.x2 - h.x1 + 1, h.y2 - h.y1 + 1
    H.white(h.x1, h.y1, w, ht)
    Font.drawBox(h.x1, h.y1, w, ht)
    love.graphics.setColor(0, 0, 0, 1)
    local rows = h.rows or 6
    for k = 0, rows - 1 do
      local i = L.top + k
      if i > L.count then break end
      -- ScrollingMenu: a row every two lines from the box's second line
      H.txt(M.listLabel(self, i), h.x1 + 2, h.y1 + 1 + k * 2)
      if i == L.index then Font.drawCode(require("src.ui.Theme").cursor, (h.x1 + 1) * 8, (h.y1 + 1 + k * 2) * 8) end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return M
