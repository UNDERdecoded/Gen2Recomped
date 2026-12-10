-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 138: THE BUY SCREEN'S LEFT COLUMN.
--
-- BuyMenu_InitGFX decompresses the shop art into VRAM and writes a five-cell
-- column of it down the left (BuyLeftColumnTilemapString); the middle of that
-- column is a 3x3 window onto the tiles _UpdateItemIcon decompresses the
-- highlighted item's icon into, every time the cursor moves (the menu's
-- third function).  _CGB_BuyMenu paints the screen with the mart's palettes
-- (Blue Card and Battle Tower marts have their own), a column of palette 2
-- where the cursor runs, and palette 7 under the icon, which
-- LoadIconPaletteFromHL fills from the item's two colours and black.  The
-- Exp. Candy mart does the same from ExpCandyIconPointers and its one
-- palette.  Every tile, colour and cell here is
-- field.gen2RomTables.polished138 (src/import/Gen2Parity138.lua); nothing in
-- this file holds cartridge data.
local M = {}

local function tables(data)
  local f = data and data.field
  local P = f and f.gen2RomTables and f.gen2RomTables.polished138
  return type(P) == "table" and P.martArt and P.martArt.cells and P or nil
end
M.tables = tables

-- a hex string of 2bpp tiles -> { [tile] = {64 colour indices} }
local function tilesOf(hex)
  local bytes = {}
  for i = 1, #hex - 1, 2 do bytes[#bytes + 1] = tonumber(hex:sub(i, i + 1), 16) or 0 end
  local out = {}
  for t = 0, math.floor(#bytes / 16) - 1 do
    local px = {}
    for y = 0, 7 do
      local lo, hi = bytes[t * 16 + y * 2 + 1] or 0, bytes[t * 16 + y * 2 + 2] or 0
      for x = 0, 7 do
        local bit = 7 - x
        local l = math.floor(lo / 2 ^ bit) % 2
        local h = math.floor(hi / 2 ^ bit) % 2
        px[y * 8 + x + 1] = l + h * 2
      end
    end
    out[t] = px
  end
  return out
end

local stringCache = {}
local function tiles(hex)
  if not hex then return nil end
  local c = stringCache[hex]
  if not c then
    c = tilesOf(hex)
    stringCache[hex] = c
  end
  return c
end

local WHITE = { 255, 255, 255 }

-- the palette number _CGB_BuyMenu's boxes give the cell, 0 elsewhere (WipeAttrMap)
function M.attrAt(P, x, y)
  for _, a in ipairs(P.martArt.attrs or {}) do
    if x >= a.x and x < a.x + a.w and y >= a.y and y < a.y + a.h then return a.pal end
  end
  return 0
end

function M.palettes(P, kind)
  local pals = P.martArt.palettes
  if not pals then return nil end
  -- the Blue Card mart is mart type 10 in _CGB_BuyMenu's compare
  if kind == "points" and pals.byType and pals.byType[10] then return pals.byType[10] end
  return pals.default
end

-- the colour PlaceString's ink (colour 3) takes in this cell
function M.inkAt(list, x, y)
  local P = tables(list.game and list.game.data)
  if not P then return nil end
  local L = list.polishedMart137
  local pals = M.palettes(P, L and L.kind)
  local p = pals and pals[M.attrAt(P, x, y)]
  local c = p and p[4]
  if not c then return nil end
  return { c[1] / 255, c[2] / 255, c[3] / 255, 1 }
end

-- the cursor glyph in that ink, baked once into an Image: the glyph is the
-- port's own font tile (no cartridge data), painted the palette's colour 3
local cursorImages = {}
function M.drawCursor(code, x, y, ink)
  local key = code .. "|" .. table.concat({ ink[1], ink[2], ink[3] }, ",")
  local img = cursorImages[key]
  if img == nil then
    img = false
    local ok = pcall(function()
      local Font = require("src.render.Font")
      local g = love.graphics
      local cv = g.newCanvas(16, 16, { dpiscale = 1 })
      local wasHd = Font.hd
      g.push("all")
      g.setCanvas(cv)
      g.origin()
      g.setScissor()
      g.setShader()
      g.clear(0, 0, 0, 0)
      g.setColor(0, 0, 0, 1)
      Font.hd = false
      Font.drawCode(code, 0, 0)
      Font.hd = wasHd
      g.pop()
      local data = cv:newImageData()
      data:mapPixel(function(_, _, _, _, _, a)
        if a > 0 then return ink[1], ink[2], ink[3], a end
        return 0, 0, 0, 0
      end)
      img = g.newImage(data)
      img:setFilter("nearest", "nearest")
    end)
    if not ok then img = false end
    cursorImages[key] = img
  end
  if not img then return false end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, x, y)
  -- full colour: keep the cell out of the menu's shade remap
  pcall(require("src.render.PaletteFX").markTrueColor, x, y, 8, 8)
  love.graphics.setColor(0, 0, 0, 1)
  return true
end

