-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE POKEGEAR CLOCK CARD FROM THE CARTRIDGE'S OWN RUN (round 155).
--
-- field.gen2RomTables.gearClock155 (src/import/Gen2Screens155.lua): the card
-- as PokegearClock_Init leaves it -- ClockTilemapRLE, the SWITCH bubble, the
-- text box with the cartridge's own "press a button" line (Gold / Silver /
-- Crystal: "Press any button to exit."; the port printed "Press the A Button
-- to exit."), the palettes -- with the day and the time blanked, and each
-- card icon's 2 x 2 with and without its card.  The day name prints at the
-- first blanked cell of its row, the time (hours, ":" -- fixed, the
-- cartridge does not blink it -- minutes, A/P) at the first of its row.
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
  local T = R and R.gearClock155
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
local function bake(T, extra)
  images[T] = images[T] or {}
  local cache = images[T]
  if cache[extra] ~= nil then return cache[extra] or nil end
  cache.n = (cache.n or 0) + 1
  if cache.n > 16 then images[T] = { n = 1 } cache = images[T] end
  if not (love.image and love.image.newImageData) then return nil end
  local S = T.page
  local tm, at = codesOf(S.tm), codesOf(T.screenAt or S.at)
  for cell, code in extra:gmatch("(%d+)=(%d+)") do tm[tonumber(cell) + 1] = tonumber(code) end
  local cols = {}
  -- r157: the palettes the screen shows (wBGPals2, src/ui/Gen2Gear157.lua's
  -- run); the r155 snap's wBGPals1 left the text box white
  local pals = T.screenPals or S.pals
  for i = 1, 32 do
    local c = tableOf(pals, i)
    cols[i] = type(c) == "table" and { tableOf(c, 1) or 0, tableOf(c, 2) or 0, tableOf(c, 3) or 0 } or { 255, 255, 255 }
  end
  local img = love.image.newImageData(160, 144)
  for i = 0, 359 do
    local t, a = tm[i + 1] or 0x7F, at[i + 1] or 0
    local k = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
    local idx = tableOf(S.tiles, k)
    local px = pixelsOf(idx and tableOf(T.pool, idx))
    local pal = (a % 8) * 4
    local xf, yf = math.floor(a / 32) % 2 == 1, math.floor(a / 64) % 2 == 1
    for yy = 0, 7 do
      for xx = 0, 7 do
        local sx, sy = xf and 7 - xx or xx, yf and 7 - yy or yy
        local col = cols[pal + (px and px[sy * 8 + sx + 1] or 0) + 1]
        img:setPixel((i % 20) * 8 + xx, math.floor(i / 20) * 8 + yy, col[1] / 255, col[2] / 255, col[3] / 255, 1)
      end
    end
  end
  local out = love.graphics.newImage(img)
  out:setFilter("nearest", "nearest")
  cache[extra] = out
  return out
end

local ICON_COL = { MAP = 2, PHONE = 4, RADIO = 6 }

-- PokegearMenu's clock card; false when the import has no run
function M.draw(menu, hour, minute, day)
  local T = M.tables(menu.game)
  if not T then return false end
  -- only the two-line card (day, time); Polished's adds a time-of-day line
  -- this does not print yet
  local nRows = 0
  for _ in pairs(T.rows or {}) do nRows = nRows + 1 end
  if nRows ~= 2 or not tableOf(T.rows, 6) or not tableOf(T.rows, 8) then return false end
  local extra = {}
  local have = {}
  for _, card in ipairs(menu.cards or {}) do have[card.id] = true end
  for _, ic in pairs(T.icons or {}) do
    local cl = tableOf(ic, "cells") or {}
    local first = tonumber(tableOf(cl, 1))
    local id
    for name, col in pairs(ICON_COL) do if first and first % 20 == col then id = name end end
    local src = (id and have[id]) and tableOf(ic, "on") or tableOf(ic, "off")
    for k = 1, 4 do
      local c, v = tableOf(cl, k), tableOf(src, k)
      if c and v then extra[#extra + 1] = c .. "=" .. v end
    end
  end
  do
    local G = require("src.ui.Gen2Gear157").tables(menu.game)
    if G and type(G.clockBgp) == "table" and T.screenPals ~= G.clockBgp then
      T.screenPals = G.clockBgp
      if type(G.clockAt) == "string" and #G.clockAt == 720 then T.screenAt = G.clockAt end
      images[T] = nil
    end
  end
  local img = bake(T, table.concat(extra, ","))
  love.graphics.setColor(1, 1, 1, 1)
  if img then love.graphics.draw(img, 0, 0) end
  local Font = require("src.render.Font")
  love.graphics.setColor(0, 0, 0, 1)
  local dc = tonumber(tableOf(T.rows, 6)) or 126
  local tc = tonumber(tableOf(T.rows, 8)) or 166
  Font.draw(tostring(day or ""), (dc % 20) * 8, math.floor(dc / 20) * 8)
  local display = hour % 12
  if display == 0 then display = 12 end
  local tx, ty = (tc % 20) * 8, math.floor(tc / 20) * 8
  -- the first blanked cell is the hours' tens (blank before 10)
  Font.draw(string.format("%2d", display), tx, ty)
  Font.draw(string.format("%02d", minute), tx + 24, ty)
  Font.draw(hour < 12 and "A" or "P", tx + 48, ty)
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
