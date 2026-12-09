-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 132: THE CANDY JAR.
--
-- Round 131 let the Exp. Candy mart fill the jar (save.g2ExpCandy131, the
-- cartridge's wCandyAmounts) but nothing could take a candy back out: the
-- jar did nothing when used.  The cartridge's CandyJar picks a party member
-- (UseItem_SelectMon_Loop), refuses one at the level cap, opens the candy
-- menu (name, amount, "Gives n Exp." / the cancel line), refuses an empty
-- slot, asks how many (at most the use cap), lowers that to what reaching
-- the cap needs (CalcCandies, with its own rounding: only the remainder of
-- the LAST division rounds up), says "n will be applied" (or "Only n ..."),
-- YES takes the candies, adds count x the candy's Exp. (capped at the cap
-- level's Exp.), and -- only when the level moved -- sets the level, the
-- stats (HP up by the max HP gain), VitaminHappiness then
-- LevelUpHappinessMod, the level line, the stat window, every level's moves
-- in turn, then the evolution check.  Every number and line is
-- field.gen2RomTables.candyJar132 (src/import/Gen2Parity132.lua).  Nothing
-- here holds cartridge data.
local Strings = require("src.core.Strings")

local M = {}

local function polished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() == "polishedcrystal" or false
end

function M.tables(data)
  if not polished() then return nil end
  local f = data and data.field
  local t = f and f.gen2RomTables and f.gen2RomTables.candyJar132
  return type(t) == "table" and type(t.exp) == "table" and t or nil
end

local function itemIndex(def, id)
  local n = def and tonumber(def.index)
  if n then return n end
  return type(id) == "string" and tonumber(id:match("^ITEM_(%d+)$")) or nil
end

function M.isJar(data, id, def)
  local T = M.tables(data)
  if not T then return false end
  def = def or (data.items and data.items[id])
  -- a key item (Polished's own key item numbers) or a bag item
  local k = def and tonumber(def.keyItemIndex)
  if k then return T.keyItems ~= nil and (T.keyItems[k] or T.keyItems[tostring(k)]) and true or false end
  local n = itemIndex(def, id)
  return n ~= nil and T.items ~= nil and (T.items[n] or T.items[tostring(n)]) and true or false
end

-- ItemEffects.needsTarget: the jar picks a party member first
function M.needsTarget(id, def)
  local G = package.loaded["src.core.Game"]
  local data = type(G) == "table" and G.data or nil
  if data and M.isJar(data, id, def) then return true end
  return nil
end

function M.jar(save)
  save.g2ExpCandy131 = save.g2ExpCandy131 or {}
  return save.g2ExpCandy131
end

-- CalcCandies: how many of `want` candies of menu row `sel` (0-based) are
-- applied when `diff` Exp. is left to the cap
function M.needed(T, sel, diff, want)
  local steps
  if sel == 0 then steps = { T.base }
  elseif sel == T.special then steps = { T.preDivide, T.division[sel], T.base }
  else steps = { T.division[sel], T.base } end
  local q, rem = math.max(0, math.floor(diff)), 0
  for _, s in ipairs(steps) do
    s = tonumber(s) or 1
    if s <= 0 then return want end
    rem = q % s
    q = math.floor(q / s)
  end
  if q >= 256 then return want end
  local a = q
  if rem ~= 0 then a = (a + 1) % 256 end
  if a >= want then return want end
  return a
end

-- the jar's key for menu row `sel` (0-based): the Exp. Candy mart's own id,
-- one past the slot (ReceiveExpCandy's `dec a` before wCandyAmounts)
local function candyId(T, sel) return sel + 1 end
M.candyId = candyId

local function monName(data, mon)
  local def = data.pokemon and data.pokemon[mon.species]
  return mon.nickname or (def and def.name) or tostring(mon.species)
end

-- apply `count` candies of row `sel`: returns the old level, new level
function M.apply(data, save, mon, T, sel, count)
  local Growth = require("src.pokemon.Growth")
  local def = require("src.pokemon.Gen4Forms").definition(data, mon)
  local cap = tonumber(T.maxLevel) or 100
  local maxExp = Growth.expForLevel(def.growthRate, cap)
  local jar = M.jar(save)
  local id = candyId(T, sel)
  jar[id] = math.max(0, (tonumber(jar[id]) or 0) - count)
  if jar[id] == 0 then jar[id] = nil end
  local exp = (tonumber(mon.exp) or 0) + count * (tonumber(T.exp[sel + 1]) or 0)
  if exp > maxExp then exp = maxExp end
  mon.exp = exp
  local old = mon.level
  local new = Growth.levelForExp(def.growthRate, exp, cap)
  if new == old then return old, new end
  mon.level = new
  local Stats = require("src.pokemon.Stats")
  local before = mon.stats
  mon.stats = Stats.calc(def, mon.level, mon.dvs, mon.statExp, nil, mon.pcNature)
  if before and before.hp then mon.hp = math.min(mon.stats.hp, mon.hp + (mon.stats.hp - before.hp)) end
  local F = require("src.pokemon.Gen2Friendship")
  pcall(F.change, mon, "VITAMIN")
  pcall(F.levelUp, data, save, mon)
  return old, new
end

-- ----------------------------------------------------------- the screens
local function textBox(game, text, onDone, opts)
  local TextBox = require("src.render.TextBox")
  game.stack:push(TextBox.new(game, text, onDone, opts))
end

local function fill(game, text, vals)
  local L = require("src.ui.Gen2RomLines128")
  return L.fill(game, text, vals) or text
end

-- the candy menu (CandyJar_MonSelected.CandyMenu): a box at the header's
-- coordinates, the names with "x" amounts, the description line below
local Menu = {}
Menu.__index = Menu
Menu.isOpaque = false

function M.newMenu(game, T, onPick)
  local self = setmetatable({}, Menu)
  self.game, self.T, self.onPick = game, T, onPick
  self.index = 1
  self.top = 1
  return self
end

function Menu:rows()
  local n = tonumber(self.T.count) or #self.T.exp
  return n + 1 -- CANCEL
end

function Menu:update()
  local input = self.game.input
  local n = self:rows()
  if input:wasPressed("up") and self.index > 1 then self.index = self.index - 1
  elseif input:wasPressed("down") and self.index < n then self.index = self.index + 1
  elseif input:wasPressed("a") then
    pcall(require("src.core.Sound").play, self.game.data, "Press_AB")
    self.game.stack:pop()
    if self.index == n then self.onPick(nil) else self.onPick(self.index - 1) end
  elseif input:wasPressed("b") then
    pcall(require("src.core.Sound").play, self.game.data, "Press_AB")
    self.game.stack:pop()
    self.onPick(nil)
  end
  local vis = self:visible()
  if self.index < self.top then self.top = self.index end
  if self.index > self.top + vis - 1 then self.top = self.index - vis + 1 end
end

function Menu:visible()
  local b = self.T.box or { y1 = 1, y2 = 12 }
  return math.max(1, math.floor((b.y2 - b.y1 - 1) / 2))
end

function Menu:description()
  local T, n = self.T, self:rows()
  if self.index == n then return T.lines and T.lines.cancel or "" end
  local amount = tonumber(T.exp[self.index]) or 0
  local g = T.lines and T.lines.gives
  if g then return fill(self.game, g, { wStringBuffer2 = amount }):gsub("{NUM:[^}]*}", tostring(amount)) end
  return Strings("Gives %d Exp.", amount)
end

function Menu:draw()
  local Font = require("src.render.Font")
  local Theme = require("src.ui.Theme")
  local T = self.T
  local b = T.box or { x1 = 12, y1 = 1, x2 = 18, y2 = 12 }
  Font.drawBox(b.x1, b.y1, b.x2 - b.x1 + 1, b.y2 - b.y1 + 1)
  love.graphics.setColor(0, 0, 0, 1)
  local jar = M.jar(self.game.save)
  local n = self:rows()
  for k = 0, self:visible() - 1 do
    local i = self.top + k
    if i > n then break end
    local y = (b.y1 + 1 + k * 2) * 8
    local label = (i == n) and Strings("CANCEL") or (T.names and T.names[i] or ("#" .. i))
    Font.draw(label, (b.x1 + 2) * 8, y)
    if i < n then
      local have = tonumber(jar[i]) or 0
      local amt = "x" .. string.format("%2d", have)
      Font.draw(amt, (b.x2) * 8 - Font.width(amt), y + 8)
    end
    if i == self.index then Font.drawCode(Theme.cursor, (b.x1 + 1) * 8, y) end
  end
  -- the description: hlcoord 1, 16 in a box along the bottom
  Font.drawBox(0, 15, 20, 3)
  love.graphics.setColor(0, 0, 0, 1)
  Font.draw((tostring(self:description()):gsub("\n", " ")), 8, 16 * 8)
  love.graphics.setColor(1, 1, 1, 1)
end

local function afterLevel(game, mon, old, new, done)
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
        for _, m in ipairs(Experience.movesLearnedAt(def, lv) or {}) do queue[#queue + 1] = m end
      end
      local i = 0
      local function nextStep()
        i = i + 1
        local moveId = queue[i]
        if not moveId then
          local Evolution = require("src.pokemon.Evolution")
          local evoTo, evo = Evolution.pendingFor(game, mon, { kind = "levelup" })
          if evoTo then Evolution.evolve(game, mon, evoTo, nil, evo and evo.method, evo) end
          if done then done() end
          return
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
    end))
  end)
end

-- BagMenu useOn: true when this took the item
function M.use(game, battle, id, mon, list, picker)
  if battle or not (game and game.data and mon) then return false end
  -- round 137: the cartridge's screen and loop when the cache carries them
  -- (src/ui/Gen2CandyJar137.lua)
  local ok137, r137 = pcall(require("src.ui.Gen2CandyJar137").use, game, battle, id, mon, list, picker)
  if ok137 and r137 ~= nil then return r137 end
  if not ok137 then print("[candy137] " .. tostring(r137)) end
  local data, save = game.data, game.save
  if not M.isJar(data, id) then return false end
  local T = M.tables(data)
  if picker and picker.close and game.stack:top() == picker then pcall(picker.close, picker) end
  local function finish() end
  if (tonumber(mon.level) or 1) >= (tonumber(T.maxLevel) or 100) then
    textBox(game, Strings("It won't have\nany effect."), finish)
    return true
  end
  game.stack:push(M.newMenu(game, T, function(sel)
    if not sel then return finish() end
    local jar = M.jar(save)
    local have = tonumber(jar[candyId(T, sel)]) or 0
    if have <= 0 then
      textBox(game, (T.lines and T.lines.none) or Strings("The jar has none\nof that kind."), finish)
      return
    end
    local maxUse = math.min(have, tonumber(T.useCap) or 99)
    local QuantityBox = require("src.ui.QuantityBox")
    local ask = (T.lines and T.lines.howMany) or Strings("How many to\nuse from the jar?")
    -- the ask stays on screen under the quantity box
    local TextBox = require("src.render.TextBox")
    local holder = TextBox.new(game, ask, nil, { stay = {} })
    game.stack:push(holder)
    game.stack:push(QuantityBox.new(game, { max = maxUse, onDone = function(qty)
      if game.stack:top() == holder then game.stack:pop() end
      if not qty then return finish() end
      local Growth = require("src.pokemon.Growth")
      local def = require("src.pokemon.Gen4Forms").definition(data, mon)
      local maxExp = Growth.expForLevel(def.growthRate, tonumber(T.maxLevel) or 100)
      local use = M.needed(T, sel, maxExp - (tonumber(mon.exp) or 0), qty)
      local key = (use ~= qty) and "onlyApplied" or "applied"
      local text = (T.lines and T.lines[key]) or Strings("%d will be\napplied. Proceed?", use)
      text = fill(game, text, { wItemQuantityChangeBuffer = use, wItemQuantityChange = use }):gsub("{NUM:[^}]*}", tostring(use))
      textBox(game, text, finish, { choice = function(yes)
        if not yes then return finish() end
        local old, new = M.apply(data, save, mon, T, sel, use)
        M.last = { sel = sel, count = use, old = old, new = new, exp = mon.exp }
        if new ~= old then afterLevel(game, mon, old, new, finish) end
      end })
    end }))
  end))
  return true
end

return M
