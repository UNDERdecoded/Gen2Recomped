-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 149: MOVE PKMN W/O MAIL, AND THE PC'S COLOURS.
--
-- Round 148 drew Gold / Silver / Crystal's Bill's PC from the ROM but sent
-- MOVE PKMN W/O MAIL to Red's box screen, and drew every pic in grey.  The
-- cartridge's mover (engine/pokemon/bills_pc.asm, BillsPC_MovePKMNMenu ->
-- _MovePKMNWithoutMail):
--   * a party mon holding MAIL stops it ("There is a POKeMON holding MAIL.")
--   * "Each time you move a POKeMON, data will be saved. OK?" -- YES / NO,
--     AskOverwriteSaveFile, then the save lines
--   * the deposit screen's layout over the loaded box (the current box
--     first), the box name between two arrows; LEFT / RIGHT walk the party
--     and every box (wrapping), UP / DOWN the list; A opens MOVE / STATS /
--     CANCEL under "What's up?"
--   * MOVE (BillsPC_CheckMail_PreventBlackout first) asks "Move to where?"
--     and swaps the bracket for the insert line, which walks the same way
--     (between the names, CANCEL being "the end"); A checks the room
--     ("There's no room!" + the error sound for 50 frames), prints "Saving...
--     Leave ON!" for 20 frames, takes the mon out and puts it in before the
--     line -- one slot higher when it came from above it in the same list --
--     and saves; B puts the cursor back where the move started
-- The colours are _CGB_BillsPC's: the screen in the predef palette it asks
-- GetPredefPal for, the 7x7 pic well in the mon's own palette while its
-- submenu is up and in the orange palette (wCurPartySpecies = $FF) the rest
-- of the time.  Every cell, string, tile and number comes from the ROM
-- (field.gen2RomTables.billsPC148 / billsPC149, src/import/Gen2Parity148.lua
-- and Gen2Parity149.lua).  Nothing here holds cartridge data.
local Font = require("src.render.Font")
local Boxes = require("src.pokemon.Boxes")
local BoxNames = require("src.pokemon.BoxNames")
local Sound = require("src.core.Sound")

local M = {}
M.__index = M
M.isOpaque = true

function M.tables(game)
  local f = game and game.data and game.data.field
  local R = f and f.gen2RomTables
  -- Gold / Silver / Crystal, or Prism's view of the same engine
  local T = R and (R.billsPC149 or R.prismPC149)
  return type(T) == "table" and T or nil
end

local function base() return require("src.ui.Gen2BillsPC148") end
local function h() return base()._h end

