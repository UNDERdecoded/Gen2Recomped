-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 158: THE SAVE BOX'S TIME SEPARATOR.
--
-- The save box prints the play time as hours, a separator, minutes.  On
-- Gold / Silver / Crystal the separator is charmap.asm's <COLON> -- a colon
-- with smaller dots that no font sequence names -- so round 145 drew the
-- font's ":" in its place (the frame-runner compare of START -> SAVE flagged
-- that cell on every frame).  field.gen2RomTables.saveSep158 is the glyph
-- the cartridge's own box drawing left in that cell (src/import/
-- Gen2Screens158.lua); this draws it.  Nothing here holds cartridge data.
local Ppu = require("src.render.Gen2Ppu156")

local M = {}

function M.tables(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.saveSep158
  return type(T) == "table" and type(T.tile) == "string" and T or nil
end

-- the separator's 8 x 8 glyph at (x, y) in the box's ink; false when there
-- is none to draw (the caller keeps its ":")
function M.drawSep(game, x, y)
  local T = M.tables(game)
  if not T then return false end
  local px = Ppu.pixelsOf(T.tile)
  if not px then return false end
  local r, g, b, a = love.graphics.getColor()
  local shade = { nil, 0.66, 0.33, 0 }
  for yy = 0, 7 do
    for xx = 0, 7 do
      local c = px[yy * 8 + xx + 1]
      if c and c > 0 then
        local v = shade[c + 1]
        love.graphics.setColor(v, v, v, a)
        love.graphics.rectangle("fill", x + xx, y + yy, 1, 1)
      end
    end
  end
  love.graphics.setColor(r, g, b, a)
  return true
end

return M
