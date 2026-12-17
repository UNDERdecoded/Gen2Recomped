-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GEN 2 POKEDEX MAIN SCREEN FROM THE CARTRIDGE'S OWN RUN (round 156).
--
-- field.gen2RomTables.dexList156 (src/import/Gen2Screens156.lua) is the
-- screen as `Pokedex` leaves it after its own frames: the listing window
-- (vBGMap1 from hWX) and the sidebar (vBGMap0 scrolled by hSCX), with the
-- listing's cells, the pic's well and the SEEN / OWN digits blanked.  This
-- fills them the way Pokedex_PrintListing / Pokedex_DrawMainScreenBG do,
-- in the cells the import found them in:
--   per row k (0-6): the name (or the dashes) at rows.name + k * step, the
--     caught ball at rows.ball + k * step, the number (three digits) at
--     rows.num + k * step in the modes that print one
--   SEEN / OWN: three digits ending at the seen / own cells
--   the cursor: the OAM the cartridge left with the cursor on that row;
--     the scroll bar: Pokedex_PutScrollbarOAM's y = top + pos * span / end
--   the pic: the mon's front pic in the well's palette (its shades: white,
--     light, dark, black), or the question mark's tiles on an unseen entry
-- The frame is drawn by src/render/Gen2Ppu156.lua.
-- Nothing in this file holds cartridge data.
local Ppu = require("src.render.Gen2Ppu156")
local tableOf, codesOf = Ppu.tableOf, Ppu.codes

local M = {}

function M.tables(game)
  local d = game and game.data
  local R = d and d.field and d.field.gen2RomTables
  local T = R and R.dexList156
  if type(T) ~= "table" or T.error or type(T.modes) ~= "table" or type(T.pool) ~= "table" then return nil end
  return T
end

