-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 152: THE PACK SCREEN AS THE CARTRIDGE DRAWS IT.
--
-- Round 151's look at the PACK found it port-drawn on every game: a blue
-- header with "POCKET" and "ITEMS" in the font running into each other, the
-- pocket name as font text in a red box, the counts touching the names.
-- The import now runs each cartridge's own Pack_InitGFX and _CGB_PackPals
-- once per pocket and gender (src/import/Gen2Parity152.lua), so this draws
--   CHROME   the header row and the left column (cols 0-4, rows 1-11) --
--            Gold / Silver / Crystal / Prism's "<> POCKET  v^ ITEMS" art,
--            the checked background, the pack picture and DrawPocketName's
--            block; Polished's pocket bar with its marker, its 5x5 pack
--            picture with the pocket's name and the item-icon window
--            (_UpdateItemIcon: the highlighted item's icon in palette 7,
--            field.gen2RomTables.polished138's icons)
--   COLOURS  every cell's CGB palette from the run's wAttrmap: the chrome
--            in true colour, the rest (the list, the cursor column -- red on
--            Gold / Silver / Crystal / Prism -- and the text box) as zones
--   LIST     ItemsPocketMenuHeader's rows (names at left + 1, the cursor at
--            left) and PlaceMenuItemQuantity's count: its glyph ("x") a row
--            below at name + spacing + 21 cells, the number right-aligned in
--            its digits after it; none on a key item / untossable row
--   SWITCH   the pocket change the way .Init*Pocket runs it: ClearPocketList
--            + DrawPocketName, WaitBGMap (DelayFrames 4), DrawPackGFX's
--            Request2bpp (eight tiles a frame), then the list again -- so for
--            a few frames the list is blank and the old picture shows under
--            the new name
-- Polished's six pockets: pocketList / pocketOf (ItemAttributes' pocket
-- byte, field.gen2RomTables.packPockets152).
-- Nothing in this file holds cartridge data.
local M = {}

local function rom(game)
  local d = game and game.data
  local f = d and d.field
  return f and f.gen2RomTables or nil
end

function M.tables(game)
  local R = rom(game)
  local T = R and R.packScreen152
  if type(T) ~= "table" or T.error or type(T.screens) ~= "table" or type(T.pool) ~= "table" or type(T.pals) ~= "table" then return nil end
  return T
end

function M.genderKey(game, T)
  local g = game and game.save and game.save.player and game.save.player.gender
  if g == "girl" and T.screens.girl then return "girl" end
  if (g == "enby" or g == "other") and T.screens.enby then return "enby" end
  return "boy"
end

-- ------------------------------------------------------------ pockets
-- port-internal keys for Polished's six (wCurPocket order = ItemAttributes'
-- pocket byte - 1); the TM and key pockets keep the item records' keys
local POLISHED = {
  { key = "ITEM", title = "ITEMS", raw = 1 },
  { key = "MEDICINE152", title = "MEDICINE", raw = 2 },
  { key = "BALL", title = "BALLS", raw = 3 },
  { key = "TM_HM", title = "TM/HM" },
  { key = "BERRY152", title = "BERRIES", raw = 5 },
  { key = "KEY_ITEM", title = "KEY ITEMS" },
}

function M.pocketList(game)
  local T = M.tables(game)
  local R = rom(game)
  if not (T and T.pockets == 6 and R and type(R.packPockets152) == "table") then return nil end
  return POLISHED
end

