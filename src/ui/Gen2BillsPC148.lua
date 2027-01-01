-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 148: BILL'S PC AS GOLD / SILVER / CRYSTAL DRAW IT.
--
-- The port opened Red's BoxMenu (a 14x12 box, "WITHDRAW / DEPOSIT / RELEASE /
-- CHANGE BOX", text lists) on every Gen 2 cartridge.  Gold, Silver and
-- Crystal have their own storage system (engine/pokemon/bills_pc_top.asm,
-- bills_pc.asm): a full-width menu (WITHDRAW PKMN / DEPOSIT PKMN / CHANGE BOX
-- / MOVE PKMN W/O MAIL / SEE YA!) over a "What?" line; the deposit and
-- withdraw screens with the box name over a five-name list, the highlighted
-- mon's pic, level, gender and item mark on the left, the bracket cursor
-- (sprites), a one-line box at the bottom ("Choose a PKMN.", "What's up?",
-- "Stored X!", "Got X!") and a DEPOSIT|WITHDRAW / STATS / RELEASE / CANCEL
-- submenu; and _ChangeBox: CURRENT + the box name, the scrolling box list,
-- the selected box's count and a SWITCH / NAME / PRINT / QUIT submenu.
-- Every cell, string and the cursor tiles come from the ROM
-- (field.gen2RomTables.billsPC148, src/import/Gen2Parity148.lua).  MOVE PKMN
-- W/O MAIL is not ported: it opens the old box screen.
-- Nothing here holds cartridge data.
local Font = require("src.render.Font")
local Boxes = require("src.pokemon.Boxes")
local BoxNames = require("src.pokemon.BoxNames")
local Sound = require("src.core.Sound")

local M = {}
M.__index = M
M.isOpaque = true