-- the mon's front pic as shade indices (0 white .. 3 black), cached
local shadeCache = setmetatable({}, { __mode = "k" })
local function shades(game, id)
  local c = shadeCache[game.data]
  if not c then c = {} shadeCache[game.data] = c end
  if c[id] ~= nil then return c[id] or nil end
  c[id] = false
  local path = require("src.pokemon.Sprites").path(game.data, id, "front", { kind = "dex" })
  local ok, data = false, nil
  if path then ok, data = pcall(love.image.newImageData, path) end
  if not (ok and data) then return nil end
  local w, h = data:getDimensions()
  local lum, seen = {}, {}
  local px = {}
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local r, g, b, a = data:getPixel(x, y)
      -- (a clear pixel is the pic's white)
      local l = a < 0.5 and 1 or (r * 0.299 + g * 0.587 + b * 0.114)
      l = math.floor(l * 255 + 0.5) / 255
      px[y * w + x] = l
      if not seen[l] then seen[l] = true lum[#lum + 1] = l end
    end
  end
  table.sort(lum, function(a, b) return a > b end)
  local rank = {}
  for i, l in ipairs(lum) do rank[l] = math.min(3, i - 1) end
  -- (a pic with no white: its lightest shade is colour 1)
  if lum[1] and lum[1] < 0.95 then for l, r in pairs(rank) do rank[l] = math.min(3, r + 1) end end
  local out = { w = w, h = h, px = {} }
  for i, l in pairs(px) do out.px[i] = rank[l] end
  c[id] = out
  return out
end

local function put(map, cell, list)
  for k, v in ipairs(list) do map[cell + k - 1] = v end
end

local function digits(n, width, blank)
  local s = tostring(math.floor(n))
  local out = {}
  for k = 1, width - #s do out[#out + 1] = blank end
  for ch in s:gmatch("%d") do out[#out + 1] = 0xF6 + tonumber(ch) end
  return out
end

-- Pokedex_ListingHandleDPadInput (its rules, with the listing's height 7
-- and wDexListingEnd = the item count): UP / DOWN move the cursor and
-- scroll at the window's ends; LEFT / RIGHT (only when the listing is
-- taller than the window) move the scroll offset a page and keep the
-- cursor's row.  -> true (moved) / false (stayed); nil when no import
function M.nav(list, dir)
  if not M.tables(list.game) then return nil end
  local d, e = list.rows or 7, #list.items
  local cur, scroll = list.index - list.scroll - 1, list.scroll
  if dir == "up" then
    if cur > 0 then cur = cur - 1 elseif scroll > 0 then scroll = scroll - 1 else return false end
  elseif dir == "down" then
    if cur + 1 >= e then return false end
    if cur + 1 < d then cur = cur + 1
    elseif scroll + d < e then scroll = scroll + 1
    else return false end
  elseif dir == "left" or dir == "right" then
    if d >= e then return false end
    if dir == "left" then
      if scroll == 0 then return false end
      scroll = scroll >= d and scroll - d or 0
    else
      if d * 2 + scroll >= e then scroll = e - d else scroll = scroll + d end
    end
  else
    return nil
  end
  list.scroll, list.index = scroll, scroll + cur + 1
  return true
end

-- ListMenu:drawGen2Dex; false when the import has no run
function M.draw(list)
  local game = list.game
  local T = M.tables(game)
  if not T then return false end
  local Font = require("src.render.Font")
  local mode = game.save.dexMode or 0
  -- the mode's own screen (OLD moves the window and prints numbers)
  local L = tableOf(T.modes, mode) or tableOf(T.modes, 0)
  if type(L) ~= "table" or type(L.chrome) ~= "table" then return false end
  local C = L.chrome
  local rows = L.rows or {}
  local step = tonumber(rows.step) or 40
  local numOn = rows.num ~= nil
  local regionalPos = {}
  local ro = game.data.constants and game.data.constants.regionalOrder
  if type(ro) == "table" then for i, id in ipairs(ro) do regionalPos[id] = i end end
  local wtm, btm = codesOf(C.win.tm), codesOf(C.bg.tm)
  local keyParts = { mode, list.index, list.scroll }
  local dash = codesOf(L.dash)
  local dashL = {}
  for i = 0, #dash do if dash[i] then dashL[#dashL + 1] = dash[i] end end
  local dex = game.save.pokedex or { seen = {}, owned = {} }
  for k = 0, (list.rows or 7) - 1 do
    local i = list.scroll + k + 1
    local entry = list.items[i]
    if not entry then break end
    local id = entry.value
    local def = id and game.data.pokemon[id]
    local nameCell = tonumber(rows.name) + k * step
    if def then
      local cs = Font.encode(def.name or "?")
      local o = {}
      for n = 1, math.min(10, #cs) do o[n] = cs[n] end
      put(wtm, nameCell, o)
      if dex.owned[id] then wtm[tonumber(rows.ball) + k * step] = tonumber(L.ball) end
    else
      put(wtm, nameCell, dashL)
    end
    if numOn and rows.num then
      -- the listing's own position (NEW / OLD), the mon's number in A to Z
      local n = i
      if mode == 2 and def then
        n = regionalPos[id] or tonumber(def.dex) or i
      end
      put(wtm, tonumber(rows.num) + k * step, digits(n, 3, 0xF6))
    end
    keyParts[#keyParts + 1] = tostring(id) .. (dex.owned[id or ""] and "*" or "")
  end
  -- SEEN / OWN
  local counts = list.gen2Dex or {}
  local blankB = L.seen and btm[tonumber(L.seen) - 2] or 0x7F
  if L.seen then put(btm, tonumber(L.seen) - 2, digits(counts.seen or 0, 3, blankB)) end
  if L.own then put(btm, tonumber(L.own) - 2, digits(counts.owned or 0, 3, blankB)) end
  keyParts[#keyParts + 1] = (counts.seen or 0) .. "/" .. (counts.owned or 0)
  -- the cursor (the OAM of its row, the scroll bar out) and the scroll bar
  local bar = T.bar
  local row = list.index - list.scroll - 1
  local rec = tableOf(L.cursor, row)
  local oam, hasBar = {}, false
  local h = rec and rec.oam or ""
  for n = 0, #h / 8 - 1 do
    local y = tonumber(h:sub(n * 8 + 1, n * 8 + 2), 16)
    local x = tonumber(h:sub(n * 8 + 3, n * 8 + 4), 16)
    local t = tonumber(h:sub(n * 8 + 5, n * 8 + 6), 16)
    local a = tonumber(h:sub(n * 8 + 7, n * 8 + 8), 16)
    if not (bar and t == tonumber(bar.tile) and x == tonumber(bar.x)) then oam[#oam + 1] = { y, x, t, a }
    else hasBar = true end
  end
  -- (OLD mode's cursor routine puts no scroll bar: only where the
  -- cartridge's run had one)
  if bar and hasBar and #list.items > 0 then
    local endN, pos = #list.items, list.index - 1
    local b = pos == endN - 1 and tonumber(bar.span) or math.floor(pos * tonumber(bar.span) / endN)
    -- (the bar is the last OAM entry the routine writes)
    oam[#oam + 1] = { tonumber(bar.top) + b, tonumber(bar.x), tonumber(bar.tile), tonumber(bar.attr) or 0 }
  end
  local item = list.items[list.index]
  local sel = item and item.value
  keyParts[#keyParts + 1] = "sel" .. tostring(sel)
  local key = table.concat(keyParts, ",")
  local img = Ppu.image(list, key, function()
    local data = Ppu.render({
      bg = { tm = btm, at = codesOf(C.bg.at), cols = 32 }, win = { tm = wtm, at = codesOf(C.win.at), cols = 20 },
      tiles = T.tiles, pool = T.pool, bgp = C.bgp, obp = C.obp, oam = oam,
      scx = tonumber(L.scx) or 0, scy = tonumber(L.scy) or 0, wx = tonumber(L.wx) or 167, wy = tonumber(L.wy) or 0,
      lcdc = tonumber(T.lcdc) or 0xE3 })
    -- the pic in its well (BG cells, so behind the window and SCX-shifted)
    local pc = tonumber(T.pic)
    if pc then
      local x0, y0 = (pc % 20) * 8 - (tonumber(L.scx) or 0), math.floor(pc / 20) * 8
      local pa = tonumber(L.picAttr) or 1
      local cols = Ppu.palList(C.bgp)
      local base = (pa % 8) * 4
      local winX = (tonumber(L.wx) or 167) - 7
      local function dot(x, y, c, P)
        local X, Y = x0 + x, y0 + y
        if X >= 0 and X < math.min(160, winX) and Y >= 0 and Y < 144 then
          local col = P[base + c + 1]
          data:setPixel(X, Y, col[1], col[2], col[3], 1)
        end
      end
      local S = sel and shades(game, sel)
      if S then
        local n = math.floor(S.w / 8 + 0.5)
        local ox, oy = n < 7 and 8 or 0, 56 - S.h
        for y = 0, 55 do for x = 0, 55 do
          local sx, sy = x - ox, y - oy
          local c = (sx >= 0 and sx < S.w and sy >= 0 and sy < S.h) and S.px[sy * S.w + sx] or 0
          dot(x, y, c or 0, cols)
        end end
      elseif type(T.question) == "table" then
        local Q = Ppu.palList(T.questionPals or C.bgp)
        for r = 0, 6 do for c = 0, 6 do
          local px = Ppu.pixelsOf(tableOf(T.question, r * 7 + c + 1))
          for y = 0, 7 do for x = 0, 7 do dot(c * 8 + x, r * 8 + y, px and px[y * 8 + x + 1] or 0, Q) end end
        end end
      end
    end
    return data
  end)
  if not img then return false end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, 0, 0)
  pcall(require("src.render.PaletteFX").markTrueColor, 0, 0, 160, 144)
  return true
end

return M
