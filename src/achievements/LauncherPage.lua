-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- ACHIEVEMENTS in the launcher (ach1): the sidebar's Achievements section (one
-- tile per game, then that game's list) and the bar on a game's own page.
-- Installed like PlusPage: one line at the end of RomImporter.lua, wrapping the
-- sidebar's own functions. The page scrolls with the launcher's page scroll
-- (wheel, drag, right stick); Up / Down / Home / End scroll it from the
-- keyboard, Enter opens the marked game, Esc / B steps back.

local A = require("src.achievements.Achievements")
local Lists = require("src.achievements.Lists")
local View = require("src.achievements.View")
local Icons = require("src.achievements.Icons")
local Strings = require("src.core.Strings")

local M = { SECTION = "achievements" }

-- summaries read files: kept for a moment
local cache = {}
function M.summary(game, saveKey) -- achsave1: saveKey = one save alone
  local now = love.timer.getTime()
  local id = game .. (saveKey and "|" .. saveKey or "")
  local hit = cache[id]
  if hit and now - hit.t < 3 then return hit.sum end
  local sum = A.summary(game, false, saveKey)
  if sum then sum.sorted = View.order(sum.rows) end
  cache[id] = { t = now, sum = sum }
  return sum
end
function M.forget() cache = {}; M._names = nil end

-- ach4: the lists a game's page shows. Heart of Orre's page has an id of its own
-- that only the sidebar knows; Colosseum's page shows both (one disc, two games)
function M.barsOf(version)
  if version == "colosseumplus" then return "cplus" end
  if version == "colosseum" and Lists.FILES.cplus then return "colosseum", "cplus" end
  return version
end

-- hide1: a game hidden in the launcher has no tile here either
local function hidden(self, game)
  return require("src.import.LauncherHidden").is(self:_settings(), game == "cplus" and "colosseumplus" or game)
