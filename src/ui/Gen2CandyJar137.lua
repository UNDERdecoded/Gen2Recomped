-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 137: THE CANDY JAR AS THE CARTRIDGE LAYS IT OUT.
--
-- Round 132 ran the jar's numbers (src/ui/Gen2CandyJar132.lua); this is the
-- screen and the loop around them:
--   * the party menu STAYS: CandyJar is UseItem_SelectMon_Loop, which picks a
--     member, runs CandyJar_MonSelected and goes back to the party menu while
--     the quantity buffer (wItemQuantityBuffer, the last candy count the jar
--     offered) is set -- B at the party menu leaves
--   * the candy menu is a scrolling menu over it: a Textbox one cell outside
--     the MenuHeader's coords, the cursor in column x1, names one cell right,
--     two rows each, the count ("x" and two digits, spaces not zeros) at
--     name + spacing + the routine's own step, the description in the party
--     menu's text box at .DisplayCandyDesc's cell
--   * how many: "Use how many?" placed in that box, SelectCandyQuantity's box
--     ("x" + two digits with leading zeros), up / down by one with wrap-around,
--     left / right by ten (BuySellToss_InterpretJoypad)
--   * after a level: the level line, then PrintStatDifferences
--     (src/ui/Gen2StatDiff137.lua), the moves, the evolution check
-- Every coordinate and glyph is field.gen2RomTables.polished137.candy
-- (src/import/Gen2Parity137.lua).  Nothing here holds cartridge data.
local Strings = require("src.core.Strings")
local CJ = require("src.ui.Gen2CandyJar132")

local M = {}

-- wItemQuantityBuffer as the jar leaves it (WRAM, so it starts empty here)
M.buffer = 0

function M.tables(data)
  local T = CJ.tables(data)
  if not T then return nil end
  local f = data and data.field
  local P = f and f.gen2RomTables and f.gen2RomTables.polished137
  local C = P and P.candy
  if not (type(C) == "table" and C.menu and C.scroll) then return nil end
  return T, C
end

-- BagMenu's pickTargetAndUse: the jar keeps the party menu up (the loop)
function M.keepOpen(game, id)
  local data = game and game.data
  if not (data and M.tables(data)) then return false end
  return CJ.isJar(data, id) and true or false
end

local function textBox(game, text, onDone, opts)
  local TextBox = require("src.render.TextBox")
  game.stack:push(TextBox.new(game, text, onDone, opts))
end

local function fill(game, text, vals)
  local L = require("src.ui.Gen2RomLines128")
  return L.fill(game, text, vals) or text
end

local function monName(data, mon)
  local def = data.pokemon and data.pokemon[mon.species]
  return mon.nickname or (def and def.name) or tostring(mon.species)
end

-- the party menu's text box (PlacePartyMenuText's Textbox) with one line in
-- it at `cell` -- what the jar's placed strings land in
local function partyLine(cell, text)
  local Font = require("src.render.Font")
  Font.drawBox(0, (cell and cell.y or 16) - 2, 20, 4)
  love.graphics.setColor(0, 0, 0, 1)
  if text and text ~= "" then
    Font.draw((tostring(text):gsub("\n", " ")), (cell and cell.x or 1) * 8, (cell and cell.y or 16) * 8)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- ------------------------------------------------------------ candy menu
local Menu = {}
Menu.__index = Menu
Menu.isOpaque = false

function M.newMenu(game, T, C, onPick)
  local self = setmetatable({}, Menu)
  self.game, self.T, self.C, self.onPick = game, T, C, onPick
  self.index, self.top = 1, 1
  return self
end

