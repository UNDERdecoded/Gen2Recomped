-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 137: PrintStatDifferences.
--
-- Polished does not print Crystal's five-row stats box after a level-up (in
-- battle, from a Rare Candy, from the Candy Jar).  It prints two pages in one
-- box: the OLD stats with "+n" after each, then (A / B) the new stats.  The
-- box widens to the left by the widest difference's digit count (the "+"
-- counts), the names are single-spaced, and the stats land on the rows
-- .PrintStats sends them to (Speed last on screen, below Sp.Def).  Every
-- number, row, label and glyph is field.gen2RomTables.polished137.statDiff
-- (src/import/Gen2Parity137.lua).  Nothing here holds cartridge data.
local Font = require("src.render.Font")

local M = {}

-- memory order of the stat block (MON_MAXHP .. MON_SDF): a code constant
M.ORDER = { "hp", "attack", "defense", "speed", "spatk", "spdef" }

local function polished()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() == "polishedcrystal" or false
end

function M.tables(data)
  if not polished() then return nil end
  local f = data and data.field
  local t = f and f.gen2RomTables and f.gen2RomTables.polished137
  t = t and t.statDiff
  return type(t) == "table" and t.rows and t.box and t.names and t or nil
end

-- the level-ups the battle applied, so the window the battle pushes later can
-- show that level's own difference
M.notes = setmetatable({}, { __mode = "k" })

local function copy(s)
  local o = {}
  for k, v in pairs(s or {}) do o[k] = v end
  return o
end

function M.note(mon, level, before, after)
  if not (mon and before and after) or not polished() then return end
  M.notes[mon] = M.notes[mon] or {}
  M.notes[mon][level] = { before = copy(before), after = copy(after) }
end

-- the digit count .ComputeStatDifference's loop settles on
function M.width(T, before, after)
  local W = T.width or {}
  local b = tonumber(W.min) or 1
  for _, k in ipairs(M.ORDER) do
    local diff = ((tonumber(after[k]) or 0) - (tonumber(before[k]) or 0)) % 65536
    local d = tonumber(W.max) or 4
    if diff < 256 then
      if diff < (tonumber(W.hundred) or 100) then
        d = d - 1
        if diff < (tonumber(W.ten) or 10) then d = d - 1 end
      end
    end
    if d > b then b = d end
  end
  return b
end

local Win = {}
Win.__index = Win
Win.isOpaque = false

function M.new(game, T, before, after, onDone)
  local self = setmetatable({}, Win)
  self.game, self.T, self.onDone = game, T, onDone
  self.before, self.after = copy(before), copy(after)
  self.page = 1
  self.a = M.width(T, self.before, self.after)
  return self
end

function Win:update()
  local input = self.game.input
  if input:wasPressed("a") or input:wasPressed("b") then
    if self.page == 1 then
      self.page = 2
    else
      self.game.stack:pop()
      if self.onDone then self.onDone() end
    end
  end
end

-- the cells the two pages draw, as { text, col, row }
function Win:cells()
  local T, a = self.T, self.a
  local out = {}
  local nx, ny = T.names.x - a, T.names.y
  for i, label in ipairs(T.labels or {}) do
    out[#out + 1] = { label, nx, ny + (i - 1) * (T.single and 1 or 2) }
  end
  local vx = nx + (tonumber(T.valueCol) or 9)
  local digits = (T.value and T.value.digits) or 3
  for i, k in ipairs(M.ORDER) do
    local row = ny + (T.rows[i] or (i - 1))
    local src = (self.page == 1) and self.before or self.after
    out[#out + 1] = { ("%" .. digits .. "d"):format(tonumber(src[k]) or 0), vx, row }
    if self.page == 1 then
      local diff = ((tonumber(self.after[k]) or 0) - (tonumber(self.before[k]) or 0)) % 65536
      local pc = vx + ((T.plus and T.plus.col) or 3)
      out[#out + 1] = { (T.plus and T.plus.glyph) or "+", pc, row }
      if a - 1 > 0 then out[#out + 1] = { ("%" .. (a - 1) .. "d"):format(diff), pc + 1, row } end
    end
  end
  return out
end

function Win:draw()
  local T, a = self.T, self.a
  -- Textbox: the corner at (box.x - a, box.y), rows x (cols + a) inside
  Font.drawBox(T.box.x - a, T.box.y, T.box.cols + a + 2, T.box.rows + 2)
  love.graphics.setColor(0, 0, 0, 1)
  for _, c in ipairs(self:cells()) do Font.draw(c[1], c[2] * 8, c[3] * 8) end
  love.graphics.setColor(1, 1, 1, 1)
end

-- BattleState.StatBox.new's seam: the Polished window when the stats before
-- are known (passed, or noted for that level), nil otherwise
function M.forStatBox(game, mon, onDone, level, before)
  local data = game and game.data
  local T = M.tables(data)
  if not (T and mon and mon.stats) then return nil end
  local after = mon.stats
  if not before then
    local n = M.notes[mon] and level and M.notes[mon][level]
    if n then before, after = n.before, n.after end
  end
  if not before then return nil end
  return M.new(game, T, before, after, onDone)
end

return M
