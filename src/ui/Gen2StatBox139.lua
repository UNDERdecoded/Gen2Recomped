-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GOLD / SILVER / CRYSTAL / PRISM, ROUND 139: THE LEVEL-UP STATS BOX.
--
-- GiveExperiencePoints prints it once per gain: `Textbox` at the routine's
-- own corner and size, then PrintTempMonStats -- the labels one "next" (two
-- rows) apart, each stat's value one row under its label and `spacing`
-- cells in, in PrintNum's digits, right-aligned; the FINAL stats, no
-- differences.  Every cell, label and order is field.gen2RomTables.statBox139
-- (src/import/Gen2Parity139.lua); nothing in this file holds cartridge data.
local Font = require("src.render.Font")

local M = {}

function M.tables(data)
  local ok, GV = pcall(require, "src.core.GameVersion")
  local v = ok and GV.get and GV.get()
  if not (v == "gold" or v == "silver" or v == "crystal" or v == "prism") then return nil end
  local f = data and data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.statBox139
  return type(T) == "table" and T.box and T.at and T.labels and T.order and T or nil
end

local Box = {}
Box.__index = Box
Box.isOpaque = false

function M.new(game, T, mon, onDone)
  local self = setmetatable({}, Box)
  self.game, self.T, self.mon, self.onDone = game, T, mon, onDone
  local s = {}
  for k, v in pairs(mon.stats or {}) do s[k] = v end
  self.stats = s -- the stats as the box printed them
  return self
end

function Box:update()
  local input = self.game.input
  if input:wasPressed("a") or input:wasPressed("b") then
    self.game.stack:pop()
    if self.onDone then self.onDone() end
  end
end

-- the cells the box prints, { text, col, row }
function Box:cells()
  local T, out = self.T, {}
  local lx, ly = T.at.x, T.at.y
  local ls, rs = T.labelStep or 2, T.rowStep or 2
  for i, label in ipairs(T.labels) do out[#out + 1] = { label, lx, ly + (i - 1) * ls } end
  local digits = T.digits or 3
  for i, k in ipairs(T.order) do
    local v = tonumber(self.stats[k]) or 0
    out[#out + 1] = { ("%" .. digits .. "d"):format(v), lx + (T.spacing or 4), ly + 1 + (i - 1) * rs }
  end
  return out
end

function Box:draw()
  local b = self.T.box
  -- Textbox(b rows, c cols) draws the frame around them: +2 each way
  Font.drawBox(b.x, b.y, b.cols + 2, b.rows + 2)
  love.graphics.setColor(0, 0, 0, 1)
  for _, c in ipairs(self:cells()) do Font.draw(c[1], c[2] * 8, c[3] * 8) end
  love.graphics.setColor(1, 1, 1, 1)
end

-- BattleState.StatBox.new's seam for Gen 2 cartridges other than Polished
function M.forStatBox(game, mon, onDone)
  local T = M.tables(game and game.data)
  if not (T and mon and mon.stats) then return nil end
  return M.new(game, T, mon, onDone)
end

return M