function Menu:count() return (tonumber(self.T.count) or #self.T.exp) + 1 end -- + CANCEL
function Menu:visible() return math.max(1, tonumber(self.C.menu.rows) or 1) end

function Menu:update()
  local input = self.game.input
  local n = self:count()
  if input:wasPressed("up") and self.index > 1 then self.index = self.index - 1
  elseif input:wasPressed("down") and self.index < n then self.index = self.index + 1
  elseif input:wasPressed("a") or input:wasPressed("b") then
    pcall(require("src.core.Sound").play, self.game.data, "Press_AB")
    self.game.stack:pop()
    if input:wasPressed("b") or self.index == n then self.onPick(nil) else self.onPick(self.index - 1) end
    return
  end
  local vis = self:visible()
  if self.index < self.top then self.top = self.index end
  if self.index > self.top + vis - 1 then self.top = self.index - vis + 1 end
end

-- where row k (0-based on screen) puts its name, cursor and count
function Menu:cellsFor(k)
  local m, s = self.C.menu, self.C.scroll
  local first = (m.flags or 0) >= 0x80 and (s.firstFlag7 or 1) or (s.first or 21)
  local base = m.y1 * 20 + m.x1 + first + k * (s.step or 40)
  local name = { x = base % 20, y = math.floor(base / 20) }
  local cursor = { x = m.x1, y = name.y }
  local amt
  if self.C.amount then
    local p = base + (m.spacing or 0) + (self.C.amount.step or 0)
    amt = { x = p % 20, y = math.floor(p / 20) }
  end
  return name, cursor, amt
end

function Menu:description()
  local T, n = self.T, self:count()
  if self.index == n then return T.lines and T.lines.cancel or "" end
  local amount = tonumber(T.exp[self.index]) or 0
  local g = T.lines and T.lines.gives
  if g then return (fill(self.game, g, { wStringBuffer2 = amount }):gsub("{NUM:[^}]*}", tostring(amount))) end
  return Strings("Gives %d Exp.", amount)
end

function Menu:draw()
  local Font = require("src.render.Font")
  local Theme = require("src.ui.Theme")
  local T, C = self.T, self.C
  local m = C.menu
  local b = (C.scroll.border or 1)
  Font.drawBox(m.x1 - b, m.y1 - b, m.x2 - m.x1 + 1 + 2 * b, m.y2 - m.y1 + 1 + 2 * b)
  love.graphics.setColor(0, 0, 0, 1)
  local jar = CJ.jar(self.game.save)
  local n = self:count()
  for k = 0, self:visible() - 1 do
    local i = self.top + k
    if i > n then break end
    local name, cursor, amt = self:cellsFor(k)
    local label = (i == n) and Strings("CANCEL") or (T.names and T.names[i] or ("#" .. i))
    Font.draw(label, name.x * 8, name.y * 8)
    if i < n and amt then
      local A = C.amount
      local have = tonumber(jar[CJ.candyId(T, i - 1)]) or 0
      local fmt = ((A.flags or 0) >= 0x80) and ("%0" .. (A.digits or 2) .. "d") or ("%" .. (A.digits or 2) .. "d")
      Font.draw((A.glyph or "x") .. fmt:format(have), amt.x * 8, amt.y * 8)
    end
    if i == self.index then Font.drawCode(Theme.cursor, cursor.x * 8, cursor.y * 8) end
  end
  love.graphics.setColor(1, 1, 1, 1)
  partyLine(C.desc, self:description())
end

-- ------------------------------------------------------ SelectCandyQuantity
local Qty = {}
Qty.__index = Qty
Qty.isOpaque = false

function M.newQty(game, C, max, ask, onDone)
  local self = setmetatable({}, Qty)
  self.game, self.C, self.max, self.ask, self.onDone = game, C, math.max(1, max), ask, onDone
  self.qty = 1
  return self
end

-- BuySellToss_InterpretJoypad (the step sizes are its code)
function Qty:update()
  local input = self.game.input
  if input:wasPressed("b") then
    self.game.stack:pop()
    self.onDone(nil)
  elseif input:wasPressed("a") then
    self.game.stack:pop()
    self.onDone(self.qty)
  elseif input:wasPressed("down") then
    self.qty = self.qty - 1
    if self.qty < 1 then self.qty = self.max end
  elseif input:wasPressed("up") then
    self.qty = self.qty + 1
    if self.qty > self.max then self.qty = 1 end
  elseif input:wasPressed("left") then
    self.qty = math.max(1, self.qty - 10)
  elseif input:wasPressed("right") then
    self.qty = math.min(self.max, self.qty + 10)
  end
end

function Qty:draw()
  local Font = require("src.render.Font")
  partyLine(self.C.desc, self.ask)
  local Q = self.C.quantity
  if not Q then return end
  Font.drawBox(Q.x1, Q.y1, Q.x2 - Q.x1 + 1, Q.y2 - Q.y1 + 1)
  love.graphics.setColor(0, 0, 0, 1)
  local fmt = Q.zeros and ("%0" .. (Q.digits or 2) .. "d") or ("%" .. (Q.digits or 2) .. "d")
  Font.draw((Q.glyph or "x") .. fmt:format(self.qty), (Q.x1 + (Q.dx or 1)) * 8, (Q.y1 + (Q.dy or 1)) * 8)
  love.graphics.setColor(1, 1, 1, 1)
end

-- ---------------------------------------------------------------- the flow
local function afterLevel(game, mon, old, new, before, done)
  local data = game.data
  local L = require("src.ui.Gen2RomLines128")
  local line = L.grewToLevel(game, monName(data, mon), new) or Strings("%s grew\nto level %d!", monName(data, mon), new)
  textBox(game, line, function()
    local StatBox = require("src.battle.BattleState").StatBox
    game.stack:push(StatBox.new(game, mon, function()
      local Experience = require("src.battle.Experience")
      local def = data.pokemon[mon.species]
      def = require("src.pokemon.Gen2PolishedForms").def(data, mon, def)
      local queue = {}
      for lv = old + 1, new do
        for _, mv in ipairs(Experience.movesLearnedAt(def, lv) or {}) do queue[#queue + 1] = mv end
      end
      local i = 0
      local function nextStep()
        i = i + 1
        local moveId = queue[i]
        if not moveId then
          local Evolution = require("src.pokemon.Evolution")
          local evoTo, evo = Evolution.pendingFor(game, mon, { kind = "levelup" })
          if evoTo then Evolution.evolve(game, mon, evoTo, nil, evo and evo.method, evo) end
          return done()
        end
        for _, mv in ipairs(mon.moves) do if mv.id == moveId then return nextStep() end end
        local mdef = data.moves[moveId]
        if #mon.moves < 4 then
          table.insert(mon.moves, { id = moveId, pp = mdef.pp })
          textBox(game, require("src.ui.Gen5MoveLearnMenu").learnedLine(game, monName(data, mon), mdef.name)
            or Strings("%s learned\n%s!", monName(data, mon), mdef.name), nextStep)
        else
          require("src.ui.Screens").push(game, "MoveLearnMenu", mon, moveId, nextStep)
        end
      end
      nextStep()
    end, new, before))
  end)
end

-- Gen2CandyJar132.use's seam: true when this ran the jar, nil to leave it
-- to round 132's flow (no round-137 tables in the cache)
function M.use(game, battle, id, mon, list, picker)
  if battle or not (game and game.data and mon) then return nil end
  local data, save = game.data, game.save
  local T, C = M.tables(data)
  if not T or not CJ.isJar(data, id) then return nil end
  -- the loop: back to the party menu while the buffer is set, else out
  local function finish(always)
    M.state = "party"
    if (always or (M.buffer or 0) ~= 0) and picker and picker.keepOpen then return end
    if picker and picker.close then pcall(picker.close, picker) end
    M.state = "closed"
  end
  -- UseItem_SelectMon_Loop: an egg, then CandyJar_MonSelected
  if require("src.pokemon.Party").isEgg(mon) then
    textBox(game, Strings("An EGG can't use\nthat item."), function() finish(true) end)
    return true
  end
  if (tonumber(mon.level) or 1) >= (tonumber(T.maxLevel) or 100) then
    textBox(game, Strings("It won't have\nany effect."), function() finish(true) end)
    return true
  end
  M.state = "menu"
  game.stack:push(M.newMenu(game, T, C, function(sel)
    if not sel then return finish() end
    local jar = CJ.jar(save)
    local have = tonumber(jar[CJ.candyId(T, sel)]) or 0
    if have <= 0 then
      -- "You don't have any." is PLACED in the party box, and the loop's
      -- party menu redraws over it straight away
      return finish()
    end
    local maxUse = math.min(have, tonumber(T.useCap) or 99)
    M.buffer = maxUse
    local ask = (T.lines and T.lines.howMany) or Strings("Use how many?")
    M.state = "qty"
    game.stack:push(M.newQty(game, C, maxUse, ask, function(qty)
      if not qty then return finish() end
      local Growth = require("src.pokemon.Growth")
      local def = require("src.pokemon.Gen4Forms").definition(data, mon)
      local maxExp = Growth.expForLevel(def.growthRate, tonumber(T.maxLevel) or 100)
      local use = CJ.needed(T, sel, maxExp - (tonumber(mon.exp) or 0), qty)
      local key = (use ~= qty) and "onlyApplied" or "applied"
      local text = (T.lines and T.lines[key]) or Strings("%d will be\napplied. Proceed?", use)
      text = fill(game, text, { wItemQuantityChangeBuffer = use, wItemQuantityChange = use }):gsub("{NUM:[^}]*}", tostring(use))
      M.state = "confirm"
      textBox(game, text, function() end, { choice = function(yes)
        if not yes then return finish() end
        local before = {}
        for k, v in pairs(mon.stats or {}) do before[k] = v end
        local old, new = CJ.apply(data, save, mon, T, sel, use)
        CJ.last = { sel = sel, count = use, old = old, new = new, exp = mon.exp }
        M.last = CJ.last
        if new ~= old then
          M.state = "level"
          afterLevel(game, mon, old, new, before, finish)
        else
          finish()
        end
      end })
    end))
  end))
  return true
end

return M