-- ------------------------------------------------------------ palettes
-- the zones for a Bill's PC screen: `pc` is the 148 state or this one;
-- `wellMon` the mon whose palette the pic well wears (nil = orange)
function M.zones(game, wellMon)
  local T = M.tables(game)
  local P = T and T.pal
  if not (P and P.screen and P.well) then return nil end
  local FX = require("src.render.PaletteFX")
  local out = { FX.whole(P.screen) }
  local w = P.well
  local pal
  if wellMon then
    pal = FX.monPal(game.data, wellMon.species, nil, require("src.pokemon.Pokemon").isShiny(wellMon), wellMon)
  else
    pal = P.empty
  end
  if pal then out[#out + 1] = FX.zone(pal, w.x1, w.y1, w.x2, w.y2) end
  return out
end

-- what the states under `self` would colour the screen with
local function below(self, game)
  local st = game.stack.states or {}
  local seen = false
  for i = #st, 1, -1 do
    local s = st[i]
    if seen and s.sgbPalettes then return s:sgbPalettes(game) end
    if s == self then seen = true end
  end
  return nil
end
M._below = below

-- Gen2BillsPC148:sgbPalettes: the list screens wear _CGB_BillsPC's colours
function M.pcPalettes(pc, game)
  if pc.mode == "withdraw" or pc.mode == "deposit" then
    local e = pc.sub and pc:selected() or nil
    local z = M.zones(game, e and e.mon and not require("src.pokemon.Party").isEgg(e.mon) and e.mon or nil)
    if z then return z end
  end
  return below(pc, game)
end

-- ------------------------------------------------------------ entry
-- BillsPC_MovePKMNMenu: the mail check, the save question, the mover
function M.start(pc)
  local game = pc.game
  local T, T8 = M.tables(game), pc.T
  if not (T and T.move and T.move.sub and T8) then return false end
  local TextBox = require("src.render.TextBox")
  local text = game.data.text or {}
  -- IsAnyMonHoldingMail (Prism has no MAIL and no check)
  local hm = base()._h.hasMail
  for _, m in ipairs(T.move.mailCheck ~= false and game.save.party or {}) do
    if hm(game, m) then
      game.stack:push(TextBox.new(game, text._PCMonHoldingMailText or text.PCMonHoldingMailText
        or require("src.core.Strings")("There is a POKéMON\nholding MAIL.\fPlease remove the\nMAIL.")))
      return true
    end
  end
  -- StartMoveMonWOMail_SaveGame
  local q = T.move.question or text._MoveMonWOMailSaveText or text.MoveMonWOMailSaveText
    or require("src.core.Strings")("Each time you move\na POKéMON, data\vwill be saved. OK?")
  local YN = require("src.ui.Gen2YesNo147")
  game.stack:push(TextBox.new(game, q, nil, {
    choiceBox = YN.box(game, nil),
    choice = function(yes)
      if not yes then return end
      require("src.ui.Gen2Overwrite148").check(game, function()
        local SA = require("src.ui.Gen2SaveAsk146")
        local ST = SA.tables(game)
        local function open() game.stack:push(M.new(game, pc)) end
        if ST then SA.run(game, ST, open)
        else
          if game.writeSave then game:writeSave() end
          open()
        end
      end, function() end)
    end,
  }))
  return true
end

function M.new(game, pc)
  local T = M.tables(game)
  local self = setmetatable({ game = game, pc = pc, T8 = pc.T, T = T, Tm = T.move,
    phase = "pick", cursor = 0, scroll = 0, wait = 0 }, M)
  Boxes.ensure(game.save)
  self.loaded = math.max(1, tonumber(game.save.currentBox) or 1)
  self:init()
  return self
end

local function input(self, k) return self.game.input:wasPressed(k) end

-- 0 = the party, 1.. = the boxes
function M:list(which)
  which = which or self.loaded
  if which == 0 then return self.game.save.party end
  return Boxes.ensure(self.game.save)[which] or {}
end

function M:lastBox()
  return math.min(Boxes.count(), self.Tm.lastBox or Boxes.count())
end

-- the rows: mons, then CANCEL (CopyBoxmonSpecies' count includes it)
function M:entries()
  local out = {}
  for i, m in ipairs(self:list()) do out[#out + 1] = { mon = m, index = i } end
  out[#out + 1] = { cancel = true }
  return out
end

function M:selected() return self:entries()[self.scroll + self.cursor + 1] end

-- .Init: the list, the box name and arrows, PCMonInfo, the orange well
function M:init()
  self.phase = "pick"
  self.sub = nil
  self.msg = self.T8.strings.ChooseaPKMN
  self.wellMon = nil
  self:showInfo()
end

function M:showInfo()
  local e = self:selected()
  self.info = e and e.mon or nil
  self.pic = nil
  if not self.info or require("src.pokemon.Party").isEgg(self.info) then return end
  local Sprites = require("src.pokemon.Sprites")
  local okP, path, trueColor = pcall(Sprites.path, self.game.data, self.info.species, "front",
    { mon = self.info, kind = "summary" })
  if okP and path then
    local ok, img = pcall(love.graphics.newImage, path)
    if ok then self.pic, self.picTrue = img, trueColor end
  end
end

function M:hold(text, frames, after, sfx)
  self.msg = text
  self.wait = frames or 50
  self.after = after
  if sfx then Sound.play(self.game.data, sfx) end
end

-- MoveMonWithoutMail_DPad(_2): UP / DOWN on the rows (only when the list
-- has more than CANCEL), LEFT / RIGHT on the box; "up_down" / "box" / nil
function M:dpad()
  local n = #self:entries()
  local shown = self.T8.shown or 5
  if n > 0 then
    if input(self, "up") then
      if self.cursor > 0 then self.cursor = self.cursor - 1 return "up_down" end
      if self.scroll > 0 then self.scroll = self.scroll - 1 return "up_down" end
      return nil
    elseif input(self, "down") then
      if self.cursor + self.scroll + 1 >= n then return nil end
      if self.cursor + 1 < shown then self.cursor = self.cursor + 1 else self.scroll = self.scroll + 1 end
      return "up_down"
    end
  end
  if input(self, "left") then
    self.loaded = self.loaded == 0 and self:lastBox() or self.loaded - 1
    return "box"
  elseif input(self, "right") then
    self.loaded = self.loaded >= self:lastBox() and 0 or self.loaded + 1
    return "box"
  end
  return nil
end

function M:close()
  local st = self.game.stack
  if st:top() == self then st:pop() end
end

-- ------------------------------------------------------------ update
function M:update(dt)
  if self.wait and self.wait > 0 then
    self.wait = self.wait - 1
    if self.wait == 0 and self.after then local f = self.after self.after = nil f() end
    return
  end
  if self.phase == "insert" then return self:updateInsert() end
  if self.sub then return self:updateSub() end
  -- .Joypad
  if input(self, "b") then return self:close() end
  if input(self, "a") then
    local e = self:selected()
    if not e then return end
    if e.cancel then return self:close() end
    -- .PrepSubmenu: the mon's palette, "What's up?", the submenu
    self.wellMon = e.mon
    self.msg = self.T8.strings.WhatsUp
    self.sub = { index = 1 }
    return
  end
  local d = self:dpad()
  if d == "box" then
    self.cursor, self.scroll = 0, 0
    self:init()
  elseif d == "up_down" then
    self:showInfo()
  end
end

function M:updateSub()
  local s, items = self.sub, self.Tm.sub.items
  if input(self, "up") and s.index > 1 then s.index = s.index - 1
  elseif input(self, "down") and s.index < #items then s.index = s.index + 1
  elseif input(self, "b") then self:init()
  elseif input(self, "a") then
    if s.index == 1 then return self:move()
    elseif s.index == 2 then return self:stats() end
    self:init()
  end
end

-- .Stats: the status screen, then back on the submenu
function M:stats()
  local e = self:selected()
  if not (e and e.mon) then return self:init() end
  self.sub = nil
  local game = self.game
  local list = self:list()
  require("src.ui.Screens").push(game, "SummaryMenu", e.mon, { mons = list, index = e.index })
  self:showInfo()
  self.sub = { index = 2 }
end

-- BillsPC_CheckMail_PreventBlackout (party only), then the insert line
function M:move()
  local T8, e = self.T8, self:selected()
  if not (e and e.mon) then return self:init() end
  if self.loaded == 0 then
    local party = self.game.save.party
    local function no(line)
      self.sub = nil
      self:hold(line, 50, function() self:init() end, "Wrong")
    end
    if #party < 2 then return no(T8.strings.ItsYourLastPKMN) end
    local others = 0
    for i, m in ipairs(party) do
      if i ~= e.index and (m.hp or 0) > 0 and not require("src.pokemon.Party").isEgg(m) then others = others + 1 end
    end
    if others == 0 then return no(T8.strings.NoMoreUsablePKMN) end
    if T8.strings.RemoveMail and h().hasMail(self.game, e.mon) then return no(T8.strings.RemoveMail) end
  end
  self.backup = { scroll = self.scroll, cursor = self.cursor, loaded = self.loaded, index = e.index, mon = e.mon }
  self.sub = nil
  self.phase = "insert"
  self.msg = T8.strings.MoveToWhere
end

function M:updateInsert()
  if input(self, "b") then
    -- .b_button_2: back where the move started
    local b = self.backup
    self.scroll, self.cursor, self.loaded = b.scroll, b.cursor, b.loaded
    self.backup = nil
    return self:init()
  end
  if input(self, "a") then return self:insert() end
  local d = self:dpad()
  if d == "box" then self.cursor, self.scroll = 0, 0 end
end

-- BillsPC_CheckSpaceInDestination, MovePKMNWithoutMail_InsertMon
function M:insert()
  local T8, Tm, b = self.T8, self.Tm, self.backup
  if self.loaded ~= b.loaded then
    local rows = #self:entries()
    local limit = self.loaded == 0 and (Tm.partyRows or 7) or (Tm.boxRows or (Boxes.capacity() + 1))
    if rows >= limit then
      return self:hold(T8.strings.TheresNoRoom, Tm.noRoomDelay or 50, function() self.msg = T8.strings.MoveToWhere end, "Wrong")
    end
  end
  local S = Tm.saving or {}
  self.saving = true
  -- Prism prints the line and saves at once (no DelayFrames)
  self:hold(S.text or "Saving... Leave ON!", math.max(1, tonumber(S.delay) or (S.box and 1 or 20)), function()
    self.saving = nil
    self:doMove()
    self.backup = nil
    if self.game.writeSave then self.game:writeSave() end
    self:init()
  end)
end

function M:doMove()
  local b = self.backup
  local game = self.game
  local src, dst = self:list(b.loaded), self:list(self.loaded)
  local from = b.scroll + b.cursor + 1
  local to = self.scroll + self.cursor + 1
  local mon = table.remove(src, from)
  if not mon then return end
  if src == dst and from < to then
    -- .CheckTrivialMove: the slot above closed up under the line
    to = to - 1
    if self.cursor > 0 then self.cursor = self.cursor - 1 elseif self.scroll > 0 then self.scroll = self.scroll - 1 end
  end
  if self.loaded == 0 then
    require("src.pokemon.Stats").ensure(game.data.pokemon[mon.species], mon)
  end
  table.insert(dst, math.max(1, math.min(to, #dst + 1)), mon)
end

-- ------------------------------------------------------------ draw
function M:sgbPalettes(game)
  return M.zones(game, self.wellMon) or below(self, game)
end

function M:boxLabel()
  if self.loaded == 0 then return self.T8.boxName.party end
  return BoxNames.name(self.game, self.loaded) or ("BOX" .. self.loaded)
end

local function tileAt(T8, code)
  return T8.tiles and T8.tiles[tostring(code)]
end

local function drawOam(H, T8, rows, tiles, dy)
  love.graphics.setColor(1, 1, 1, 1)
  for _, o in ipairs(rows or {}) do
    local t = tiles and tiles[o.tile + 1]
    if t then
      local img = H.tileImage(T8, t, true)
      local fx, fy = (o.attr % 64 >= 32) and -1 or 1, (o.attr % 128 >= 64) and -1 or 1
      local x, y = o.x - 8, o.y - 16 + dy
      love.graphics.draw(img, x + (fx < 0 and 8 or 0), y + (fy < 0 and 8 or 0), 0, fx, fy)
    end
  end
  love.graphics.setColor(0, 0, 0, 1)
end

function M:draw()
  local H, T8, Tm, game = h(), self.T8, self.Tm, self.game
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)
  love.graphics.setColor(0, 0, 0, 1)
  local list = self:entries()
  -- the list box with the name box over its top row (as the deposit screen)
  H.box(T8.list.box)
  love.graphics.setColor(0, 0, 0, 1)
  local nb = T8.boxName.box
  local joined = nb and #(T8.list.corners or {}) == 2 and T8.list.box and nb.y + nb.h - 1 == T8.list.box.y
  if joined then H.white(nb.x, nb.y, nb.w, nb.h) end
  H.box(nb)
  love.graphics.setColor(0, 0, 0, 1)
  if T8.boxName.at then H.txt(self:boxLabel(), T8.boxName.at.x, T8.boxName.at.y) end
  -- the arrows (tiles BillsPC_InitGFX loaded)
  for _, a in ipairs(Tm.arrows or {}) do
    local t = tileAt(T8, a.code)
    if t then
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(H.tileImage(T8, t), a.x * 8, a.y * 8)
      love.graphics.setColor(0, 0, 0, 1)
    end
  end
  local shown = T8.shown or 5
  local f = T8.list.first
  for r = 0, shown - 1 do
    local e = list[self.scroll + r + 1]
    if not e then break end
    H.txt(e.cancel and T8.list.cancel or H.monName(game, e.mon), f.x, f.y + r * (T8.list.step or 2))
  end
  -- the mon on the left (PCMonInfo; the moving one while the line is up)
  local mon = self.phase == "insert" and self.backup and self.backup.mon or self.info
  if mon then H.monInfo(self, T8, mon) end
  -- the cursors
  if self.phase == "insert" and Tm.insert then
    drawOam(H, T8, Tm.insert.oam, Tm.insert.tiles, (self.cursor % 8) * 16)
  elseif not self.sub and T8.cursor and T8.cursor.tiles then
    drawOam(H, T8, T8.cursor.oam, T8.cursor.tiles, self.cursor * 16)
  end
  if self.saving and Tm.saving and Tm.saving.box then
    H.box(Tm.saving.box)
    love.graphics.setColor(0, 0, 0, 1)
    if Tm.saving.at then H.txt(self.msg, Tm.saving.at.x, Tm.saving.at.y) end
  else
    -- BillsPC_PlaceString's one-line box
    local m = T8.msg
    if m then
      H.box(m.box)
      love.graphics.setColor(0, 0, 0, 1)
      if self.msg and m.at then H.txt(self.msg, m.at.x, m.at.y) end
    end
  end
  if self.sub then H.drawMenu(Tm.sub, Tm.sub.items, self.sub.index) end
  love.graphics.setColor(1, 1, 1, 1)
end

return M