function M.tables(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.billsPC148
  -- r149: Prism's Bill's PC, read through a label map (src/import/Gen2Parity149.lua)
  local P9 = f and f.gen2RomTables and f.gen2RomTables.prismPC149
  if type(T) ~= "table" and type(P9) == "table" then T = P9.pc end
  if type(T) ~= "table" or type(T.top) ~= "table" or type(T.list) ~= "table" then return nil end
  return T
end

-- ------------------------------------------------------------ drawing
local tileCache = setmetatable({}, { __mode = "k" })
-- a 2bpp tile as an image (colour 0 clear when `sprite`)
local function tileImage(T, bytes, sprite)
  tileCache[T] = tileCache[T] or {}
  local key = tostring(bytes) .. (sprite and "s" or "b")
  local c = tileCache[T][key]
  if c then return c end
  local d = love.image.newImageData(8, 8)
  local shade = { [0] = 1, 2 / 3, 1 / 3, 0 }
  for r = 0, 7 do
    local lo, hi = bytes[r * 2 + 1] or 0, bytes[r * 2 + 2] or 0
    for px = 0, 7 do
      local bit = 7 - px
      local v = (math.floor(lo / 2 ^ bit) % 2) + (math.floor(hi / 2 ^ bit) % 2) * 2
      local s = shade[v]
      d:setPixel(px, r, s, s, s, (sprite and v == 0) and 0 or 1)
    end
  end
  c = love.graphics.newImage(d)
  c:setFilter("nearest", "nearest")
  tileCache[T][key] = c
  return c
end

local function txt(s, x, y) Font.draw(tostring(s or ""), x * 8, y * 8) end
local function box(b) if b then Font.drawBox(b.x, b.y, b.w, b.h) end end
local function white(x, y, w, h)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", x * 8, y * 8, w * 8, h * 8)
  love.graphics.setColor(0, 0, 0, 1)
end

local function monName(game, mon)
  local def = game.data.pokemon[mon.species]
  return mon.nickname or (def and def.name) or "?"
end

local function isEgg(mon) return require("src.pokemon.Party").isEgg(mon) end

local function hasMail(game, mon)
  local it = mon.item and game.data.items and game.data.items[mon.item]
  if type(it) ~= "table" then return false end
  local k = tostring(it.key or it.id or mon.item):upper()
  return k:find("MAIL", 1, true) ~= nil or tostring(it.pocket or ""):upper() == "MAIL"
end

-- a static menu (MENU_BACKUP_TILES header): box x1,y1..x2,y2, the cursor at
-- x1+1, the strings at x1+2, one every two rows from y1+2 (bottom-anchored
-- like VerticalMenu's)
local function drawMenu(h, items, index)
  local w, ht = h.x2 - h.x1 + 1, h.y2 - h.y1 + 1
  white(h.x1, h.y1, w, ht)
  Font.drawBox(h.x1, h.y1, w, ht)
  love.graphics.setColor(0, 0, 0, 1)
  local n = #items
  local first = h.y2 - 2 * n + 1
  for i, s in ipairs(items) do txt(s, h.x1 + 2, first + (i - 1) * 2) end
  if index then Font.drawCode(require("src.ui.Theme").cursor, (h.x1 + 1) * 8, (first + (index - 1) * 2) * 8) end
end

-- ------------------------------------------------------------ the state
function M.new(game, opts)
  local T = M.tables(game)
  if not T then return nil end
  Boxes.ensure(game.save)
  local self = setmetatable({ game = game, T = T, mode = "top", topIndex = 1, what = true, opts = opts or {} }, M)
  return self
end

local function input(self, k) return self.game.input:wasPressed(k) end

-- the list the deposit / withdraw screen walks: mons, then CANCEL
function M:entries()
  local list = {}
  local src = self.mode == "deposit" and self.game.save.party or Boxes.active(self.game.save)
  for i, mon in ipairs(src or {}) do list[#list + 1] = { mon = mon, index = i } end
  list[#list + 1] = { cancel = true }
  return list, src
end

function M:selected()
  local list = self:entries()
  return list[self.scroll + self.cursor + 1]
end

function M:openList(mode)
  self.mode = mode
  self.cursor, self.scroll = 0, 0
  self.sub = nil
  self.msg = self.T.strings.ChooseaPKMN
  self.wait = 0
  self:loadPic()
end

function M:loadPic()
  self.pic = nil
  local e = self.mode ~= "top" and self.mode ~= "change" and self:selected()
  if not (e and e.mon) or isEgg(e.mon) then return end
  local Sprites = require("src.pokemon.Sprites")
  local okP, path, trueColor = pcall(Sprites.path, self.game.data, e.mon.species, "front", { mon = e.mon, kind = "summary" })
  if okP and path then
    local ok, img = pcall(love.graphics.newImage, path)
    if ok then self.pic, self.picTrue = img, trueColor end
  end
end

-- a line in the bottom box held for `frames` (DelayFrames), then `after`
function M:hold(text, frames, after, sfx)
  self.msg = text
  self.wait = frames or 50
  self.after = after
  if sfx then Sound.play(self.game.data, sfx) end
end

-- Withdraw_UpDown: the cursor walks the rows on screen, the list scrolls
-- under it at either end
function M:upDown()
  local list = self:entries()
  local shown = math.min(self.T.shown or 5, #list)
  if input(self, "up") then
    if self.cursor > 0 then self.cursor = self.cursor - 1
    elseif self.scroll > 0 then self.scroll = self.scroll - 1
    else return false end
    return true
  elseif input(self, "down") then
    if self.cursor < shown - 1 then self.cursor = self.cursor + 1
    elseif self.scroll + shown < #list then self.scroll = self.scroll + 1
    else return false end
    return true
  end
  return false
end

function M:close()
  local st = self.game.stack
  if st:top() == self then st:pop() end
  if self.opts.onClose then self.opts.onClose() end
end

-- ------------------------------------------------------------ update
function M:update(dt)
  if self.wait and self.wait > 0 then
    self.wait = self.wait - 1
    if self.wait == 0 and self.after then local f = self.after self.after = nil f() end
    return
  end
  if self.mode == "top" then return self:updateTop() end
  if self.mode == "change" then return self:updateChange() end
  return self:updateList()
end

function M:updateTop()
  local items = self.T.top.items
  if input(self, "up") and self.topIndex > 1 then self.topIndex = self.topIndex - 1
  elseif input(self, "down") and self.topIndex < #items then self.topIndex = self.topIndex + 1
  elseif input(self, "b") then self:close()
  elseif input(self, "a") then
    local i = self.topIndex
    self.what = false
    if i == 1 then self:openList("withdraw")
    elseif i == 2 then self:openList("deposit")
    elseif i == 3 then self:openChange()
    elseif i == 4 and #items >= 5 then
      -- MOVE PKMN W/O MAIL: the cartridge's mover (r149, src/ui/Gen2BillsPCMove149.lua);
      -- the old box screen only when the ROM's tables are missing
      local okM, started = pcall(require("src.ui.Gen2BillsPCMove149").start, self)
      if not (okM and started) then self.game.stack:push(require("src.ui.BoxMenu").legacy(self.game)) end
    else self:close() end
  end
end

function M:updateList()
  local T = self.T
  if self.sub then
    local s = self.sub
    if input(self, "up") and s.index > 1 then s.index = s.index - 1
    elseif input(self, "down") and s.index < #s.items then s.index = s.index + 1
    elseif input(self, "b") then self:subCancel()
    elseif input(self, "a") then self:subChoose(s.index) end
    return
  end
  if input(self, "b") then self.mode = "top" self.pic = nil return end
  if input(self, "a") then
    local e = self:selected()
    if not e then return end
    if e.cancel then self.mode = "top" self.pic = nil return end
    -- .WhatsUp: the line, then the submenu
    self.msg = T.strings.WhatsUp
    local h = self.mode == "deposit" and T.deposit or T.withdraw
    self.sub = { header = h, items = h.items, index = 1 }
    return
  end
  if self:upDown() then self:loadPic() end
end

function M:subCancel()
  self.sub = nil
  self.msg = self.T.strings.ChooseaPKMN
end

-- BillsPC_CheckMail_PreventBlackout: true when the mon may leave the party
function M:mayLeave(e)
  local T, party = self.T, self.game.save.party
  local function no(line) self.sub = nil self:hold(line, 50, function() self:subCancel() end, "Wrong") return false end
  if self.mode ~= "deposit" then return true end
  if #party < 2 then return no(T.strings.ItsYourLastPKMN) end
  local others = 0
  for i, m in ipairs(party) do if i ~= e.index and (m.hp or 0) > 0 and not isEgg(m) then others = others + 1 end end
  if others == 0 then return no(T.strings.NoMoreUsablePKMN) end
  if T.strings.RemoveMail and hasMail(self.game, e.mon) then return no(T.strings.RemoveMail) end
  return true
end

function M:subChoose(i)
  local T, game = self.T, self.game
  local e = self:selected()
  if not (e and e.mon) then return self:subCancel() end
  if i == 4 then return self:subCancel() end
  if i == 2 then
    -- STATS: the status screen, back to this list
    self.sub = nil
    local list, src = self:entries()
    require("src.ui.Screens").push(game, "SummaryMenu", e.mon, { mons = src, index = e.index })
    self.msg = T.strings.ChooseaPKMN
    return
  end
  if i == 3 then
    if not self:mayLeave(e) then return end
    if isEgg(e.mon) then
      self.sub = nil
      return self:hold(T.strings.NoReleasingEGGS, 50, function() self:subCancel() end, "Wrong")
    end
    -- "Release PKMN?" with the YES / NO where the cartridge puts it
    self.sub = nil
    self.msg = T.strings.ReleasePKMN
    local caller = self.mode == "deposit" and "BillsPCDepositFuncRelease" or "BillsPC_Withdraw"
    local YN = require("src.ui.Gen2YesNo147")
    local ChoiceBox = require("src.ui.ChoiceBox")
    local cb = YN.box(game, caller) or { tx = 14, ty = 11, tw = 6, th = 5 }
    game.stack:push(ChoiceBox.new(game, function(yes)
      if not yes then return self:subCancel() end
      local src = self.mode == "deposit" and game.save.party or Boxes.active(game.save)
      table.remove(src, e.index)
      Sound.playCry(game.data, e.mon.species)
      self.pic = nil
      self:hold(T.strings.ReleasedPKMN, 50, function()
        self.cursor, self.scroll = 0, 0
        self:openList(self.mode)
      end)
    end, { tx = cb.tx, ty = cb.ty, tw = cb.tw, th = cb.th, noSound = true }))
    return
  end
  -- DEPOSIT / WITHDRAW
  if not self:mayLeave(e) then return end
  self.sub = nil
  local name = monName(game, e.mon)
  if self.mode == "deposit" then
    local box = Boxes.active(game.save)
    if #box >= Boxes.capacity() then
      return self:hold(T.strings.BoxFull, 50, function() self.msg = T.strings.WhatsUp self:subCancel() end, "Wrong")
    end
    table.remove(game.save.party, e.index)
    table.insert(box, e.mon)
    game.stringBuffer = name
    Sound.playCry(game.data, e.mon.species)
    self.pic = nil
    self.blankInfo = true
    self:hold(tostring(T.strings.Stored or "") .. name .. "!", 50, function()
      self.blankInfo = nil
      self:openList("deposit")
    end)
  else
    if #game.save.party >= 6 then
      return self:hold(T.strings.PartyFull, 50, function() self:subCancel() end, "Wrong")
    end
    local box = Boxes.active(game.save)
    require("src.pokemon.Stats").ensure(game.data.pokemon[e.mon.species], e.mon)
    table.remove(box, e.index)
    table.insert(game.save.party, e.mon)
    game.stringBuffer = name
    Sound.playCry(game.data, e.mon.species)
    self.pic = nil
    self.blankInfo = true
    self:hold(tostring(T.strings.Got or "") .. name .. "!", 50, function()
      self.blankInfo = nil
      self:openList("withdraw")
    end)
  end
end

-- ------------------------------------------------------------ CHANGE BOX
function M:openChange()
  self.mode = "change"
  self.cIndex = math.max(1, tonumber(self.game.save.currentBox) or 1)
  self.cScroll = math.max(0, self.cIndex - (self.T.change.menu and self.T.change.menu.rows or 4))
  self.cSub = nil
  self.msg = self.T.change.strings.choose
end

function M:boxLabel(i)
  return BoxNames.name(self.game, i) or ("BOX" .. i)
end

function M:updateChange()
  local C = self.T.change
  local n = Boxes.count() + 1 -- the boxes, then CANCEL
  local rows = C.menu and C.menu.rows or 4
  if self.cSub then
    local s = self.cSub
    if input(self, "up") and s.index > 1 then s.index = s.index - 1
    elseif input(self, "down") and s.index < #s.items then s.index = s.index + 1
    elseif input(self, "b") then self.cSub = nil self.msg = C.strings.choose
    elseif input(self, "a") then
      local pick = s.index
      self.cSub = nil
      self.msg = C.strings.choose
      if pick == 1 then self:switchBox(self.cIndex)
      elseif pick == 2 then self:nameBox(self.cIndex)
      elseif pick == 3 then
        -- PRINT: the Game Boy Printer is not modelled; an empty box says so
        if #(Boxes.ensure(self.game.save)[self.cIndex] or {}) == 0 then
          self:hold(C.strings.noMon, 50, function() self.msg = C.strings.choose end, "Wrong")
        end
      end
    end
    return
  end
  if input(self, "b") then self.mode = "top" return end
  if input(self, "up") and self.cIndex > 1 then
    self.cIndex = self.cIndex - 1
    if self.cIndex <= self.cScroll then self.cScroll = self.cIndex - 1 end
  elseif input(self, "down") and self.cIndex < n then
    self.cIndex = self.cIndex + 1
    if self.cIndex > self.cScroll + rows then self.cScroll = self.cIndex - rows end
  elseif input(self, "a") then
    if self.cIndex == n then self.mode = "top" return end
    self.msg = C.strings.whatsUp
    self.cSub = { items = C.sub.items, index = 1 }
  end
end

-- SWITCH: ChangeBoxSaveGame -- the question, YES / NO, then the save lines
function M:switchBox(i)
  local game = self.game
  if i == game.save.currentBox then return end
  local TextBox = require("src.render.TextBox")
  local t = game.data.text or {}
  local q = (self.T.change and self.T.change.question) or t._ChangeBoxSaveText or t.ChangeBoxSaveText or require("src.core.Strings")("When you change a\nPOKéMON BOX, data\nwill be saved. OK?")
  local YN = require("src.ui.Gen2YesNo147")
  local cb = YN.box(game, nil)
  game.stack:push(TextBox.new(game, q, nil, {
    choiceBox = cb,
    choice = function(yes)
      if not yes then return end
      -- AskOverwriteSaveFile first (src/ui/Gen2Overwrite148.lua)
      require("src.ui.Gen2Overwrite148").check(game, function()
        game.save.currentBox = i
        local SA = require("src.ui.Gen2SaveAsk146")
        local ST = SA.tables(game)
        if ST then SA.run(game, ST, function() end)
        elseif game.writeSave then game:writeSave() end
      end, function() end)
    end,
  }))
end

function M:nameBox(i)
  local game = self.game
  local okN, Naming = pcall(require, "src.ui.NamingScreen")
  if not (okN and Naming and Naming.new) then return end
  local okS, scr = pcall(Naming.new, game, {
    title = "BOX NAME?", maxLen = 8, default = self:boxLabel(i),
    onDone = function(name)
      if type(name) == "string" and name ~= "" then
        game.save.boxNames = game.save.boxNames or {}
        game.save.boxNames[i] = name
      end
    end,
  })
  if okS and scr then game.stack:push(scr) end
end

-- ------------------------------------------------------------ draw
function M:drawMsg(b, text)
  if not b then return end
  box(b.box)
  love.graphics.setColor(0, 0, 0, 1)
  if text and b.at then txt(text, b.at.x, b.at.y) end
end

function M:draw()
  local T = self.T
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)
  love.graphics.setColor(0, 0, 0, 1)
  if self.mode == "top" then return self:drawTop() end
  if self.mode == "change" then return self:drawChange() end
  self:drawList()
  love.graphics.setColor(1, 1, 1, 1)
end

function M:drawTop()
  local T = self.T
  -- ClearPCItemScreen's two boxes, the "What?" line the first time only
  Font.drawBox(0, 12, 20, 6)
  love.graphics.setColor(0, 0, 0, 1)
  if self.what and T.top.what then txt(T.top.what, 1, 14) end
  local h = T.top
  local n = #h.items
  drawMenu({ x1 = h.x1, y1 = h.y1, x2 = h.x2, y2 = h.y1 + 2 * n + 1 }, h.items, self.topIndex)
  love.graphics.setColor(1, 1, 1, 1)
end

-- PCMonInfo: the pic in its well, species name, level, gender, item mark
-- (round 149: shared with MOVE PKMN W/O MAIL, src/ui/Gen2BillsPCMove149.lua)
local function monInfo(self, T, mon)
  local game = self.game
  local e = { mon = mon }
  local I = T.info
  if self.pic and I.pic then
    local pw, ph = self.pic:getDimensions()
    local x, y = I.pic.x * 8 + (I.pic.w * 8 - pw) / 2, I.pic.y * 8 + (I.pic.h * 8 - ph) / 2
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.pic, x, y)
    if self.picTrue then require("src.render.PaletteFX").markTrueColor(x, y, pw, ph) end
    love.graphics.setColor(0, 0, 0, 1)
  end
  if not isEgg(e.mon) then
    local def = game.data.pokemon[e.mon.species]
    if I.name then txt(def and def.name or "", I.name.x, I.name.y) end
    if I.level then
      local x = I.level.x * 8
      if (e.mon.level or 0) < 100 then require("src.render.HudTiles").statusTile(0x6E, x, I.level.y * 8) x = x + 8 end
      love.graphics.setColor(0, 0, 0, 1)
      Font.draw(tostring(e.mon.level or ""), x, I.level.y * 8)
    end
    if I.gender then
      local okG, g = pcall(require("src.pokemon.DayCare").gender, game.data, e.mon)
      if okG and (g == "male" or g == "female") then
        Font.drawCode(g == "male" and I.gender.male or I.gender.female, I.gender.x * 8, I.gender.y * 8)
      end
    end
    if I.item and e.mon.item and T.tiles then
      local code = hasMail(game, e.mon) and I.item.mail or I.item.item
      local t = T.tiles[tostring(code)]
      if t then love.graphics.setColor(1, 1, 1, 1) love.graphics.draw(tileImage(T, t), I.item.x * 8, I.item.y * 8) love.graphics.setColor(0, 0, 0, 1) end
    end
  end
end

function M:drawList()
  local T, game = self.T, self.game
  local list = self:entries()
  -- the list box, then the name box over its top row: the cartridge swaps
  -- the list's top corners for the bottom-corner tiles (RefreshTextboxes'
  -- `ld [hl], n`), so the name box's bottom edge IS the list's top edge
  box(T.list.box)
  love.graphics.setColor(0, 0, 0, 1)
  local nb = T.boxName.box
  local joined = nb and #(T.list.corners or {}) == 2 and T.list.box and nb.y + nb.h - 1 == T.list.box.y
  if joined then white(nb.x, nb.y, nb.w, nb.h) end
  box(nb)
  love.graphics.setColor(0, 0, 0, 1)
  local bn = self.mode == "deposit" and T.boxName.party or self:boxLabel(game.save.currentBox)
  if T.boxName.at then txt(bn, T.boxName.at.x, T.boxName.at.y) end
  local shown = T.shown or 5
  local f = T.list.first
  for r = 0, shown - 1 do
    local e = list[self.scroll + r + 1]
    if not e then break end
    txt(e.cancel and T.list.cancel or monName(game, e.mon), f.x, f.y + r * (T.list.step or 2))
  end
  -- the mon on the left (PCMonInfo)
  local e = list[self.scroll + self.cursor + 1]
  if e and e.mon and not self.blankInfo then monInfo(self, T, e.mon) end
  -- the bracket cursor (BillsPC_UpdateSelectionCursor's OAM, 16 px a row)
  if T.cursor and T.cursor.tiles and #list > 1 and not self.sub then
    love.graphics.setColor(1, 1, 1, 1)
    for _, o in ipairs(T.cursor.oam or {}) do
      local t = T.cursor.tiles[o.tile + 1]
      if t then
        local img = tileImage(T, t, true)
        local fx, fy = (o.attr % 64 >= 32) and -1 or 1, (o.attr % 128 >= 64) and -1 or 1
        local x, y = o.x - 8, o.y - 16 + self.cursor * 16
        love.graphics.draw(img, x + (fx < 0 and 8 or 0), y + (fy < 0 and 8 or 0), 0, fx, fy)
      end
    end
    love.graphics.setColor(0, 0, 0, 1)
  end
  self:drawMsg(T.msg, self.msg)
  if self.sub then drawMenu(self.sub.header, self.sub.items, self.sub.index) end
end

function M:drawChange()
  local T, game = self.T, self.game
  local C = T.change
  local boxes = Boxes.ensure(game.save)
  if C.title then box(C.title) love.graphics.setColor(0, 0, 0, 1) end
  if C.current then txt(C.current.text, C.current.x, C.current.y) end
  if C.name then txt(self:boxLabel(game.save.currentBox), C.name.x, C.name.y) end
  self:drawMsg(C.msg, self.msg)
  box(C.frame)
  love.graphics.setColor(0, 0, 0, 1)
  local m = C.menu or { x1 = 1, y1 = 5, rows = 4 }
  local n = Boxes.count() + 1
  local Theme = require("src.ui.Theme")
  for r = 1, m.rows do
    local i = self.cScroll + r
    if i > n then break end
    local y = m.y1 + 1 + (r - 1) * 2
    txt(i == n and (T.list.cancel or "CANCEL") or self:boxLabel(i), m.x1 + 1, y)
    if i == self.cIndex then Font.drawCode(self.cSub and Theme.cursorHollow or Theme.cursor, m.x1 * 8, y * 8) end
  end
  if self.cScroll > 0 then Font.drawCode(Theme.upArrow or 0xED, m.x2 * 8, m.y1 * 8) end
  if self.cScroll + m.rows < n then Font.drawCode(Theme.moreArrow, m.x2 * 8, m.y2 * 8) end
  -- the selected box's count (function 3)
  local K = C.count
  if K and K.box then
    box(K.box)
    love.graphics.setColor(0, 0, 0, 1)
    if self.cIndex < n then
      if K.label then txt(K.label.text, K.label.x, K.label.y) end
      if K.num then
        local s = ("%" .. tostring(K.num.digits or 2) .. "d"):format(#(boxes[self.cIndex] or {}))
        txt(s .. tostring(K.outOf or ""), K.num.x, K.num.y)
      end
    end
  end
  if self.cSub and C.sub then drawMenu(C.sub, self.cSub.items, self.cSub.index) end
  love.graphics.setColor(1, 1, 1, 1)
end

-- r149: _CGB_BillsPC's colours on the list screens (src/ui/Gen2BillsPCMove149.lua)
function M:sgbPalettes(game)
  local ok, z = pcall(require("src.ui.Gen2BillsPCMove149").pcPalettes, self, game)
  return ok and z or nil
end

-- r149: the drawing helpers MOVE PKMN W/O MAIL shares
M._h = { txt = txt, box = box, white = white, tileImage = tileImage, drawMenu = drawMenu,
  monName = monName, hasMail = hasMail, monInfo = monInfo }

return M