end
local function games(self)
  local out = {}
  for _, v in ipairs(Lists.ORDER) do if Lists.FILES[v] and not hidden(self, v) then out[#out + 1] = v end end
  return out
end

-- achsave1: what a save is called here: the player's name (read from the save slot) and the slot, else the slot and the
-- day it was last played. Two that would read the same get their day too
function M.saveLabels(game, saves)
  local names = M._names and M._names.game == game and M._names.t
  if not names then
    local ok, t = pcall(function() return require("src.core.GameVersion").isPokemon(game) and require("src.achievements.Gen15").slotNames(game) or {} end)
    names = ok and t or {}
    M._names = { game = game, t = names }
  end
  local out, seen = {}, {}
  for i, r in ipairs(saves) do
    local nm = names[r.key]
    local slot = r.slot and Strings(r.slot) or Strings("Save")
    out[i] = nm and nm ~= "" and (nm .. "  -  " .. slot) or slot
    seen[out[i]] = (seen[out[i]] or 0) + 1
  end
  for i, r in ipairs(saves) do if seen[out[i]] > 1 and r.t > 0 then out[i] = out[i] .. "  -  " .. View.date(r.t) end end
  return out
end

function M.install(RI)
  local Sidebar = require("src.import.LauncherSidebar")
  local inside = RI._ui.inside
  local at = #Sidebar.SECTIONS + 1
  for i, sec in ipairs(Sidebar.SECTIONS) do
    if sec.id == M.SECTION then return end
    if sec.id == "walker" then at = i end
  end
  table.insert(Sidebar.SECTIONS, at, { id = M.SECTION, label = "Achievements" })

  local function pal()
    local P = RI.palette()
    return { ink = P.ink, dim = P.detail, card = P.bgBot, line = P.cardBorder, accent = P.link, gold = P.gold }
  end
  -- the launcher's colours come as 0-255 or 0-1 tables: one shape for View
  local function colours()
    local out = {}
    for k, c in pairs(pal()) do
      local big = (c[1] > 1 or c[2] > 1 or c[3] > 1) and 255 or 1
      out[k] = { c[1] / big, c[2] / big, c[3] / big }
    end
    return out
  end
  local function fonts(self)
    return { title = self.stateFont or self.detailFont, body = self.hintFont, small = self.hintFont }
  end

  local function open(self, game)
    self.achGame, self.pageScroll, self._achAt, self.achSave = game, 0, nil, nil
    M._names = nil
  end

  local function chip(self, x, y, label, on)
    local r = self:_chipButton(x, y, label, { kind = on and "accent" or "neutral" })
    return r
  end

  local function drawGames(self, x, y, w, C)
    local g, s, F = love.graphics, self._s, fonts(self)
    local top = y
    g.setFont(F.body); g.setColor(C.dim)
    local on = A.enabled()
    local note = Strings("Every save earns its own. Saves you already have count too.")
    local sw = F.body:getWidth(Strings(on and "ACHIEVEMENTS: ON" or "ACHIEVEMENTS: OFF")) + 26 * s
    self._ach.switch = chip(self, x, y, on and "ACHIEVEMENTS: ON" or "ACHIEVEMENTS: OFF", on)
    local ch = self._ach.switch and self._ach.switch.height or 30 * s
    local nx, ny, nw = x + sw + 12 * s, y, w - sw - 12 * s
    if nw < 220 * s then nx, ny, nw = x, y + ch + 8 * s, w end
    g.setFont(F.body); g.setColor(C.dim)
    local _, ls = F.body:getWrap(note, nw)
    for i, l in ipairs(ls) do g.print(l, nx, ny + (i - 1) * F.body:getHeight()) end
    y = math.max(y + ch, ny + #ls * F.body:getHeight()) + 14 * s
    local list = games(self)
    if #list == 0 then g.print(Strings("Every game is hidden."), x, y); return y - top + 40 * s end
    local cols = math.max(1, math.floor((w + 14 * s) / (340 * s)))
    local gap = 14 * s
    local cw = (w - gap * (cols - 1)) / cols
    local pad = 14 * s
    local h = pad * 2 + F.title:getHeight() + 10 * s + F.body:getHeight() + 13 * s
    for i, v in ipairs(list) do
      local sum = M.summary(v)
      local cx, cy = x + ((i - 1) % cols) * (cw + gap), y + math.floor((i - 1) / cols) * (h + gap)
      local r = { x = cx, y = cy, width = cw, height = h, game = v }
      local hot = self:_hover(r) or self._achAt == i
      RI._ui.roundedCard(cx, cy, cw, h, 14 * s)
      if hot then g.setColor(1, 1, 1, 0.07); g.rectangle("fill", cx, cy, cw, h, 14 * s, 14 * s) end
      if sum then
        local ir = F.title:getHeight() * 0.62
        Icons.draw(sum.mastered and "crown:gold" or sum.beaten and "trophy:gold" or "trophy:blue", cx + pad + ir, cy + pad + F.title:getHeight() / 2, ir, sum.got == 0)
        g.setFont(F.title); g.setColor(C.ink)
        g.print(View.fit(F.title, sum.name, cw - pad * 2 - ir * 2 - 10 * s), cx + pad + ir * 2 + 10 * s, cy + pad)
        View.totals(sum, cx + pad, cy + pad + F.title:getHeight() + 10 * s, cw - pad * 2, F, C, s)
      end
      self._ach.tiles[#self._ach.tiles + 1] = r
    end
    y = y + math.ceil(#list / cols) * (h + gap)
    self._ach.resetAll = self:_chipButton(x, y, "RESET ALL GAMES", { kind = "danger" })
    return y - top + (self._ach.resetAll and self._ach.resetAll.height or 0) + 14 * s
  end

  local function drawGame(self, x, y, w, C)
    local g, s, F = love.graphics, self._s, fonts(self)
    local all = M.summary(self.achGame)
    -- achsave1: a save that is gone from the list (reset, or another device's) = all saves again
    local at
    for i, r in ipairs(all and all.saves or {}) do if r.key == self.achSave then at = i end end
    if not at then self.achSave = nil end
    local sum = at and M.summary(self.achGame, self.achSave) or all
    if not sum then self.achGame = nil return 0 end
    local top = y
    self._ach.back = chip(self, x, y, "ALL GAMES")
    local bw = self._ach.back and self._ach.back.width or 0
    local bh = self._ach.back and self._ach.back.height or 30 * s
    g.setFont(F.title); g.setColor(C.ink)
    g.print(View.fit(F.title, sum.name, w - bw - 14 * s), x + bw + 14 * s, y + (bh - F.title:getHeight()) / 2)
    y = y + bh + 12 * s
    -- the saves: all of them together, or one alone; then RESET for what is shown
    local px, gapx = x, 8 * s
    local function put(label, kind)
      label = View.fit(self.hintFont, label, w - 26 * s)
      local cw = self.hintFont:getWidth(label) + 26 * s
      if px > x and px + cw > x + w then px, y = x, y + bh + gapx end
      local r = self:_chipButton(px, y, label, { w = cw, h = bh, kind = kind })
      px = px + cw + gapx
      return r
    end
    self._ach.saves = {}
    if #all.saves > 0 then
      local labels = M.saveLabels(self.achGame, all.saves)
      local r = put(Strings("ALL SAVES"), at and "neutral" or "accent")
      if r then r.save = false; self._ach.saves[1] = r end
      for i, sv in ipairs(all.saves) do
        r = put(labels[i], at == i and "accent" or "neutral")
        if r then r.save = sv.key; self._ach.saves[#self._ach.saves + 1] = r end
      end
      px, y = x, y + bh + gapx
      self._ach.label = at and labels[at] or nil
    end
    if sum.got > 0 then self._ach.reset = put(at and Strings("RESET THIS SAVE") or Strings("RESET THIS GAME"), "danger") end
    if at and all.saves[at].skip then self._ach.recheck = put(Strings("COUNT WHAT IT HAS DONE"), "neutral") end
    if px > x then y = y + bh + 12 * s end
    y = y + View.totals(sum, x, y, w, F, C, s) + 14 * s
    local cols = w >= 820 * s and 2 or 1
    local gap = 10 * s
    local cw = (w - gap * (cols - 1)) / cols
    local wh = love.graphics.getHeight()
    for i = 1, #sum.sorted, cols do
      local rh = 0
      for c = 0, cols - 1 do
        local r = sum.sorted[i + c]
        if r then rh = math.max(rh, View.rowHeight(r, cw, F, s)) end
      end
      if y < wh and y + rh > 0 then
        for c = 0, cols - 1 do
          local r = sum.sorted[i + c]
          if r then View.row(r, x + c * (cw + gap), y, cw, F, C, s) end
        end
      end
      y = y + rh + gap
    end
    return y - top
  end

  local origOwns = RI._sbOwns
  RI._sbOwns = function(self, ...)
    if self.section == M.SECTION then return true end
    return origOwns(self, ...)
  end

  local origKeyOf = RI._sbKey
  RI._sbKey = function(self, ...)
    if self.section == M.SECTION then return "sb:ach:" .. tostring(self.achGame) end
    return origKeyOf(self, ...)
  end

  local origContent = RI._sbDrawContent
  RI._sbDrawContent = function(self, x, y, w, h, ...)
    if self.section ~= M.SECTION then return origContent(self, x, y, w, h, ...) end
    origContent(self, x, y, w, h, ...) -- clears the other pages' press areas
    self._ach = { tiles = {} }
    local ok, height = pcall(self.achGame and drawGame or drawGames, self, x, y, w, colours())
    love.graphics.setColor(1, 1, 1, 1)
    if not ok then self.achGame = nil; M.lastError = tostring(height) return 0 end
    return height
  end

  local origGo = RI._sbGo
  RI._sbGo = function(self, section, ...)
    if section == M.SECTION then M.forget(); if self.section == M.SECTION then open(self, nil) return end; open(self, nil) end
    return origGo(self, section, ...)
  end

  local origBack = RI._sbBack
  RI._sbBack = function(self, ...)
    if self.section == M.SECTION then
      if self.achSave then self.achSave, self.pageScroll = nil, 0 return true end
      if self.achGame then open(self, nil) return true end
      return false
    end
    return origBack(self, ...)
  end

  local function toggle(self)
    local opts = self:_settings()
    A.setEnabled(not A.enabled(), opts)
    require("src.core.SaveData").saveOptions(opts)
  end

  local origPress = RI._sbMousepressed
  RI._sbMousepressed = function(self, x, y, ...)
    local a = self._ach
    if a and self.section == M.SECTION then
      if inside(a.back, x, y) then open(self, nil) return true end
      if inside(a.switch, x, y) then toggle(self) return true end
      for _, r in ipairs(a.saves or {}) do if inside(r, x, y) then self.achSave, self.pageScroll = r.save or nil, 0 return true end end
      local Ask = require("src.achievements.ResetAsk")
      local keep = Strings("Your saves are not touched. What a save has already done does not come back by itself; a new game can earn everything again.")
      if inside(a.reset, x, y) then
        local name = Lists.get(self.achGame).name
        Ask.open(self, { games = { self.achGame }, key = self.achSave, title = Strings("Reset achievements?"),
          text = (self.achSave and Strings("%s, %s: its achievements are cleared.", name, tostring(a.label)) or Strings("%s: the achievements of all its saves are cleared.", name)) .. " " .. keep })
        return true
      end
      if inside(a.resetAll, x, y) then
        local list = {}
        for _, v in ipairs(Lists.ORDER) do if Lists.FILES[v] then list[#list + 1] = v end end
        Ask.open(self, { games = list, title = Strings("Reset every game?"), text = Strings("The achievements of every game are cleared, hidden games too.") .. " " .. keep })
        return true
      end
      if inside(a.recheck, x, y) then A.recheck(self.achGame, self.achSave); M.forget() return true end
      for _, r in ipairs(a.tiles) do if inside(r, x, y) then open(self, r.game) return true end end
    elseif self.section == "games" and self.gamesView == "game" and (inside(self._achBar, x, y) or inside(self._achBar2, x, y)) then -- ach4: bar 2
      local game = (inside(self._achBar, x, y) and self._achBar or self._achBar2).game
      self:_sbGo(M.SECTION); open(self, game)
      return true
    end
    return origPress(self, x, y, ...)
  end

  local origKey = RI.keypressed
  RI.keypressed = function(self, key, ...)
    if self.sidebarMode and self.section == M.SECTION and not (self._achReset or self._quit1) then
      local list = games(self)
      local step = ({ up = -1, down = 1 })[key]
      if self.achGame then
        local max = self._pageMax or 0
        local to = step and (self.pageScroll or 0) + step * 90 * (self._s or 1) or (key == "home" and 0) or (key == "end" and max) or nil
        if to then self.pageScroll = math.max(0, math.min(max, to)) return end
      else
        step = step or ({ left = -1, right = 1 })[key]
        if step then self._achAt = ((self._achAt or (step > 0 and 0 or 1)) - 1 + step) % #list + 1 return end
        if (key == "return" or key == "kpenter" or key == "space") and list[self._achAt or 0] then open(self, list[self._achAt]) return end
      end
    end
    return origKey(self, key, ...)
  end

  -- the bar on a game's page, above its cards
  local origPanel = RI._drawGamePanel
  RI._drawGamePanel = function(self, version, x, y, w, h, ...)
    self._achBar, self._achBar2 = nil, nil
    local list, second = M.barsOf(version) -- ach4
    if second and hidden(self, second) then second = nil end -- hide1
    if not (self.sidebarMode and self.section == "games" and Lists.FILES[list] and A.enabled()) then
      return origPanel(self, version, x, y, w, h, ...)
    end
    -- ach4: one bar; named = its game's name above the numbers (two bars on one page)
    local function bar(game, x, y, w, named)
      local sum = M.summary(game)
      local g, s, F, C = love.graphics, self._s, fonts(self), colours()
      local pad = 10 * s
      local top = named and F.body:getHeight() + 3 * s or 0
      local bh = pad * 2 + F.body:getHeight() + 13 * s + top
      local r = { x = x, y = y, width = w, height = bh, game = game }
      local hot = self:_hover(r)
      RI._ui.roundedCard(x, y, w, bh, 12 * s)
      if hot then g.setColor(1, 1, 1, 0.06); g.rectangle("fill", x, y, w, bh, 12 * s, 12 * s) end
      local ir = (bh - top) / 2 - 7 * s
      Icons.draw(sum.mastered and "crown:gold" or sum.beaten and "trophy:gold" or "trophy:blue", x + pad + ir, y + bh / 2, ir, sum.got == 0)
      local tx, tw = x + pad * 2 + ir * 2, w - pad * 3 - ir * 2
      if named then g.setFont(F.body); g.setColor(C.ink); g.print(View.fit(F.body, sum.name, tw), tx, y + pad - 2 * s) end
      View.totals(sum, tx, y + pad + top, tw, F, C, s)
      return r, bh
    end
    local ok, used = pcall(function()
      local s = self._s
      if not second then
        local r, bh = bar(list, x, y, w, false)
        self._achBar = r
        return bh + 12 * s
      end
      local gap, bh = 12 * s, 0
      local side = w >= 620 * s -- next to each other, or one under the other on a phone held upright
      local bw = side and (w - gap) / 2 or w
      self._achBar, bh = bar(list, x, y, bw, true)
      self._achBar2 = bar(second, side and x + bw + gap or x, side and y or y + bh + gap, bw, true)
      return (side and bh or bh * 2 + gap) + gap
    end)
    if not ok then M.lastError = tostring(used); used = 0 end
    return used + (origPanel(self, version, x, y + used, w, math.max(0, h - used), ...) or 0)
  end
end

return M
