-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- PRISM'S FOURTH STATS PAGE, TRAINER NOTES (round 133) -- where Prism shows
-- a mon's ability.
--
-- Prism's stats screen has four pages (StatsScreen_JoypadAction's
-- `ld a, 4 / cp c`; A on the last one closes), four page squares at
-- (11,5) (13,5) (15,5) (17,5) with the arrows at (10,6) / (19,6), the fourth
-- square in the fourth of _CGB_StatsScreenHPPals' page palettes.  The
-- orange page is TrainerNotes_: TN_PrintToD's "Met" and the time, the
-- landmark, the level met, TN_PrintCharacteristics and TN_PrintAbility --
-- each string at the cell its routine writes to, all from
-- field.gen2RomTables.prismNotes133 (src/import/Gen2Parity133.lua).
--
-- The port keeps no caught data for a Gen 2 mon, so the time, place and
-- level rows take the branches the cartridge takes for an all-zero caught
-- word -- exactly what it shows for a traded mon.  The characteristic is
-- TN_PrintCharacteristics' own pick: the highest DV (HP's built from the
-- four low bits, ties to the earlier stat), Speed's row swapped by the OT
-- ID's bit 0, and the DV mod 5 choosing the line.  The ability is
-- CalcPartyMonAbility (src/battle/Gen2PrismAbilities133.lua).
local M = {}

local function isPrism()
  local ok, GV = pcall(require, "src.core.GameVersion")
  return ok and GV.get and GV.get() == "prism" or false
end

function M.tables(data)
  if not isPrism() then return nil end
  local f = type(data) == "table" and data.field
  local t = type(f) == "table" and type(f.gen2RomTables) == "table" and f.gen2RomTables.prismNotes133 or nil
  if type(t) ~= "table" or not t.pages then return nil end
  return t
end

function M.pages(game)
  local T = M.tables(game and game.data)
  return T and T.pages or nil
end

-- TN_PrintCharacteristics: (stat row 1..6, line 1..div)
function M.characteristic(mon, div)
  local d = type(mon.dvs) == "table" and mon.dvs or {}
  local atk, def, spd, spc = tonumber(d.attack) or 0, tonumber(d.defense) or 0, tonumber(d.speed) or 0,
    tonumber(d.special or d.spatk) or 0
  local e, b = 2, def
  if not (atk < def) then e, b = 1, atk end
  local hp = (atk % 2) * 8 + (def % 2) * 4 + (spd % 2) * 2 + (spc % 2)
  local l, h = 5, spc
  if not (spd < spc) then l, h = 4, spd end
  if b < h then e, b = l, h end
  if b < hp then e, b = 0, hp end
  if e == 4 and (tonumber(mon.otId) or 0) % 2 == 0 then e = 3 end
  return e + 1, (b % (div or 5)) + 1
end

local function drawText(Font, text, cell)
  if not (text and cell) then return end
  local y = cell.y * 8
  for line in (tostring(text):gsub("\v", "\n") .. "\n"):gmatch("(.-)\n") do
    Font.draw(line, cell.x * 8, y)
    y = y + 8
  end
end

function M.draw(menu)
  local game, mon = menu.game, menu.mon
  local T = M.tables(game.data)
  if not T then return end
  local Font = require("src.render.Font")
  love.graphics.setColor(0, 0, 0, 1)
  if T.tod then
    drawText(Font, T.tod.label, T.tod.labelCell)
    drawText(Font, T.tod.unknown, T.tod.cell)
  end
  if T.location then drawText(Font, T.location.unknown, T.location.cell) end
  if T.level then drawText(Font, T.level.unknown, T.level.cell) end
  if T.characteristics and T.charCell then
    local row, k = M.characteristic(mon, T.charDiv)
    local r = T.characteristics[row]
    drawText(Font, r and r[k], T.charCell)
  end
  local P = require("src.battle.Gen2PrismAbilities133")
  local id = P.abilityId(game.data, mon)
  local name = id and P.name(game.data, id)
  if name and T.abilityCell then drawText(Font, name, T.abilityCell) end
end

-- the four squares and the arrows, over the three the shared header drew
function M.drawIndicators(menu)
  local T = M.tables(menu.game.data)
  if not (T and T.squares) then return false end
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  g.rectangle("fill", 80, 40, 80, 18)
  local shade2 = 0.33
  for i, c in ipairs(T.squares) do
    local x, inset = c.x * 8, i == menu.page and 2 or 4
    g.setColor(shade2, shade2, shade2, 1)
    g.rectangle("fill", x + inset, c.y * 8 + inset, 16 - inset * 2, 16 - inset * 2)
    g.setColor(0, 0, 0, 1)
    g.rectangle("line", x + inset + 0.5, c.y * 8 + inset + 0.5, 16 - inset * 2 - 1, 16 - inset * 2 - 1)
  end
  local a = T.arrows or {}
  g.setColor(0, 0, 0, 1)
  if a[1] then local x, y = a[1].x * 8, a[1].y * 8 g.polygon("fill", x, y + 4, x + 6, y, x + 6, y + 8) end
  if a[2] then local x, y = a[2].x * 8, a[2].y * 8 g.polygon("fill", x + 6, y + 4, x, y, x, y + 8) end
  return true
end

-- the page squares' palette zones (P.zone over each 2x2 square)
function M.zones(game, out)
  local T = M.tables(game and game.data)
  if not (T and T.squares and T.pals) then return out end
  local P = require("src.render.PaletteFX")
  local keep = {}
  for i, z in ipairs(out) do if i <= 2 then keep[#keep + 1] = z end end
  for i, c in ipairs(T.squares) do
    local pal = T.pals[i]
    if pal then keep[#keep + 1] = P.zone(pal, c.x, c.y, c.x + 1, c.y + 1) end
  end
  for i = 6, #out do keep[#keep + 1] = out[i] end
  return keep
end

return M
