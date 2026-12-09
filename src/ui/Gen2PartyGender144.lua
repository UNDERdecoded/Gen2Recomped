-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL'S PARTY-MENU GENDER MARK, ROUND 144.
--
-- PlacePartyMonGender writes tile $5F (male) / $60 (female) -- the codes the
-- import read off the routine (party143.male / .female) -- and those tiles are
-- the battle-extras block LoadFontsBattleExtra puts in VRAM, the same block
-- Polished's battle HUD draws from (hud140.polished.sheet).  The marks are not
-- black glyphs: the male one is drawn in colour 2, the female one in colour 1,
-- and _CGB_PartyMenu fills the gender column (FillBoxWithByte, palette 4)
-- with GenderAndExpBarPals -- the palette the port already imports as EXPBAR.
-- Round 143 printed the font's own symbols in black instead.
local M = {}

local function sheet(data)
  local ok, Hud = pcall(require, "src.battle.Gen2Hud140")
  local P = ok and Hud.polished and Hud.polished(data)
  return P and Hud._tile and P, Hud
end

-- draws the mark at pixel (x, y); true when it did
function M.draw(data, L, gender, x, y)
  if not (L and L.male and L.female) then return false end
  local code = gender == "male" and L.male or gender == "female" and L.female or nil
  if not code then return true end
  local P, Hud = sheet(data)
  if not P then return false end
  if code < P.sheet.base then return false end
  -- grey shades: the screen's palette zone below gives them their colours
  Hud._tile(P, code, x / 8, y / 8)
  love.graphics.setColor(0, 0, 0, 1)
  return true
end

-- the gender column's palette zone (rows as the ROM's box: 11 tall)
function M.zone(game, L)
  if not (L and L.male and L.cells and L.cells.gender) then return nil end
  if not sheet(game.data) then return nil end
  local P = require("src.render.PaletteFX")
  local colors = P.pal(game.data, "EXPBAR")
  if not colors then return nil end
  local c = L.cells.gender
  return P.zone(colors, c.col, c.row, c.col, c.row + 10)
end

return M