-- the pocket key of an item under pocketList (nil = BagMenu's own rule)
function M.pocketKey(game, def)
  if not (def and def.pocket ~= "TM_HM" and def.pocket ~= "KEY_ITEM" and not def.keyItem and not def.machine) then return nil end
  if not M.pocketList(game) then return nil end
  local R = rom(game)
  local P = R and R.packPockets152
  local raw = P and tonumber(def.index) and (P[tonumber(def.index)] or P[tostring(def.index)])
  for _, p in ipairs(POLISHED) do if p.raw and p.raw == raw then return p.key end end
  return nil
end

-- ScrollingMenu_UpdateDisplay's last row: the CANCEL string (the menu
-- data's bit 0 clear), appended to a pocket's rows
function M.addCancel(game, items)
  local R = rom(game)
  local L = R and R.packList152
  if not (L and type(L.cancel) == "string" and M.tables(game)) then return end
  if L.flags and L.flags % 2 == 1 then return end
  -- TMHM_DisplayPocketItems' count: glyph at the name + tmQtyStep, two
  -- digits right-aligned after it (round 151 put it three cells short)
  if L.tmQtyStep then
    local step = L.tmQtyStep
    for _, row in ipairs(items) do
      if row.rightAt and row.labelX151 and type(row.right) == "string" then
        local n = tonumber(row.right:match("(%d+)$"))
        local cell = row.labelX151 / 8 + 3 + step
        if n then
          row.rightAt = { col = cell % 20, below = math.floor(cell / 20) }
          row.right = (L.qtyGlyph or "×") .. string.format("%2d", n)
        end
      end
    end
  end
  items[#items + 1] = { value = nil, label = L.cancel, cancel152 = true }
end

-- ------------------------------------------------------------ tiles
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

local function cells(sc)
  if sc._cells then return sc._cells end
  local out = {}
  for i = 0, 239 do
    out[i] = { t = tonumber(sc.tm:sub(i * 2 + 1, i * 2 + 2), 16) or 0, a = tonumber(sc.at:sub(i * 2 + 1, i * 2 + 2), 16) or 0 }
  end
  sc._cells = out
  return out
end

local function screen(T, g, p)
  local S = T.screens[g] or T.screens.boy
  return S and (S[p] or S[tostring(p)]) or nil
end

local function tileHex(T, sc, t, a)
  local key = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
  local idx = sc.tiles and (sc.tiles[key] or sc.tiles[tostring(key)])
  return idx and (T.pool[idx] or T.pool[tostring(idx)]) or nil
end

function M.palette(T, g, n)
  local P = T.pals[g] or T.pals.boy
  if not P then return nil end
  local out = {}
  for c = 1, 4 do
    local col = P[n * 4 + c]
    if not col then return nil end
    out[c] = { col[1], col[2], col[3] }
  end
  return out
end

-- is a cell part of the chrome (drawn here) rather than the list / text box?
local function chrome(x, y) return y == 0 or (y <= 11 and x <= 4) end
M._chrome = chrome

-- the item icon window (Polished): the 3x3 cells in palette 7 inside the
-- left column, row-major order = the icon's tiles
local function iconFor(list)
  local R = rom(list.game)
  local P = R and R.polished138
  local I = P and P.icons
  if not I then return nil end
  local item = list.items and list.items[list.index]
  local def = item and list.game.data.items and list.game.data.items[item.value]
  if def and def.machine then
    local okT, gfx, tpal = pcall(require("src.ui.Gen2TMMart139").icon, list.game.data, item)
    if okT and gfx then return gfx, tpal, I end
    return nil
  end
  local idx = tonumber(def and def.index) or 0
  if idx >= 255 then idx = 0 end
  local key = I.item and (I.item[idx] or I.item[0])
  return key and I.gfx and I.gfx[key], I.pal and I.pal[idx], I
end

local images = {}
local function bake(T, g, nameP, artP, artTiles, icon, iconPal, iconLast)
  local key = table.concat({ g, nameP, artP, artTiles or 99, tostring(icon), iconPal and iconPal[1] and table.concat(iconPal[1], ",") .. table.concat(iconPal[2] or {}, ",") or "" }, "|")
  if images[key] ~= nil then return images[key] or nil end
  if not (love.image and love.image.newImageData) then return nil end
  local sc, art = screen(T, g, nameP), screen(T, g, artP)
  if not (sc and art) then images[key] = false return nil end
  local C, CA = cells(sc), cells(art)
  local img = love.image.newImageData(160, 96)
  -- the pack picture's tiles: the cells whose ids differ from the name
  -- screen's art -- art cells show the old pocket's tiles until the
  -- request has copied them (artTiles = how many of the run are new)
  local iconCells, iconN = {}, 0
  for i = 0, 239 do
    local x, y = i % 20, math.floor(i / 20)
    if chrome(x, y) then
      local c = C[i]
      local useArt = false
      local h
      if artP ~= nameP then
        local hNew, hOld = tileHex(T, sc, c.t, c.a), tileHex(T, art, CA[i].t, CA[i].a)
        if hNew ~= hOld and CA[i].t == c.t then useArt = true end
      end
      local src = useArt and art or sc
      h = tileHex(T, src, c.t, c.a)
      if useArt and artTiles and artTiles > 0 then
        -- the first artTiles tiles of the new picture are in
        local first = T.artFirst152
        if not first then
          first = 999
          for j = 0, 239 do
            local cj = C[j]
            if chrome(j % 20, math.floor(j / 20)) and tileHex(T, sc, cj.t, cj.a) ~= tileHex(T, art, CA[j].t, CA[j].a) and CA[j].t == cj.t then
              first = math.min(first, cj.t)
            end
          end
          T.artFirst152 = first
        end
        if c.t - first < artTiles then h = tileHex(T, sc, c.t, c.a) end
      end
      local pal = M.palette(T, g, c.a % 8) or { { 255, 255, 255 }, { 170, 170, 170 }, { 85, 85, 85 }, { 0, 0, 0 } }
      local px = pixelsOf(h)
      if c.a % 8 == 7 and icon then
        iconCells[#iconCells + 1] = i
      end
      local xf, yf = math.floor(c.a / 32) % 2 == 1, math.floor(c.a / 64) % 2 == 1
      for yy = 0, 7 do
        for xx = 0, 7 do
          local sx, sy = xf and 7 - xx or xx, yf and 7 - yy or yy
          local ci = px and px[sy * 8 + sx + 1] or 0
          local col = pal[ci + 1]
          img:setPixel(x * 8 + xx, y * 8 + yy, col[1] / 255, col[2] / 255, col[3] / 255, 1)
        end
      end
    end
  end
  -- Polished's icon window: palette 7 colour 0 white, 1-2 the item's, 3 the last
  if icon and #iconCells == 9 then
    local W = { 255, 255, 255 }
    local base = M.palette(T, g, 7) or {}
    local colors = { W, iconPal and iconPal[1] or base[2] or W, iconPal and iconPal[2] or base[3] or W, iconLast or base[4] or { 0, 0, 0 } }
    for k, i in ipairs(iconCells) do
      local px = pixelsOf(icon:sub((k - 1) * 32 + 1, k * 32))
      local x, y = i % 20, math.floor(i / 20)
      for yy = 0, 7 do
        for xx = 0, 7 do
          local col = colors[(px and px[yy * 8 + xx + 1] or 0) + 1]
          img:setPixel(x * 8 + xx, y * 8 + yy, col[1] / 255, col[2] / 255, col[3] / 255, 1)
        end
      end
    end
  end
  local out = love.graphics.newImage(img)
  out:setFilter("nearest", "nearest")
  images[key] = out
  return out
end

-- ------------------------------------------------------------ switch timing
-- WaitBGMap = DelayFrames 4; Request2bpp copies 8 tiles a frame; the list
-- comes back with the pocket menu's own BG update (another 4)
local BLANK_FRAMES, ART_AT, TILES_PER_FRAME, LIST_AT = 4, 4, 8, 10

function M.onSwitch(list, fromPocket)
  local T = M.tables(list.game)
  if not T then return end
  list.switch152 = { from = fromPocket, frame = 0 }
end

-- ListMenu:draw's seam: true when the chrome is drawn here
function M.drawChrome(list)
  local T = M.tables(list.game)
  if not T then return false end
  local g = M.genderKey(list.game, T)
  local p = list.pocketIndex or 0
  if not screen(T, g, p) then return false end
  local artP, artTiles = p, nil
  local sw = list.switch152
  list.blankList152 = nil
  if sw then
    sw.frame = sw.frame + 1
    if T.pockets == 4 then
      if sw.frame <= ART_AT then artP = sw.from or p
      else
        artP = sw.from or p
        artTiles = (sw.frame - ART_AT) * TILES_PER_FRAME
        if artTiles >= 15 then artP, artTiles = p, nil end
      end
    end
    if sw.frame < LIST_AT then list.blankList152 = true else list.switch152 = nil end
  end
  local icon, iconPal, I
  if T.pockets == 6 and not list.blankList152 then icon, iconPal, I = iconFor(list) end
  local img = bake(T, g, p, artP, artTiles, icon, iconPal, I and I.last and I.last[1])
  if not img then return false end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.rectangle("fill", 0, 0, 160, 144)
  love.graphics.draw(img, 0, 0)
  local PF = require("src.render.PaletteFX")
  pcall(PF.markTrueColor, 0, 0, 160, 8)
  pcall(PF.markTrueColor, 0, 8, 40, 88)
  love.graphics.setColor(0, 0, 0, 1)
  return true
end

-- the palette zones for the rest: every non-chrome cell's attribute palette,
-- rows 12-17 palette 0 (the text box)
function M.zones(list)
  local T = M.tables(list.game)
  if not T then return nil end
  local g = M.genderKey(list.game, T)
  local sc = screen(T, g, list.pocketIndex or 0)
  if not sc then return nil end
  local PF = require("src.render.PaletteFX")
  local C = cells(sc)
  local base = M.palette(T, g, 0)
  if not base then return nil end
  local out = { PF.whole(base) }
  for y = 1, 11 do
    local x = 5
    while x <= 19 do
      local a = C[y * 20 + x].a % 8
      local x2 = x
      while x2 + 1 <= 19 and C[y * 20 + x2 + 1].a % 8 == a do x2 = x2 + 1 end
      if a ~= 0 then
        local pal = M.palette(T, g, a)
        if pal then out[#out + 1] = PF.zone(pal, x, y, x2, y) end
      end
      x = x2 + 1
    end
  end
  return out
end

-- PlaceMenuItemQuantity: true when the count is drawn (or deliberately not)
function M.drawQuantity(list, item, y)
  local R = rom(list.game)
  local L = R and R.packList152
  if not (L and L.qtyStep and M.tables(list.game)) then return false end
  local def = list.game.data.items and list.game.data.items[item.value]
  if def and (def.keyItem or def.pocket == "KEY_ITEM" or def.cantToss) then return true end
  local n = list.game.save and list.game.save.inventory and list.game.save.inventory[item.value]
  if not n then return false end
  local Font = require("src.render.Font")
  -- the name's cell + spacing + step (one row down, one cell on)
  local nameX = (L.left or 7) + 1
  local cell = nameX + (L.spacing or 8) + L.qtyStep
  local cx, dy = cell % 20, math.floor(cell / 20)
  local digits = L.qtyDigits or 2
  Font.draw(L.qtyGlyph or "×", cx * 8, y + dy * 8)
  local s = tostring(n)
  Font.draw(s, (cx + 1 + digits - #s) * 8, y + dy * 8)
  return true
end

return M
