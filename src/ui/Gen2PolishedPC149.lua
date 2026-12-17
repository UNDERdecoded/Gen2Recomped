-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 149: POLISHED CRYSTAL'S BILL'S PC (THE CORE OF IT).
--
-- Polished Crystal threw out Gen 2's list PC for its own storage system
-- (engine/pc/bills_pc.asm): one screen with the current box as a 4 x 5 grid
-- of mon icons, the party as a 2 x 3 column beside it, the cursor mon's pic,
-- name and level at the top, the box name between arrows (LEFT / RIGHT on
-- the name walk the boxes) and a menu per mon -- Withdraw or Deposit /
-- Summary / Switch / Item / Release / Cancel.  The port opened Red's box
-- screen.  This draws that screen from the ROM's own cells and runs its
-- core: the cursor over both grids and the name, Withdraw, Deposit, Switch
-- (pick a mon up, drop it on a free slot or swap it with another), Summary,
-- Release (YES / NO) and Cancel.  The cursor walks rows 0-5 and columns
-- 0-5 the way wBillsPC_CursorPos does (row 0 = the box name; columns 0-1
-- the party, which starts on row 3; columns 2-5 the box).  Every cell, menu,
-- word and the first cursor spot are field.gen2RomTables.polishedPC149
-- (src/import/Gen2Parity149.lua).
-- NOT PORTED (drawn by the port, or missing): the UI tiles and themes (the
-- frames use the port's border, the party header art is left out), the
-- cursor sprite (a frame round the slot), the Item / box menus, the quick
-- animations and the messages it prints.
-- Nothing here holds cartridge data.
local Font = require("src.render.Font")
local Boxes = require("src.pokemon.Boxes")
local BoxNames = require("src.pokemon.BoxNames")
local Sound = require("src.core.Sound")

local M = {}
M.__index = M
M.isOpaque = true

-- BillsPC_MenuJumptable's order (pret): what each menu string id does
M.ROLE = { [0] = "cancel", "withdraw", "deposit", "summary", "switch", "item", "release" }
-- round 150: the box menu's and the item menus' rows (the same jumptable)
M.ROLE[7], M.ROLE[8], M.ROLE[9], M.ROLE[10] = "change", "rename", "theme", "releaseall"
M.ROLE[11], M.ROLE[12], M.ROLE[13], M.ROLE[14], M.ROLE[15] = "take", "read", "moveitem", "bag", "give"

function M.tables(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.polishedPC149
  if type(T) ~= "table" or type(T.box) ~= "table" or type(T.party) ~= "table" then return nil end
  return T
end

function M.new(game)
  local T = M.tables(game)
  if not T then return nil end
  Boxes.ensure(game.save)
  local s = tonumber(T.start) or 0x12
  local self = setmetatable({ game = game, T = T, row = math.floor(s / 16), col = s % 16 }, M)
  -- round 150: the screen's own art and its cursor modes (Gen2PolishedPC150)
  self.T150 = require("src.ui.Gen2PolishedPCArt150").tables(game)
  self.frames, self.cursorMode = 0, 0
  self:loadPic()
  return self
end

local function input(self, k) return self.game.input:wasPressed(k) end

-- the slot under (row, col): { list =, index = } or { title = true } or nil
function M:slot(row, col)
  row, col = row or self.row, col or self.col
  -- round 150: the box name row only spans the box's columns (BillsPC_CursorPosValid)
  if row == 0 and self.T150 and col < self.T.party.cols then return nil end
  if row == 0 then return { title = true } end
  local T = self.T
  local pc, bc = T.party.cols, T.box.cols
  if col >= pc then
    local i = (row - 1) * bc + (col - pc) + 1
    if row >= 1 and row <= T.box.rows and col < pc + bc then return { box = true, index = i } end
    return nil
  end
  -- the party column starts where its grid does (below the header)
  local first = 1 + (T.party.y - T.box.y) / 2
  local r = row - first
  if r < 0 or r >= T.party.rows then return nil end
  return { party = true, index = r * pc + col + 1 }
end

function M:listOf(s)
  if not s then return nil end
  if s.party then return self.game.save.party end
  if s.box then return Boxes.active(self.game.save) end
  return nil
end

function M:monAt(s)
  local l = self:listOf(s)
  return l and s and l[s.index] or nil
end

function M:loadPic()
  self.pic = nil
  local mon = self:monAt(self:slot())
  self.cur = mon
  if not mon or require("src.pokemon.Party").isEgg(mon) then return end
  local Sprites = require("src.pokemon.Sprites")
  local okP, path, trueColor = pcall(Sprites.path, self.game.data, mon.species, "front", { mon = mon, kind = "summary" })
  if okP and path then
    local ok, img = pcall(love.graphics.newImage, path)
    if ok then self.pic, self.picTrue = img, trueColor end
  end
end

function M:close()
  local st = self.game.stack
  if st:top() == self then st:pop() end
end

-- ------------------------------------------------------------ update
function M:update(dt)
  self.frames = (self.frames or 0) + 1
  if self.T150 then
    local X = require("src.ui.Gen2PolishedPC150")
    if X.update(self) then return end
  end
  if self.menu then return self:updateMenu() end
  if input(self, "b") then
    if self.held then self.held = nil return end
    return self:close()
  end
  if input(self, "a") then return self:pressA() end
  local r, c = self.row, self.col
  if input(self, "up") then r = r - 1
  elseif input(self, "down") then r = r + 1
  elseif input(self, "left") then
    if r == 0 then return self:changeBox(-1) end
    c = c - 1
  elseif input(self, "right") then
    if r == 0 then return self:changeBox(1) end
    c = c + 1
  else return end
  local maxRow = self.T.box.rows
  local maxCol = self.T.party.cols + self.T.box.cols - 1
  if r < 0 or r > maxRow or c < 0 or c > maxCol then return end
  -- no slot there (above the party column): the cursor stays
  if r > 0 and not self:slot(r, c) then return end
  self.row, self.col = r, c
  self:loadPic()
end

function M:changeBox(d)
  local n = Boxes.count()
  local s = self.game.save
  s.currentBox = ((tonumber(s.currentBox) or 1) - 1 + d) % n + 1
  self:loadPic()
end

function M:pressA()
  local s = self:slot()
  if not s or s.title then return end
  if self.held then return self:drop(s) end
  local mon = self:monAt(s)
  if not mon then return end
  local m = s.party and self.T.menus.party or self.T.menus.storage
  if not m then return end
  self.menu = { header = m, index = 1, slot = s }
end

function M:updateMenu()
  local m = self.menu
  local items = m.header.items
  if input(self, "up") and m.index > 1 then m.index = m.index - 1
  elseif input(self, "down") and m.index < #items then m.index = m.index + 1
  elseif input(self, "b") then self.menu = nil
  elseif input(self, "a") then
    local role = M.ROLE[m.header.ids[m.index]]
    self.menu = nil
    self:act(role, m.slot)
  end
end

local function wrong(self) Sound.play(self.game.data, "Wrong") end

function M:act(role, s)
  local game = self.game
  local mon = self:monAt(s)
  if not mon then return end
  local party = game.save.party
  if role == "withdraw" then
    if #party >= 6 then return wrong(self) end
    local box = Boxes.active(game.save)
    require("src.pokemon.Stats").ensure(game.data.pokemon[mon.species], mon)
    table.remove(box, s.index)
    table.insert(party, mon)
    Sound.playCry(game.data, mon.species)
  elseif role == "deposit" then
    if not self:mayLeave(s.index) then return wrong(self) end
    local box = Boxes.active(game.save)
    if #box >= Boxes.capacity() then return wrong(self) end
    table.remove(party, s.index)
    table.insert(box, mon)
    Sound.playCry(game.data, mon.species)
  elseif role == "summary" then
    require("src.ui.Screens").push(game, "SummaryMenu", mon, { mons = self:listOf(s), index = s.index })
  elseif role == "switch" then
    self.held = { slot = s, mon = mon, box = game.save.currentBox }
  elseif role == "release" then
    if s.party and not self:mayLeave(s.index) then return wrong(self) end
    local ChoiceBox = require("src.ui.ChoiceBox")
    local YN = require("src.ui.Gen2YesNo147")
    local cb = YN.box(game, nil) or { tx = 14, ty = 7, tw = 6, th = 5 }
    game.stack:push(ChoiceBox.new(game, function(yes)
      if not yes then return end
      local l = self:listOf(s)
      if l and l[s.index] == mon then table.remove(l, s.index) Sound.playCry(game.data, mon.species) end
      self:loadPic()
    end, { tx = cb.tx, ty = cb.ty, tw = cb.tw, th = cb.th, defaultNo = true }))
    return
  end
  self:loadPic()
end

-- the party keeps one mon that can fight
function M:mayLeave(index)
  local party = self.game.save.party
  if #party < 2 then return false end
  for i, m in ipairs(party) do
    if i ~= index and (m.hp or 0) > 0 and not require("src.pokemon.Party").isEgg(m) then return true end
  end
  return false
end

-- Switch: drop the held mon on a free slot, or swap it with the one there
function M:drop(s)
  local game, h = self.game, self.held
  local fromList = h.slot.party and game.save.party or (Boxes.ensure(game.save)[h.box] or {})
  local toList = self:listOf(s)
  if fromList[h.slot.index] ~= h.mon then self.held = nil return end
  local other = toList[s.index]
  if other == h.mon then self.held = nil return end
  if fromList ~= toList then
    -- the party may not lose its last fighter to a box
    if h.slot.party and not other and not self:mayLeave(h.slot.index) then return wrong(self) end
    if s.party and not other and #toList >= 6 then return wrong(self) end
    if s.box and not other and #toList >= Boxes.capacity() then return wrong(self) end
  end
  if other then
    fromList[h.slot.index], toList[s.index] = other, h.mon
  else
    table.remove(fromList, h.slot.index)
    table.insert(toList, math.min(s.index, #toList + 1), h.mon)
  end
  if s.party then require("src.pokemon.Stats").ensure(game.data.pokemon[h.mon.species], h.mon) end
  self.held = nil
  self:loadPic()
end

-- ------------------------------------------------------------ draw
function M:sgbPalettes(game)
  local FX = require("src.render.PaletteFX")
  -- round 150: the cartridge's colours throughout (marked true colour)
  if self.T150 then return { FX.whole({ { 255, 255, 255 }, { 170, 170, 170 }, { 85, 85, 85 }, { 0, 0, 0 } }) } end
  local out = { FX.whole({ { 255, 255, 255 }, { 170, 170, 170 }, { 85, 85, 85 }, { 0, 0, 0 } }) }
  local I = self.T.info
  if self.cur and I and I.pic and not require("src.pokemon.Party").isEgg(self.cur) then
    local pal = FX.monPal(game.data, self.cur.species, nil, require("src.pokemon.Pokemon").isShiny(self.cur), self.cur)
    if pal then out[#out + 1] = FX.zone(pal, I.pic.x, I.pic.y, I.pic.x + I.pic.w - 1, I.pic.y + I.pic.h - 1) end
  end
  return out
end

local function txt(s, x, y) Font.draw(tostring(s or ""), x * 8, y * 8) end

function M:cellOf(s)
  local T = self.T
  -- round 150: `.WriteIconTilemap` puts a slot every `step` cells (3)
  local step = self.T150 and tonumber(self.T150.step) or 2
  if s.party then
    local i = s.index - 1
    return T.party.x + (i % T.party.cols) * step, T.party.y + math.floor(i / T.party.cols) * 2
  end
  local i = s.index - 1
  return T.box.x + (i % T.box.cols) * step, T.box.y + math.floor(i / T.box.cols) * 2
end

function M:draw()
  if self.T150 then return require("src.ui.Gen2PolishedPC150").draw(self) end
  local T, game = self.T, self.game
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)
  love.graphics.setColor(0, 0, 0, 1)
  for _, f in ipairs(T.frames) do Font.drawBox(f.x, f.y, f.w, f.h) love.graphics.setColor(0, 0, 0, 1) end
  for _, r in ipairs(T.rows or {}) do
    love.graphics.rectangle("fill", r.x * 8 + 2, r.y * 8 + 3, r.w * 8 - 4, 2)
  end
  -- the box name, centred, and the arrows while the cursor is on it
  local B = T.boxName
  if B then
    local name = BoxNames.name(game, game.save.currentBox) or ("Box " .. tostring(game.save.currentBox))
    local half = math.floor((#Font.split(name) + 1) / 2)
    txt(name, B.x + math.max(0, math.floor(B.w / 2) + 1 - half), B.y)
  end
  if self.row == 0 then
    for _, a in ipairs(T.arrows or {}) do Font.drawCode(a.code, a.x * 8, a.y * 8) end
  end
  -- the icons
  local drawIcon = require("src.ui.PartyMenu")._drawIcon
  love.graphics.setColor(1, 1, 1, 1)
  for i, mon in ipairs(game.save.party or {}) do
    if not (self.held and self.held.mon == mon) then
      local x, y = self:cellOf({ party = true, index = i })
      pcall(drawIcon, game, mon, x * 8, y * 8, false, 0)
    end
  end
  for i, mon in ipairs(Boxes.active(game.save) or {}) do
    if i > T.box.rows * T.box.cols then break end
    if not (self.held and self.held.mon == mon) then
      local x, y = self:cellOf({ box = true, index = i })
      pcall(drawIcon, game, mon, x * 8, y * 8, false, 0)
    end
  end
  love.graphics.setColor(0, 0, 0, 1)
  -- the cursor mon
  local I, mon = T.info or {}, self.cur
  if mon then
    if self.pic and I.pic then
      local pw, ph = self.pic:getDimensions()
      local x, y = I.pic.x * 8 + (I.pic.w * 8 - pw) / 2, I.pic.y * 8 + (I.pic.h * 8 - ph) / 2
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(self.pic, x, y)
      if self.picTrue then require("src.render.PaletteFX").markTrueColor(x, y, pw, ph) end
      love.graphics.setColor(0, 0, 0, 1)
    end
    local def = game.data.pokemon[mon.species]
    if I.nick then txt(mon.nickname or (def and def.name), I.nick.x, I.nick.y) end
    if I.species and def then txt("/" .. tostring(def.name), I.species.x, I.species.y) end
    if I.level and not require("src.pokemon.Party").isEgg(mon) then
      require("src.render.HudTiles").statusTile(0x6E, I.level.x * 8, I.level.y * 8)
      love.graphics.setColor(0, 0, 0, 1)
      Font.draw(tostring(mon.level or ""), I.level.x * 8 + 8, I.level.y * 8)
    end
  end
  -- the cursor (a frame round the slot; the held mon rides above it)
  local s = self:slot()
  if s and not s.title then
    local x, y = self:cellOf(s)
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", x * 8 - 0.5, y * 8 - 0.5, 17, 17)
    if self.held then
      love.graphics.setColor(1, 1, 1, 1)
      pcall(drawIcon, game, self.held.mon, x * 8, y * 8 - 8, true, 0)
      love.graphics.setColor(0, 0, 0, 1)
    end
  end
  if self.menu then
    local H = require("src.ui.Gen2BillsPC148")._h
    H.drawMenu(self.menu.header, self.menu.header.items, self.menu.index)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return M
