-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- A Game Boy 2D MENU (_2DMenu, home/menu.asm): a framed box of `rows` x `cols`
-- choices, the cursor moving in both directions, A picks, B backs out.
--
-- opts: tx, ty, tw, th (the frame, in tiles, as MenuHeader's coords give it),
-- rows, cols, spacing (tiles between columns, MenuData's byte), labels laid
-- out row by row (the order a MenuData string list is in), onSelect(row, col)
-- and onCancel.  Nothing here holds cartridge data; the caller hands in the
-- box and labels it read off the ROM.

local Font = require("src.render.Font")
local Theme = require("src.ui.Theme")

local Grid = {}
Grid.__index = Grid
Grid.isOpaque = false

function Grid.new(game, opts)
  local self = setmetatable({}, Grid)
  opts = opts or {}
  self.game = game
  self.tx, self.ty = opts.tx or 0, opts.ty or 0
  self.tw, self.th = opts.tw or 20, opts.th or 8
  self.rows = math.max(1, opts.rows or 1)
  self.cols = math.max(1, opts.cols or 1)
  self.spacing = opts.spacing or 8
  self.labels = opts.labels or {}
  self.onSelect, self.onCancel = opts.onSelect, opts.onCancel
  self.row, self.col = 1, 1
  return self
end

function Grid:update()
  local input = self.game.input
  if input:wasPressed("up") then self.row = self.row > 1 and self.row - 1 or self.rows
  elseif input:wasPressed("down") then self.row = self.row < self.rows and self.row + 1 or 1
  elseif input:wasPressed("left") then self.col = self.col > 1 and self.col - 1 or self.cols
  elseif input:wasPressed("right") then self.col = self.col < self.cols and self.col + 1 or 1
  elseif input:wasPressed("a") then
    require("src.core.Sound").play(self.game.data, "Press_AB")
    self.game.stack:pop()
    if self.onSelect then self.onSelect(self.row, self.col) end
  elseif input:wasPressed("b") then
    require("src.core.Sound").play(self.game.data, "Press_AB")
    self.game.stack:pop()
    if self.onCancel then self.onCancel() end
  end
end

function Grid:draw()
  Font.drawBox(self.tx, self.ty, self.tw, self.th)
  love.graphics.setColor(0, 0, 0, 1)
  for r = 1, self.rows do
    for c = 1, self.cols do
      local label = self.labels[(r - 1) * self.cols + c]
      if label then
        Font.draw(label, (self.tx + 2 + (c - 1) * self.spacing) * 8, (self.ty + r * 2) * 8)
      end
    end
  end
  Font.drawCode(Theme.cursor, (self.tx + 1 + (self.col - 1) * self.spacing) * 8, (self.ty + self.row * 2) * 8)
  love.graphics.setColor(1, 1, 1, 1)
end

return Grid
