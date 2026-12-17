-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GEN 2 POKEDEX ENTRY PAGE FROM THE CARTRIDGE'S OWN RUN (round 155).
--
-- field.gen2RomTables.dexEntry155 (src/import/Gen2Screens155.lua): the page
-- as Pokedex_InitDexEntryScreen leaves it (frame, rule, HT / WT labels, the
-- PAGE AREA CRY PRNT row, palettes), plus BG column 20 -- the frame's right
-- edge, which DrawDexEntryScreenRightEdge writes one column past the screen
-- -- shown through the dex's hSCX scroll.  The mon's cells are drawn here at
-- the cells DisplayDexEntry prints to (pret's hlcoord values; the r155 kit
-- checks them per game):
--   name 9,3; kind 9,5; number after No. 4,8 (3 digits); when caught:
--   height feet ending 13,7 and inches 15,7, weight ending 16,9 ("%d.%d"),
--   the page box (the cartridge's own tiles), the text from 2,11 every other
--   row; the footprint (the cartridge's tiles, per species) at
--   Pokedex_DrawFootprint's cell; the pic bottom-aligned in the 7 x 7 well.
-- Nothing in this file holds cartridge data.
local M = {}

local function tableOf(T, k)
  if type(T) ~= "table" then return nil end
  local v = T[k]
  if v == nil then v = T[tostring(k)] end
  return v
end

function M.tables(game)
  local d = game and game.data
  local R = d and d.field and d.field.gen2RomTables
  local T = R and R.dexEntry155
  if type(T) ~= "table" or T.error or type(T.page) ~= "table" or type(T.pool) ~= "table" then return nil end
  return T
end

local function codesOf(h)
  local out = {}
  for i = 1, #(h or "") / 2 do out[i] = tonumber(h:sub(i * 2 - 1, i * 2), 16) or 0x7F end
  return out
end

local function pixelsOf(h)
  if type(h) ~= "string" or #h < 32 then return nil end
  local px = {}
  for y = 0, 7 do
    local lo = tonumber(h:sub(y * 4 + 1, y * 4 + 2), 16) or 0
    local hi = tonumber(h:sub(y * 4 + 3, y * 4 + 4), 16) or 0
    for x = 0, 7 do
      local b = 7 - x
      px[y * 8 + x + 1] = math.floor(lo / 2 ^ b) % 2 + (math.floor(hi / 2 ^ b) % 2) * 2
    end
  end
  return px
end

local images = setmetatable({}, { __mode = "k" })

-- 168 x 144: BG columns 0-20; `extra` = cell overrides, `foot` = the
-- footprint's four tiles (hex) for the footprint cells
local function bake(T, extra, foot)
  images[T] = images[T] or {}
  local key = extra .. "|" .. (foot or "")
  local cache = images[T]
  if cache[key] ~= nil then return cache[key] or nil end
  cache.n = (cache.n or 0) + 1
  if cache.n > 24 then images[T] = { n = 1 } cache = images[T] end
  if not (love.image and love.image.newImageData) then return nil end
  local S = T.page
  local tm, at = codesOf(S.tm), codesOf(S.at)
  for cell, code in extra:gmatch("(%d+)=(%d+)") do tm[tonumber(cell) + 1] = tonumber(code) end
  local cols = {}
  for i = 1, 32 do
    local c = tableOf(S.pals, i)
    cols[i] = type(c) == "table" and { tableOf(c, 1) or 0, tableOf(c, 2) or 0, tableOf(c, 3) or 0 } or { 255, 255, 255 }
  end
  local footAt = {}
  local fc = tonumber(T.footCell)
  if foot and fc then
    for k, off in ipairs({ 0, 1, 20, 21 }) do footAt[fc + off] = foot:sub((k - 1) * 32 + 1, k * 32) end
  end
  local img = love.image.newImageData(168, 144)
  local function paint(cx, cy, t, a, override)
    local k = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
    local idx = tableOf(S.tiles, k)
    local px = pixelsOf(override or (idx and tableOf(T.pool, idx)))
    local pal = (a % 8) * 4
    local xf, yf = math.floor(a / 32) % 2 == 1, math.floor(a / 64) % 2 == 1
    for yy = 0, 7 do
      for xx = 0, 7 do
        local sx, sy = xf and 7 - xx or xx, yf and 7 - yy or yy
        local col = cols[pal + (px and px[sy * 8 + sx + 1] or 0) + 1]
        img:setPixel(cx * 8 + xx, cy * 8 + yy, col[1] / 255, col[2] / 255, col[3] / 255, 1)
      end
    end
  end
  for i = 0, 359 do paint(i % 20, math.floor(i / 20), tm[i + 1] or 0x7F, at[i + 1] or 0, footAt[i]) end
  local E = T.edge or {}
  local et, ea = codesOf(E.tm), codesOf(E.at)
  for r = 0, 17 do paint(20, r, et[r + 1] or 0x7F, ea[r + 1] or 0) end
  local out = love.graphics.newImage(img)
  out:setFilter("nearest", "nearest")
  cache[key] = out
  return out
end

local function gen2Lines(text)
  local out = {}
  if not text then return out end
  for line in ((text:gsub("\v", "\n"):gsub("\f", "\n")) .. "\n"):gmatch("(.-)\n") do
    if line ~= "" then out[#out + 1] = line end
  end
  return out
end

-- DexEntryMenu's Gen 2 page; false when the import has no run
function M.draw(game, def, sprite, forceOwned, trueColor, state)
  local T = M.tables(game)
  if not T then return false end
  local Font = require("src.render.Font")
  local Strings = require("src.core.Strings")
  local PF = require("src.render.PaletteFX")
  local scx = tonumber(T.scx) or 0
  local page = (state and state.page) or 1
  local owned = forceOwned or (game.save.pokedex and game.save.pokedex.owned[def.id])
  local idx = tonumber(def.index) or tonumber(def.dex) or 0
  local extra = {}
  local PT = T.pageTiles
  if owned and type(PT) == "table" then
    local cellsP = tableOf(PT, "cells") or {}
    local codes = tableOf(PT, page) or tableOf(PT, 1) or {}
    for k, c in ipairs(cellsP) do
      local code = tableOf(codes, k)
      if code then extra[#extra + 1] = c .. "=" .. code end
    end
  end
  if state and state.cursor and T.cursorCode then
    local c = tableOf(T.cursorCells, state.cursor)
    if c then extra[#extra + 1] = c .. "=" .. T.cursorCode end
  end
  local foot = tableOf(T.foot, idx)
  local img = bake(T, table.concat(extra, ","), foot)
  love.graphics.setColor(1, 1, 1, 1)
  if img then love.graphics.draw(img, -scx, 0) end
  local pc = tonumber(T.picCell) or 21
  local px0, py0 = (pc % 20) * 8 - scx, math.floor(pc / 20) * 8
  -- the chrome in its own colours; the pic's well keeps the mon's zone
  pcall(PF.markTrueColor, 0, 0, 160, py0)
  pcall(PF.markTrueColor, 0, py0 + 56, 160, 144 - py0 - 56)
  pcall(PF.markTrueColor, 0, py0, math.max(0, px0), 56)
  pcall(PF.markTrueColor, px0 + 56, py0, 160 - px0 - 56, 56)
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", px0, py0, 56, 56)
  if sprite then
    local w, h = sprite:getDimensions()
    local n = math.floor(w / 8 + 0.5)
    local x, y = px0 + (n < 7 and 8 or 0), py0 + 56 - h
    love.graphics.draw(sprite, x, y)
    if trueColor then PF.markTrueColor(x, y, w, h) end
  end
  local e = def.dexEntry or {}
  Font.beginTint()
  love.graphics.setColor(1, 1, 1, 1)
  local function at(c, r, s) Font.draw(tostring(s), c * 8 - scx, r * 8) end
  local function right(c, r, s) s = tostring(s) Font.draw(s, (c + 1) * 8 - scx - Font.width(s), r * 8) end
  at(9, 3, def.name or "?")
  at(9, 5, e.kind or "?")
  local num = tonumber(def.dex) or idx
  local R = game.data.field.gen2RomTables
  local dn = R and R.stats155 and tableOf(R.stats155.dexNo, idx)
  if dn then num = tonumber(dn) or num end
  at(4, 8, ("%03d"):format(num))
  if owned and e.heightFt and T.metric then
    -- Prism: the cartridge's decimetres / hectograms (the import keeps feet /
    -- inches and tenths of a pound; one step of either is under one of the
    -- metric unit, so rounding back is exact)
    local dm = math.floor(((e.heightFt or 0) * 12 + (e.heightIn or 0)) / 3.937008 + 0.5)
    local hg = math.floor((e.weight or 0) / 2.204623 + 0.5)
    right(17, 7, ("%d.%d"):format(math.floor(dm / 10), dm % 10))
    right(17, 9, ("%d.%d"):format(math.floor(hg / 10), hg % 10))
  elseif owned and e.heightFt then
    right(13, 7, tostring(e.heightFt))
    at(15, 7, ("%02d"):format(e.heightIn or 0))
    local tenths = math.floor((e.weight or 0) + 0.5)
    right(16, 9, ("%d.%d"):format(math.floor(tenths / 10), tenths % 10))
  else
    right(13, 7, "?")
    at(15, 7, "??")
    right(16, 9, "???")
  end
  if owned then
    local lines = gen2Lines(e.text and game.data.text[e.text])
    if #lines > 0 then
      for i = 1, 3 do
        local line = lines[(page - 1) * 3 + i]
        if not line then break end
        at(2, 9 + i * 2, line)
      end
    else
      at(2, 11, Strings("Data unknown."))
    end
  end
  Font.endTint()
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