-- the icon the ROM loads for the highlighted row: ItemIconPointers[wCurItem]
-- (CANCEL leaves $FF, which _UpdateItemIcon turns into row 0), or the candy's
local function iconFor(list, item, P)
  local I = P.icons
  if not I then return nil end
  local L = list.polishedMart137
  local key, pal
  -- round 139: a TM row shows LoadTMHMIcon's disc in its type's colours
  -- (src/ui/Gen2TMMart139.lua); CANCEL clears it (ClearTMHMIcon)
  if L and L.kind == "tm" then
    if not item or item.cancel137 then return nil, nil end
    local okT, gfx, tpal = pcall(require("src.ui.Gen2TMMart139").icon, list.game.data, item)
    if okT and gfx then return gfx, tpal end
  end
  if L and L.kind == "candy" then
    local n = item and not item.cancel137 and tonumber(tostring(item.value):match("^candy(%d+)")) or 0
    local C = I.candy or {}
    if not C[n] then n = 0 end
    key, pal = C[n], I.candyPal
  else
    local idx = 0
    if item and not item.cancel137 then
      local def = list.game.data.items and list.game.data.items[item.value]
      idx = tonumber(def and def.index) or 0
      if idx >= 255 then idx = 0 end
    end
    key, pal = I.item[idx] or I.item[0], I.pal and I.pal[idx]
  end
  return key and I.gfx[key], pal
end

-- one canvas-free bake per (screen kind, icon): an ImageData of the column
local images = {}
local function bake(P, kind, iconHex, iconPal)
  local A, I = P.martArt, P.icons
  local key = (kind or "") .. "|" .. tostring(iconHex) .. "|" .. tostring(iconPal and iconPal[1] and table.concat(iconPal[1], ",") .. table.concat(iconPal[2] or {}, ","))
  if images[key] then return images[key] end
  if not (love.image and love.image.newImageData) then return nil end
  local art = tiles(A.gfx)
  local ico = tiles(iconHex)
  local pals = M.palettes(P, kind) or {}
  local x0, y0, x1, y1 = 99, 99, -1, -1
  for _, c in ipairs(A.cells) do
    x0, y0 = math.min(x0, c.x), math.min(y0, c.y)
    x1, y1 = math.max(x1, c.x), math.max(y1, c.y)
  end
  if x1 < 0 then return nil end
  local W, H = (x1 - x0 + 1) * 8, (y1 - y0 + 1) * 8
  local img = love.image.newImageData(W, H)
  local iconFirst = I and I.firstTile or -1
  local iconTiles = I and I.tiles or 0
  for _, c in ipairs(A.cells) do
    local px, colors
    if ico and c.tile >= iconFirst and c.tile < iconFirst + iconTiles then
      px = ico[c.tile - iconFirst]
      -- palette 7: colour 0 as ClearBGPalettes left it (white), colours 1-2
      -- the item's, colour 3 LoadIconPaletteFromHL's last
      local base = pals[M.attrAt(P, c.x, c.y)] or {}
      colors = { WHITE, iconPal and iconPal[1] or base[2] or WHITE, iconPal and iconPal[2] or base[3] or WHITE,
        (I.last and I.last[1]) or base[4] or { 0, 0, 0 } }
    else
      px = art and art[c.tile - (A.firstTile or 0)]
      local p = pals[M.attrAt(P, c.x, c.y)] or {}
      colors = { p[1] or WHITE, p[2] or { 170, 170, 170 }, p[3] or { 85, 85, 85 }, p[4] or { 0, 0, 0 } }
    end
    if px then
      for yy = 0, 7 do
        for xx = 0, 7 do
          local col = colors[(px[yy * 8 + xx + 1] or 0) + 1] or WHITE
          img:setPixel((c.x - x0) * 8 + xx, (c.y - y0) * 8 + yy, col[1] / 255, col[2] / 255, col[3] / 255, 1)
        end
      end
    end
  end
  local entry = { image = love.graphics.newImage(img), x = x0 * 8, y = y0 * 8 }
  entry.image:setFilter("nearest", "nearest")
  images[key] = entry
  return entry
end

-- Gen2PolishedMart137.draw's seam: the left column, under everything else
function M.draw(list, item)
  local P = tables(list.game and list.game.data)
  if not P then return false end
  local L = list.polishedMart137
  local iconHex, iconPal = iconFor(list, item, P)
  local e = bake(P, L and L.kind, iconHex, iconPal)
  if not e then return false end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(e.image, e.x, e.y)
  -- the column is the cartridge's colours (CGB palettes), not the menu's
  -- shades: keep it out of the zone remap
  pcall(require("src.render.PaletteFX").markTrueColor, e.x, e.y, e.image:getWidth(), e.image:getHeight())
  M.last = { kind = L and L.kind, icon = iconHex, pal = iconPal, cells = #P.martArt.cells }
  return true
end

-- the Exp. Candy mart's description (UpdateExpCandyDescription ->
-- PrintExpCandyDescription), by the candy's own number
function M.candyDescription(list, item)
  local P = tables(list.game and list.game.data)
  local D = P and P.candyDesc
  if not (D and item and not item.cancel137) then return nil end
  local n = tonumber(tostring(item.value):match("^candy(%d+)"))
  return n and D[n] or nil
end

return M
