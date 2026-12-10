-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 140: THE BATTLE HUD AT THE CARTRIDGE'S OWN CELLS
-- (field.gen2RomTables.hud140, src/import/Gen2Parity140.lua).
--
-- POLISHED CRYSTAL draws a HUD of its own design, and the Crystal layout the
-- port drew over it was wrong almost everywhere: an "HP" box and a thin bar
-- one column right of Crystal's on the player side and one left on the foe's,
-- the HP numbers one column right with the slash glyph Polished keeps at a
-- code the text charmap does not name (it printed nothing), an "XP" box with
-- a left-to-right exp bar, coloured status icons beside the level instead of
-- a status word over it, a gender glyph and a shiny star, no underline rules
-- or corner ticks at all -- and the bar sheet itself had been cut ink-only,
-- so the fill came out the same black (white over a world backdrop) as its
-- frame.  M.enemy / M.player draw all of it from the imported tables and
-- answer true; every other cartridge answers false and keeps its path.
--
-- GOLD / SILVER / CRYSTAL / PRISM: M.enemyText / M.playerLevel put the level,
-- status word and gender glyph at the cells PrintPlayerHUD / DrawEnemyHUD
-- write (the foe's level sat at pokered's column 4, two left of Gen 2's, and
-- no Gen 2 HUD drew the gender glyph).
local Font = require("src.render.Font")

local M = {}

local function tables(data)
  local f = data and data.field
  local t = f and f.gen2RomTables and f.gen2RomTables.hud140
  return type(t) == "table" and t or nil
end
M.tables = tables

function M.polished(data)
  local t = tables(data)
  local P = t and t.polished
  return type(P) == "table" and P.sheet and P.bar and P.exp and P.player and P.enemy and P or nil
end

-- ------------------------------------------------------------ the sheets
local function bytesOf(hex)
  local b = {}
  for i = 1, #hex - 1, 2 do b[#b + 1] = tonumber(hex:sub(i, i + 1), 16) or 0 end
  return b
end

