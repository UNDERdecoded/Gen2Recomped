-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 145: THE SAVE BOX.
--
-- START -> SAVE runs DisplayNormalContinueData before it asks: a box (the
-- MenuHeader Continue_LoadMenuHeader picks -- with the Pokedex row once the
-- player has one, without it before -- moved by the offset the save path
-- loads into de) holding the labels PlaceVerticalMenuItems prints and the
-- name, badge count, Pokedex count and play time beside them, and the box
-- stays up while the question is asked and while the game saves.  The port
-- printed the same facts as a page of the question's own text box, in
-- Crystal's capitals on every cartridge ("POKeDEX" on Prism, where the box
-- says "Pokedex").  Everything placed here is field.gen2RomTables.saveInfo145
-- (src/import/Gen2Parity145.lua).  Nothing here holds cartridge data.
local Font = require("src.render.Font")
local Strings = require("src.core.Strings")

local M = {}

function M.tables(game)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.saveInfo145
  return type(T) == "table" and T.dex and T.offset and T or nil
end

local function hasDex(game)
  local ok, v = pcall(function() return require("src.script.Flags").hasPokedex(game.save) end)
  return ok and v and true or false
end

local function countOwned(save)
  local n = 0
  for _ in pairs(save.pokedex and save.pokedex.owned or {}) do n = n + 1 end
  return n
end

-- PrintNum without PRINTNUM_LEFTALIGN: right-aligned in `digits` cells
local function num(v, col, row, digits, zeros)
  local s = tostring(math.max(0, math.floor(v)))
  digits = tonumber(digits) or #s
  if #s > digits then s = s:sub(-digits) end
  if zeros then s = string.rep("0", digits - #s) .. s end
  Font.draw(s, (col + digits) * 8 - Font.width(s), row * 8)
end

-- what the box shows now
function M.layout(game)
  local T = M.tables(game)
  if not T then return nil end
  local dex = hasDex(game)
  local h = (dex or not T.noDex) and T.dex or T.noDex
  local x1, y1 = T.offset.x, T.offset.y
  return T, h, dex, x1, y1, x1 + (h.x2 - h.x1), y1 + (h.y2 - h.y1)
end

function M.draw(game)
  local T, h, dex, x1, y1, x2, y2 = M.layout(game)
  if not T then return end
  local save = game.save or {}
  Font.drawBox(x1, y1, x2 - x1 + 1, y2 - y1 + 1)
  love.graphics.setColor(0, 0, 0, 1)
  -- GetMenuTextStartCoord: one in, one down (two without NO_TOP_SPACING)
  local lx = x1 + 1
  local ly = y1 + 1 + (((h.dataFlags or 0) % 0x80 >= 0x40) and 0 or 1)
  local name = tostring(save.player and save.player.name or "")
  for i, row in ipairs(h.rows or {}) do
    local s = tostring(row):gsub("{RAM:wPlayerName}", function() return name end):gsub("{PLAYER}", function() return name end)
    Font.draw(s, lx * 8, (ly + (i - 1) * 2) * 8)
  end
  if T.name then Font.draw(name, (x1 + T.name.dx) * 8, (y1 + T.name.dy) * 8) end
  local badges = 0
  pcall(function() badges = require("src.inventory.Badges").count(game.data, save) end)
  if T.badges then num(badges, x1 + T.badges.dx, y1 + T.badges.dy, T.badges.digits) end
  if dex and T.dexCount then num(countOwned(save), x1 + T.dexCount.dx, y1 + T.dexCount.dy, T.dexCount.digits) end
  local tm = T.time
  if tm then
    local t = 0
    pcall(function() t = math.floor(require("src.core.SaveData").playSeconds(save)) end)
    local hc, row = x1 + tm.dx, y1 + tm.dy
    local digits = tonumber(tm.digits) or 3
    num(math.floor(t / 3600), hc, row, digits)
    -- r158: the cartridge's own separator glyph (src/ui/Gen2Save158.lua)
    local okS, drew = pcall(require("src.ui.Gen2Save158").drawSep, game, (hc + digits) * 8, row * 8)
    if not (okS and drew) then Font.draw(tm.sep or ":", (hc + digits) * 8, row * 8) end
    num(math.floor(t / 60) % 60, hc + digits + 1, row, tm.minDigits or 2, true)
  end
  love.graphics.setColor(1, 1, 1, 1)
end

-- START -> SAVE: the box, the question under it, the save; true when handled
function M.ask(game)
  if not M.tables(game) then return false end
  local TextBox = require("src.render.TextBox")
  local panel = { isOpaque = false, saveInfo145 = true }
  function panel.draw() M.draw(game) end
  function panel.update() end
  local function drop()
    local st = game.stack.states or {}
    for i = #st, 1, -1 do
      if st[i] == panel then table.remove(st, i) return end
    end
  end
  game.stack:push(panel)
  -- r146: the cartridge's own question, YES/NO spot and save lines (src/ui/Gen2SaveAsk146.lua)
  do
    local okA, done = pcall(require("src.ui.Gen2SaveAsk146").ask, game, panel, drop)
    if okA and done then return true end
    if not okA then print("[save146] " .. tostring(done)) end
  end
  game.stack:push(TextBox.new(game, Strings("Would you like to\nSAVE the game?"), nil, {
    choice = function(yes)
      if not yes then drop() return end
      -- "Now saving..." beat before the write, then the saved line + SFX_SAVE
      game.stack:push(TextBox.new(game, Strings("Now saving..."), function()
        game:writeSave()
        require("src.core.Sound").play(game.data, "Save")
        game.stack:push(TextBox.new(game,
          Strings("%s saved\nthe game!", game.save.player.name or "RED"), drop))
      end))
    end,
  }))
  return true
end

return M