-- DMG greys for shades 0-3 (the HUD sheets' own encoding; shade 0 clear)
local GREY = { [0] = 1, 2 / 3, 1 / 3, 0 }

-- a strip of 2bpp tiles -> ImageData; colours[shade] = {r,g,b} 0-255 or nil
-- for the grey; shade 0 is transparent unless `paper` is set
local function strip(hex, colours, paper)
  if not (love and love.image and love.image.newImageData) then return nil end
  local b = bytesOf(hex)
  local n = math.floor(#b / 16)
  if n < 1 then return nil end
  local img = love.image.newImageData(n * 8, 8)
  for t = 0, n - 1 do
    for y = 0, 7 do
      local lo, hi = b[t * 16 + y * 2 + 1] or 0, b[t * 16 + y * 2 + 2] or 0
      for x = 0, 7 do
        local bit = 2 ^ (7 - x)
        local s = math.floor(lo / bit) % 2 + (math.floor(hi / bit) % 2) * 2
        local c = colours and colours[s]
        local a = (s == 0 and not paper) and 0 or 1
        if c then
          img:setPixel(t * 8 + x, y, c[1] / 255, c[2] / 255, c[3] / 255, a)
        else
          img:setPixel(t * 8 + x, y, GREY[s], GREY[s], GREY[s], a)
        end
      end
    end
  end
  return img, n
end

local cache = {}
local function sheetFor(P, paintName, colours)
  local key = P.sheet.gfx:sub(1, 32) .. "|" .. tostring(paintName)
  local hit = cache[key]
  if hit ~= nil then return hit or nil end
  local ok, img, n = pcall(strip, P.sheet.gfx, colours and {
    [0] = colours[1], colours[2], colours[3], colours[4] } or nil)
  if not (ok and img) then cache[key] = false return nil end
  local image = love.graphics.newImage(img)
  image:setFilter("nearest", "nearest")
  local quads = {}
  for i = 0, n - 1 do quads[i] = love.graphics.newQuad(i * 8, 0, 8, 8, n * 8, 8) end
  hit = { image = image, quads = quads }
  cache[key] = hit
  return hit
end

function M.invalidate() cache = {} end
pcall(function() require("src.render.Assets").register(M.invalidate) end)

-- one tile of Polished's HUD block by its VRAM code
local function tile(P, code, cx, cy, paint)
  local s = sheetFor(P, paint and paint.name, paint and paint.colors)
  if not s then return end
  local q = s.quads[code - P.sheet.base]
  if not q then return end
  local r, g, b, a = love.graphics.getColor()
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(s.image, q, cx * 8, cy * 8)
  love.graphics.setColor(r, g, b, a)
end
M._tile = tile

-- ------------------------------------------------------------ helpers
local function shownHP(b)
  local shown = b.shownHP or b.mon.hp
  if shown > b.mon.hp then return math.ceil(shown) end
  return math.floor(shown)
end

local function glyphCount(s)
  local ok, parts = pcall(Font.split, s)
  return ok and type(parts) == "table" and #parts or #tostring(s)
end

-- the colour pick GetHPPal makes, as the port's palette names
local function barPaint(battle, px, tiles)
  local PaletteFX = require("src.render.PaletteFX")
  local geo = require("src.render.HudTiles").geometry()
  local seg = tiles or geo.hpBarTiles
  local green = math.ceil(geo.hpBarGreenPixels * seg / geo.hpBarTiles)
  local yellow = math.ceil(geo.hpBarYellowPixels * seg / geo.hpBarTiles)
  local name = px >= green and "GREENBAR" or px >= yellow and "YELLOWBAR" or "REDBAR"
  local colors = PaletteFX.pal(battle.data, name)
  return colors and { name = name, colors = colors } or nil
end

local function genderCode(battle, mon, G)
  if not G then return nil end
  local ok, g = pcall(require("src.pokemon.Pokemon").genderOf, battle.data, mon)
  if not ok then return nil end
  if g == "male" then return G.male end
  if g == "female" then return G.female end
  return nil
end

local function isShiny(mon)
  local ok, v = pcall(require("src.pokemon.Pokemon").isShiny, mon)
  return ok and v == true
end

-- DrawBattleHPBar: label pair, `tiles` segments, end tile
local function hpBar(P, battle, cell, hp, maxHP, grayFill)
  local B = P.bar
  local tiles = B.tiles or 6
  local px = 0
  if maxHP > 0 and hp > 0 then px = math.max(1, math.floor(hp * tiles * 8 / maxHP)) end
  local paint = (not grayFill) and barPaint(battle, px, tiles) or nil
  tile(P, B.label[1], cell.x, cell.y, paint)
  tile(P, B.label[2], cell.x + 1, cell.y, paint)
  for i = 0, tiles - 1 do
    local seg = math.min(8, math.max(0, px - i * 8))
    local code = seg >= 8 and B.full or (seg == 0 and B.empty or B.partial + seg)
    tile(P, code, cell.x + 2 + i, cell.y, paint)
  end
  tile(P, B.endTile, cell.x + 2 + tiles, cell.y, paint)
  return px
end

-- PrintLevel: the "Lv" glyph then the number left-aligned; at 100 the three
-- digits start ON the glyph's cell
local function level(P, cell, n)
  if not cell then return end
  love.graphics.setColor(0, 0, 0, 1)
  if n >= 100 then
    Font.draw(tostring(n), cell.x * 8, cell.y * 8)
  else
    if P and P.lv then Font.drawCode(P.lv, cell.x * 8, cell.y * 8) end
    Font.draw(tostring(n), (cell.x + 1) * 8, cell.y * 8)
  end
end

-- the status icon index GetStatusConditionIndex picks (0 = none)
local function statusIndex(P, battle, side)
  local I = P.icons
  if not (I and I.order) then return 0 end
  local mon = side.mon
  local st = side.shownStatus or mon.status
  if not st or st == "" then
    if mon.hp == 0 and I.order.fnt then return I.order.fnt end
    return 0
  end
  local s = tostring(st):lower()
  local key = s:find("tox") and "tox" or s:find("psn") and "psn" or s:find("poison") and "psn"
    or s:find("par") and "par" or s:find("slp") and "slp" or s:find("sleep") and "slp"
    or s:find("brn") and "brn" or s:find("burn") and "brn" or s:find("frz") and "frz"
    or s:find("freeze") and "frz" or s:find("fnt") and "fnt" or nil
  -- a badly poisoned battler carries its toxic counter (BattleState)
  if key == "psn" and side.toxicCounter then key = "tox" end
  return key and I.order[key] or 0
end

-- the two icon tiles, in the colour the palette write gives that shade
local iconCache = {}
local function iconImage(P, which, index)
  local I = P.icons
  local key = which .. index
  local hit = iconCache[key]
  if hit ~= nil then return hit or nil end
  local hex = I[which]
  local shade = which == "player" and I.playerShade or I.enemyShade
  local col = I.colors and (I.colors[index] or I.colors[tostring(index)])
  if not (hex and col) then iconCache[key] = false return nil end
  local part = hex:sub(index * 64 + 1, index * 64 + 64)
  local colours = { [0] = { 255, 255, 255 }, [3] = { 0, 0, 0 } }
  colours[shade or 1] = col
  local ok, img = pcall(strip, part, colours, true)
  if not (ok and img) then iconCache[key] = false return nil end
  local image = love.graphics.newImage(img)
  image:setFilter("nearest", "nearest")
  iconCache[key] = image
  return image
end

-- status icons are BG tiles in their own CGB palette: drawn after the zone
-- pass (M.afterZone) so the shade remap does not take their colour away
local function statusIcon(P, battle, side, which, cell)
  if not (cell and P.icons) then return end
  local idx = statusIndex(P, battle, side)
  if idx == 0 then return end
  local entry = { which = which, index = idx, x = cell.x * 8, y = cell.y * 8 }
  if battle.deferBalls ~= nil or battle.colorFxReady then
    battle.hud140Icons = battle.hud140Icons or {}
    table.insert(battle.hud140Icons, entry)
  else
    local img = iconImage(P, which, idx)
    if img then
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(img, entry.x, entry.y)
    end
  end
end

function M.afterZone(battle, sx, sy)
  local list = battle and battle.hud140Icons
  if not list then return end
  battle.hud140Icons = nil
  local P = M.polished(battle.data)
  if not P then return end
  love.graphics.push()
  love.graphics.translate(sx or 0, sy or 0)
  love.graphics.setColor(1, 1, 1, 1)
  for _, e in ipairs(list) do
    local img = iconImage(P, e.which, e.index)
    if img then love.graphics.draw(img, e.x, e.y) end
  end
  love.graphics.pop()
end

-- ------------------------------------------------------------ Polished sides
function M.enemy(battle, grayFill)
  local P = M.polished(battle.data)
  if not P then return false end
  local T = tables(battle.data)
  local S = T.enemy or {}
  local side = battle.enemy
  local mon = side.mon
  love.graphics.setColor(0, 0, 0, 1)
  local name = S.name or { x = 1, y = 0 }
  Font.draw(side.name, name.x * 8, name.y * 8)
  -- the caught-before ball (wild battles, a species already caught)
  if P.caught and battle.kind ~= "trainer" and battle.kind ~= "link" then
    local ok, caught = pcall(function()
      local dex = battle.game and battle.game.save and battle.game.save.pokedex
      local c = dex and (dex.caught or dex.owned)
      return type(c) == "table" and (c[mon.species] == true or c[mon.dexNumber or -1] == true)
    end)
    if ok and caught then tile(P, P.caught.code, P.caught.x, P.caught.y) end
  end
  statusIcon(P, battle, side, "enemy", P.enemy.statusIcon)
  level(P, S.level, mon.level)
  local g = genderCode(battle, mon, S.gender)
  if g and S.gender then tile(P, g, S.gender.cell.x, S.gender.cell.y) end
  if P.enemyShiny and isShiny(mon) then tile(P, P.enemyShiny.code, P.enemyShiny.x, P.enemyShiny.y) end
  hpBar(P, battle, P.enemy.bar, shownHP(side), mon.stats.hp, grayFill)
  return true
end

function M.player(battle, grayFill)
  local P = M.polished(battle.data)
  if not P then return false end
  local T = tables(battle.data)
  local S = T.player or {}
  local side = battle.player
  local mon = side.mon
  love.graphics.setColor(0, 0, 0, 1)
  local name = S.name or { x = 11, y = 7 }
  local nx = name.x
  if S.longNameShift and glyphCount(side.name) >= 10 then nx = nx + S.longNameShift end
  Font.draw(side.name, nx * 8, name.y * 8)
  statusIcon(P, battle, side, "player", P.player.statusIcon)
  level(P, S.level, side.hudLevel139 or mon.level)
  local g = genderCode(battle, mon, S.gender)
  if g and S.gender then tile(P, g, S.gender.cell.x, S.gender.cell.y) end
  if P.playerShiny and isShiny(mon) then tile(P, P.playerShiny.code, P.playerShiny.x, P.playerShiny.y) end
  local stats = side.hudStats139 or mon.stats
  local hp = shownHP(side)
  hpBar(P, battle, P.player.bar, hp, stats.hp, grayFill)
  -- DrawPlayerHP: the bar's cell + numOffset, digits / slash / digits
  local B = P.bar
  local at = P.player.bar.y * 20 + P.player.bar.x + (B.numOffset or 21)
  local nx2, ny2 = at % 20, math.floor(at / 20)
  local d = B.digits or 3
  love.graphics.setColor(0, 0, 0, 1)
  Font.draw(("%" .. d .. "d"):format(hp), nx2 * 8, ny2 * 8)
  Font.drawCode(B.slash, (nx2 + d) * 8, ny2 * 8)
  Font.draw(("%" .. d .. "d"):format(stats.hp), (nx2 + d + 1) * 8, ny2 * 8)
  -- the fixed tiles (the XP box, the bar's end)
  for _, f in ipairs(P.player.fixed or {}) do tile(P, f.code, f.x, f.y) end
  -- PlaceExpBar, left to right
  local E = P.exp
  local px = M.expPixels(battle, mon, E.tiles)
  if battle.expShown then
    -- the bar animation counts in the cartridge-width pixels HudTiles uses
    local geo = require("src.render.HudTiles").geometry()
    px = math.floor(battle.expShown * E.tiles / geo.expBarTiles)
  end
  local paint
  if not grayFill then
    local colors = require("src.render.PaletteFX").pal(battle.data, "EXPBAR")
    if colors then paint = { name = "EXPBAR", colors = colors } end
  end
  for i = 0, E.tiles - 1 do
    local seg = math.min(8, math.max(0, px - i * 8))
    local code = seg >= 8 and E.full or (seg == 0 and E.empty or E.partial + seg)
    tile(P, code, P.player.exp.x + i, P.player.exp.y, paint)
  end
  return true
end

function M.expPixels(battle, mon, tiles)
  local data = battle.data
  local def = data.pokemon and data.pokemon[mon.species]
  if not def then return 0 end
  local Growth = require("src.pokemon.Growth")
  local base = Growth.expForLevel(def.growthRate, mon.level, data.growth_rates)
  local nxt = Growth.expForLevel(def.growthRate, mon.level + 1, data.growth_rates)
  local span = nxt - base
  if span <= 0 then return 0 end
  local into = math.min(span, math.max(0, (mon.exp or 0) - base))
  return math.floor(into * tiles * 8 / span)
end

-- the party-icon HUD borders (DrawPlayer/EnemyPartyIconHUDBorder)
function M.border(battle, which)
  local P = M.polished(battle.data)
  local B = P and P.borders and P.borders[which]
  if not B then return false end
  local run = P.borders.run or 8
  local x, y = B.x, B.y
  tile(P, B.tiles[1], x, y)
  for _ = 1, run do x = x + B.step tile(P, B.tiles[2], x, y) end
  x = x + B.step tile(P, B.tiles[3], x, y)
  x = x + B.step tile(P, B.tiles[4], x, y)
  return true
end

-- the exp row's attribute zone (and the gender / caught cells that share
-- its palette): Polished's bar is its own width, at its own column
function M.zones()
  local data = require("src.core.Data")
  local P = M.polished(data)
  if not P then return nil end
  -- round 141: the cartridge's own attribute boxes when the import has them
  local okA, z141 = pcall(require("src.battle.Gen2Hud141").zones, data)
  if okA and z141 then return z141 end
  local T = tables(data)
  local out = { { pal = 4, P.player.exp.x, P.player.exp.y, P.player.exp.x + P.exp.tiles - 1, P.player.exp.y } }
  for _, S in ipairs({ T.player, T.enemy }) do
    local c = S and S.gender and S.gender.cell
    if c then out[#out + 1] = { pal = 4, c.x, c.y, c.x, c.y } end
  end
  if P.caught then out[#out + 1] = { pal = 4, P.caught.x, P.caught.y, P.caught.x, P.caught.y } end
  return out
end

-- ------------------------------------------------------------ GSC / Prism
-- the foe's name / level / status / gender at DrawEnemyHUD's cells
function M.enemyText(battle)
  local T = tables(battle.data)
  local S = T and T.enemy
  if not (S and S.level and S.name) then return false end
  local side = battle.enemy
  local mon = side.mon
  love.graphics.setColor(0, 0, 0, 1)
  -- no centring: Gen 2's call where pokered had CenterMonName is
  -- Battle_DummyFunction, a bare `ret`
  Font.draw(side.name, S.name.x * 8, S.name.y * 8)
  local gcode = genderCode(battle, mon, S.gender)
  M.levelAndStatus(battle, S, side, mon.level, gcode)
  if gcode then Font.drawCode(gcode, S.gender.cell.x * 8, S.gender.cell.y * 8) end
  return true
end

-- PlaceStatusString / PrintLevel.  Where the status word has a cell of its
-- own (Prism: `ld hl, status / predef / ld hl, level / call PrintLevel`, no
-- branch between) both are printed; where it shares the level's cell (GSC:
-- `ret nz` / `jr nz, .skip_level` after the predef) the word replaces the
-- level.  A genderless mon's level moves one tile left where the routine says
-- so (`cp $7F / jr nz / dec hl`).
function M.levelAndStatus(battle, S, side, lvl, gcode)
  love.graphics.setColor(0, 0, 0, 1)
  local st = S.status or S.level
  local own = st and S.level and (st.x ~= S.level.x or st.y ~= S.level.y)
  if side.shownStatus then
    Font.draw(battle:statusLabel({ status = side.shownStatus }), st.x * 8, st.y * 8)
    if not own then return end
  end
  local lv = S.level
  local x = lv.x
  if not gcode and S.genderlessShift then x = x + S.genderlessShift end
  require("src.render.HudTiles").tile(0x6E, x * 8, lv.y * 8)
  Font.draw(tostring(lvl), (x + 1) * 8, lv.y * 8)
end

-- the foe's bar where DrawEnemyHUD puts it, when the bar routine leads with
-- a bracket tile (Prism): the bracket, then the label pair and the bar one
-- column on, and no rules under it -- Prism's third row is the level, gender
-- and status line, not Crystal's underline
function M.enemyBar(battle, barData, grayFill)
  local T = tables(battle.data)
  local S = T and T.enemy
  if not (S and S.bar and S.barLead == 1) or M.polished(battle.data) then return false end
  local HudTiles = require("src.render.HudTiles")
  HudTiles.tile(0x73, S.bar.x * 8, S.bar.y * 8)
  HudTiles.drawHPBar(barData, S.bar.x + 1, S.bar.y,
    { hp = shownHP(battle.enemy), stats = battle.enemy.mon.stats }, nil, grayFill)
  return true
end

-- the player's level or status word at PrintPlayerHUD's cells
function M.playerLevel(battle)
  local T = tables(battle.data)
  local S = T and T.player
  if not (S and S.level) or M.polished(battle.data) then return false end
  local side = battle.player
  local gcode = genderCode(battle, side.mon, S.gender)
  M.levelAndStatus(battle, S, side, side.hudLevel139 or side.mon.level, gcode)
  -- PrintPlayerHUD's gender glyph
  if gcode then
    love.graphics.setColor(0, 0, 0, 1)
    Font.drawCode(gcode, S.gender.cell.x * 8, S.gender.cell.y * 8)
  end
  return true
end

-- the player's name at PrintPlayerHUD's cell (uncentred, as above)
function M.playerName(battle)
  local T = tables(battle.data)
  local S = T and T.player
  if not (S and S.name) or M.polished(battle.data) then return false end
  love.graphics.setColor(0, 0, 0, 1)
  Font.draw(battle.player.name, S.name.x * 8, S.name.y * 8)
  return true
end

-- (round 141: the unused playerExtras is gone -- playerLevel draws the glyph)

return M
