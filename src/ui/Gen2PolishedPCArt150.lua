-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISHED CRYSTAL, ROUND 150: BILL'S PC AS THE CARTRIDGE DRAWS IT.
--
-- Round 149 ran the box grid's core on port-drawn frames.  This draws the
-- screen UseBillsPC builds: its tile map and attribute map (the frame
-- pieces, the "Party" header art, the rules), coloured the way _CGB_BillsPC
-- and BillsPC_PreviewTheme colour them -- palette 0 is the box theme's
-- second colour with the gender pair and the theme's first as ink, palette 1
-- the frames -- the storage minis (MiniIconPointers) each in its own mon's
-- two colours on white (the LCD interrupt reloads palettes 2-7 for every
-- icon row, so every icon wears its own), the cursor mon's pic / name /
-- species / level / gender / shiny / Pokerus marks in _GetCursorMon's
-- cells, and the OBJ layer: the cursor (its colour the cursor mode's), the
-- held mon riding under it, the mode sign and the pack.
-- Every tile, cell, colour and coordinate is field.gen2RomTables.polishedPC150
-- (src/import/Gen2Parity150.lua); nothing in this file holds cartridge data.
-- NOT PORTED: the item name's variable-width font (the port's font prints
-- it), the quick-move animation, a form's own mini (the base species').
local M = {}

local WHITE = { 255, 255, 255 }
local BLACK = { 0, 0, 0 }

function M.tables(game)
  local f = game and game.data and game.data.field
  local T = f and f.gen2RomTables and f.gen2RomTables.polishedPC150
  if type(T) ~= "table" or type(T.cells) ~= "table" or type(T.bg) ~= "table" or type(T.themes) ~= "table" then return nil end
  return T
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
M._pixelsOf = pixelsOf

local tileCache = {}
local function tile(h)
  if not h then return nil end
  local t = tileCache[h]
  if t == nil then t = pixelsOf(h) or false tileCache[h] = t end
  return t or nil
end

-- the cell grid: { tile = { [y][x] }, attr = { [y][x] } } from "tiles:attrs" rows
function M.cells(T)
  if T._cells150 then return T._cells150 end
  local tm, am = {}, {}
  for y = 0, 17 do
    local row = T.cells[y + 1] or ""
    local t, a = row:match("^(%x+):(%x+)$")
    tm[y], am[y] = {}, {}
    for x = 0, 19 do
      tm[y][x] = t and tonumber(t:sub(x * 2 + 1, x * 2 + 2), 16) or 0x7F
      am[y][x] = a and tonumber(a:sub(x * 2 + 1, x * 2 + 2), 16) or 0
    end
  end
  T._cells150 = { tile = tm, attr = am }
  return T._cells150
end

-- ------------------------------------------------------------ palettes
function M.themeOf(game, T, box)
  local s = game.save
  box = tonumber(box or s.currentBox) or 1
  local t = type(s.boxThemes) == "table" and tonumber(s.boxThemes[box]) or nil
  if t == nil then t = T.defaultThemes and tonumber(T.defaultThemes[box]) or 0 end
  if not T.themes[t] then t = 0 end
  return t
end

-- palettes 0 and 1 (BillsPC_PreviewTheme): 0 = theme 2nd, gender pair, theme
-- 1st; 1 = theme 2nd, 3rd, 4th, white
function M.bgPals(T, theme)
  local c = (T.themes[theme] or T.themes[0]).colours
  local g = T.gender or { { 0, 0, 255 }, { 255, 0, 0 } }
  return {
    [0] = { c[2], g[1], g[2], c[1] },
    [1] = { c[2], c[3], c[4], WHITE },
  }
end

local function setPx(img, x, y, c)
  img:setPixel(x, y, c[1] / 255, c[2] / 255, c[3] / 255, 1)
end

-- ------------------------------------------------------------ the static layer
-- one ImageData per theme: every cell UseBillsPC writes, icon cells and the
-- cursor mon's cells blank (colour 0 of their palette)
local layers = {}
function M.layer(T, theme)
  local key = tostring(T) .. "|" .. theme
  if layers[key] then return layers[key] end
  if not (love.image and love.image.newImageData) then return nil end
  local C = M.cells(T)
  local pals = M.bgPals(T, theme)
  local img = love.image.newImageData(160, 144)
  for y = 0, 17 do
    for x = 0, 19 do
      local a, t = C.attr[y][x], C.tile[y][x]
      local p = a % 8
      local pal = pals[p]
      if not pal then
        -- palettes 2-7: white under the icons and the pic (ApplyPals' colour 0);
        -- palette 3 is the theme's ground until the first icon row (LCD code)
        pal = { (p == 3 and y < 9) and pals[0][1] or WHITE, WHITE, WHITE, BLACK }
      end
      local px = (math.floor(a / 8) % 2 == 0) and tile(T.bg[t]) or nil
      local xf, yf = math.floor(a / 32) % 2 == 1, math.floor(a / 64) % 2 == 1
      for yy = 0, 7 do
        for xx = 0, 7 do
          local sx, sy = xf and 7 - xx or xx, yf and 7 - yy or yy
          local ci = px and px[sy * 8 + sx + 1] or 0
          setPx(img, x * 8 + xx, y * 8 + yy, pal[ci + 1] or WHITE)
        end
      end
    end
  end
  local entry = love.graphics.newImage(img)
  entry:setFilter("nearest", "nearest")
  layers[key] = entry
  return entry
end

-- a 2bpp tile in four colours (nil = transparent), baked once
local baked = {}
local function bakeTiles(key, list, w, h)
  if baked[key] ~= nil then return baked[key] or nil end
  if not (love.image and love.image.newImageData) then return nil end
  local img = love.image.newImageData(w, h)
  for _, e in ipairs(list) do
    local px = e.px
    if px then
      for yy = 0, 7 do
        for xx = 0, 7 do
          local sx, sy = e.xf and 7 - xx or xx, e.yf and 7 - yy or yy
          local c = e.pal[(px[sy * 8 + sx + 1] or 0) + 1]
          if c then img:setPixel(e.x + xx, e.y + yy, c[1] / 255, c[2] / 255, c[3] / 255, 1) end
        end
      end
    end
  end
  local out = love.graphics.newImage(img)
  out:setFilter("nearest", "nearest")
  baked[key] = out
  return out
end

-- ------------------------------------------------------------ minis
local function speciesIndex(game, mon)
  local def = game.data.pokemon and game.data.pokemon[mon.species]
  local n = def and tonumber(def.index)
  if not n then n = tonumber(tostring(mon.species):match("(%d+)$")) end
  return n
end

-- the mon's own two colours (GetMonPalInBCDE + VaryBGPalByTempMonDVs)
function M.monColours(game, mon)
  local FX = require("src.render.PaletteFX")
  local okP, pal = pcall(FX.monPal, game.data, mon.species, nil, require("src.pokemon.Pokemon").isShiny(mon), mon)
  if okP and type(pal) == "table" and pal[2] and pal[3] then return pal[2], pal[3] end
  return { 170, 170, 170 }, { 85, 85, 85 }
end

function M.miniHex(game, T, mon)
  local mn = T.minis
  if not mn then return nil end
  if require("src.pokemon.Party").isEgg(mon) then return mn.egg end
  local n = speciesIndex(game, mon)
  return n and (mn[n - 1] or mn[tostring(n - 1)]) or nil
end

-- the mini as a 16 x 16 image: colour 0 white (BG) or clear (OBJ)
function M.mini(game, T, mon, obj)
  local h = M.miniHex(game, T, mon)
  if not h then return nil end
  local c1, c2 = M.monColours(game, mon)
  if require("src.pokemon.Party").isEgg(mon) then c1, c2 = { 255, 255, 255 }, { 170, 170, 170 } end
  local pal = { (not obj) and WHITE or nil, c1, c2, BLACK }
  local key = "mini|" .. h .. "|" .. table.concat(c1, ",") .. "|" .. table.concat(c2, ",") .. (obj and "|o" or "")
  local list = {}
  for i = 0, 3 do
    list[#list + 1] = { px = pixelsOf(h:sub(i * 32 + 1, i * 32 + 32)), x = (i % 2) * 8, y = math.floor(i / 2) * 8, pal = pal }
  end
  return bakeTiles(key, list, 16, 16)
end

-- ------------------------------------------------------------ the pic
local picCache = {}
function M.pic(game, mon)
  if require("src.pokemon.Party").isEgg(mon) then return nil end
  local Sprites = require("src.pokemon.Sprites")
  local okP, path, trueColor = pcall(Sprites.path, game.data, mon.species, "front", { mon = mon, kind = "summary" })
  if not (okP and path) then return nil end
  local FX = require("src.render.PaletteFX")
  local shiny = require("src.pokemon.Pokemon").isShiny(mon)
  local key = path .. "#" .. tostring(FX.monPalName(game.data, mon.species, nil, shiny, mon))
  if picCache[key] ~= nil then return picCache[key] or nil end
  local ok, img = pcall(function()
    local Assets = require("src.render.Assets")
    if trueColor or not (love.image and love.image.newImageData) then return love.graphics.newImage(Assets.resolve(path)) end
    local data = Assets.imageData(path)
    local pal = FX.monPal(game.data, mon.species, nil, shiny, mon)
    if pal and pal[1] and pal[4] then
      -- colour 0 is white here (ApplyPals), the pic's two in between
      local p = { WHITE, pal[2], pal[3], pal[4] }
      data:mapPixel(function(_, _, r, _, _, a)
        local shade = r > 0.83 and 1 or (r > 0.5 and 2 or (r > 0.17 and 3 or 4))
        local c = p[shade]
        return c[1] / 255, c[2] / 255, c[3] / 255, a
      end)
    end
    local im = love.graphics.newImage(data)
    im:setFilter("nearest", "nearest")
    return im
  end)
  picCache[key] = ok and img or false
  return ok and img or nil
end

-- ------------------------------------------------------------ text
local function ink(c) return { c[1] / 255, c[2] / 255, c[3] / 255, 1 } end

local function text(s, x, y, colour)
  local Font = require("src.render.Font")
  Font.pushStyle({ text = ink(colour) })
  love.graphics.setColor(0, 0, 0, 1)
  Font.draw(tostring(s or ""), x * 8, y * 8)
  Font.popStyle()
end

local function code(c, x, y, colour)
  local Font = require("src.render.Font")
  Font.pushStyle({ text = ink(colour) })
  love.graphics.setColor(0, 0, 0, 1)
  Font.drawCode(c, x * 8, y * 8)
  Font.popStyle()
end

-- a BG tile of this screen's own art at a cell in a palette
local function bgTile(T, id, x, y, pal)
  local px = tile(T.bg[id])
  if not px then return end
  local img = bakeTiles("bg|" .. id .. "|" .. table.concat(pal[1], ",") .. table.concat(pal[2], ",") .. table.concat(pal[3], ",") .. table.concat(pal[4], ","),
    { { px = px, x = 0, y = 0, pal = pal } }, 8, 8)
  if img then love.graphics.setColor(1, 1, 1, 1) love.graphics.draw(img, x * 8, y * 8) end
end

-- ------------------------------------------------------------ OBJ
local function objPal(T, n, mode)
  local cp = T.cursorPal or { WHITE, WHITE, BLACK, BLACK }
  local mc = T.modeColours and T.modeColours[mode or 0]
  if n == 1 then return { nil, cp[2], mc and mc[1] or cp[3], cp[4] } end
  if n == 2 then return { nil, cp[2], mc and mc[2] or cp[3], cp[4] } end
  if n == 4 and T.packPal then return { nil, T.packPal[2], T.packPal[3], T.packPal[4] } end
  return { nil, WHITE, { 170, 170, 170 }, BLACK }
end

local function objTile(T, id, attr)
  return T.obj and (T.obj[(math.floor(attr / 8) % 2 == 1 and 0x100 or 0) + id] or T.obj[tostring((math.floor(attr / 8) % 2 == 1 and 0x100 or 0) + id)]) or nil
end

-- OAM rows at a struct position (OAM space: x - 8, y - 16 on screen)
local function drawRows(T, rows, X, Y, mode, tileOff, keyExtra)
  if not rows then return end
  love.graphics.setColor(1, 1, 1, 1)
  for _, r in ipairs(rows) do
    local id = r.tile + (tileOff or 0)
    local px = tile(objTile(T, id, r.attr))
    local pal = objPal(T, r.attr % 8, mode)
    if px then
      local img = bakeTiles("obj|" .. id .. "|" .. r.attr .. "|" .. (mode or 0),
        { { px = px, x = 0, y = 0, pal = pal, xf = math.floor(r.attr / 32) % 2 == 1, yf = math.floor(r.attr / 64) % 2 == 1 } }, 8, 8)
      if img then
        local sx, sy = (X + r.x) % 256 - 8, (Y + r.y) % 256 - 16
        love.graphics.draw(img, sx, sy)
      end
    end
  end
end

-- where the cursor struct's OAM origin is for the screen's cursor spot
function M.cursorXY(T, row, col, frames)
  local C = T.cursor
  if not (C and C.xy and C.structs and C.structs[0x23]) then return nil end
  local xy, base = C.xy, C.structs[0x23]
  local d
  if row == 0 then d = { x = xy.boxName.x, y = xy.boxName.y }
  elseif col >= 2 then d = { x = xy.box.x + (col - 2) * 24, y = xy.box.y + (row - 1) * xy.stepY }
  elseif row == 2 and col == 1 then d = { x = xy.pack.x, y = xy.pack.y }
  else d = { x = xy.party.x + col * 24, y = xy.party.y + (row - 3) * xy.stepY } end
  local Y = base.y + d.y - (C.cursorUp or 8)
  -- the bop: two pixels up while the count is at or above `cp n`
  local f = (frames or 0) % 90
  if C.bopAt and (90 - f) >= C.bopAt then Y = Y + 2 end
  return (base.x + d.x) % 256, Y % 256
end

-- ------------------------------------------------------------ the screen
function M.draw(pc)
  local game, T = pc.game, pc.T150
  local Boxes = require("src.pokemon.Boxes")
  local BoxNames = require("src.pokemon.BoxNames")
  local theme = pc.previewTheme or M.themeOf(game, T)
  local pals = M.bgPals(T, theme)
  local layer = M.layer(T, theme)
  love.graphics.setColor(1, 1, 1, 1)
  if layer then love.graphics.draw(layer, 0, 0) end
  local FX = require("src.render.PaletteFX")
  -- the whole screen is the cartridge's colours: keep it out of the shade remap
  pcall(FX.markTrueColor, 0, 0, 160, 144)
  -- the icons
  local function slotIcon(list, g, i, mon)
    if pc.held and pc.held.mon == mon then return end
    local img = M.mini(game, T, mon, false)
    if not img then return end
    local k, r = (i - 1) % g.cols, math.floor((i - 1) / g.cols)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(img, (g.x + k * (g.step or 3)) * 8, (g.y + r * 2) * 8)
  end
  local gp, gb = pc.T.party, pc.T.box
  local G = T.grids or {}
  local party = G[1] and G[1].cols == gp.cols and G[1] or G[2]
  local box = party == G[1] and G[2] or G[1]
  for i, mon in ipairs(game.save.party or {}) do if party and i <= party.rows * party.cols then slotIcon("party", party, i, mon) end end
  for i, mon in ipairs(Boxes.active(game.save) or {}) do if box and i <= box.rows * box.cols then slotIcon("box", box, i, mon) end end
  -- the box name, centred (BillsPC_PrintBoxName), arrows on the name row
  local B = pc.T.boxName
  if B then
    local name = BoxNames.name(game, game.save.currentBox) or ("Box " .. tostring(game.save.currentBox))
    local n = #require("src.render.Font").split(name)
    text(name, B.x + 5 - math.floor((n + 1) / 2), B.y, BLACK)
  end
  if pc.row == 0 then
    for _, a in ipairs(pc.T.arrows or {}) do code(a.code, a.x, a.y, BLACK) end
  end
  -- the cursor mon (_GetCursorMon)
  local I, mon = pc.T.info or {}, pc.cur
  local fg = pals[0][4]
  if mon then
    local pic = M.pic(game, mon)
    if pic and I.pic then
      local pw, ph = pic:getDimensions()
      love.graphics.setColor(1, 1, 1, 1)
      love.graphics.draw(pic, I.pic.x * 8 + math.floor((I.pic.w * 8 - pw) / 2), I.pic.y * 8 + math.floor((I.pic.h * 8 - ph) / 2))
    end
    local def = game.data.pokemon[mon.species]
    local Party = require("src.pokemon.Party")
    if I.nick then text(mon.nickname or (def and def.name), I.nick.x, I.nick.y, fg) end
    local X = T.info or {}
    if not Party.isEgg(mon) then
      local slash
      for _, m in ipairs(X.marks or {}) do if m.y == (I.species and I.species.y) and m.x == (I.species and I.species.x) then slash = m end end
      if I.species and def then
        if slash then code(slash.code, I.species.x, I.species.y, fg) text(def.name, I.species.x + 1, I.species.y, fg)
        else text("/" .. tostring(def.name), I.species.x, I.species.y, fg) end
      end
      if I.level then
        local lv = tonumber(mon.level) or 0
        if lv >= 100 then text(tostring(lv), I.level.x, I.level.y, fg)
        else
          code(X.lvCode or 0x6E, I.level.x, I.level.y, fg)
          text(tostring(lv), I.level.x + 1, I.level.y, fg)
        end
      end
      -- gender, shiny, Pokerus: the screen's own tiles in their palettes
      local gender = tostring(require("src.pokemon.Pokemon").genderOf(game.data, mon) or ""):lower()
      for _, m in ipairs(X.marks or {}) do
        if m.base and m.code ~= m.base and m.y == 8 then
          if gender == "m" or gender == "male" then bgTile(T, m.base, m.x, m.y, pals[0])
          elseif gender == "f" or gender == "female" then bgTile(T, m.code, m.x, m.y, pals[0]) end
        end
      end
      local pk = T.pkrsShiny or { { 255, 0, 0 }, { 255, 255, 0 } }
      local p3 = { pals[0][1], pk[1], pk[2], BLACK }
      local shown = {}
      for _, m in ipairs(X.marks or {}) do
        if m.fixed and m.y == 8 and not shown[m.x] then
          local isShinyCell = m.code == 0x44 or (m.x == 5)
          if isShinyCell and require("src.pokemon.Pokemon").isShiny(mon) then bgTile(T, m.code, m.x, m.y, p3) shown[m.x] = true
          elseif not isShinyCell then
            -- `and $0F`: nothing at 0; $41 at $0D, else $40
            local low = (tonumber(mon.pokerus) or 0) % 16
            if low ~= 0 and ((low == 13) == (m.code == 0x41)) then bgTile(T, m.code, m.x, m.y, p3) shown[m.x] = true end
          end
        end
      end
      -- the held item: the HeldItemIcons sprite and the name (10, 3)
      if mon.item and mon.item ~= 0 and X.itemOam and X.itemTiles then
        local it = game.data.items and game.data.items[mon.item]
        local isMail = it and (tostring(it.key or ""):upper():find("MAIL", 1, true) ~= nil)
        local px = tile(isMail and X.itemTiles.mail or X.itemTiles.item)
        local img = px and bakeTiles("item|" .. tostring(isMail), { { px = px, x = 0, y = 0, pal = { nil, WHITE, { 170, 170, 170 }, BLACK } } }, 8, 8)
        if img then love.graphics.setColor(1, 1, 1, 1) love.graphics.draw(img, X.itemOam.x - 8, X.itemOam.y - 16) end
        local nm
        for _, mk in ipairs(X.marks or {}) do if mk.code == mk.base and mk.y ~= 1 then nm = mk end end
        if nm and it and it.name then text(it.name, nm.x, nm.y, fg) end
      end
    end
  end
  -- OBJ: mode sign, pack (item mode), cursor, held mon
  local C = T.cursor
  local mode = pc.cursorMode or 0
  if C and C.structs then
    local s = C.structs[0x25]
    if s then
      drawRows(T, C.oam.PcMode2, s.x, s.y, mode, 0)
      drawRows(T, C.oam.PcMode, s.x, s.y, mode, mode * 3)
    end
    local p = C.structs[0x27]
    if p and mode == 2 then drawRows(T, C.oam.PcPack, p.x, p.y, mode, 0) end
    if not pc.menu or pc.keepCursor then
      local X, Y = M.cursorXY(T, pc.row, pc.col, pc.frames)
      if X then
        local rows = {}
        local src = C.oam.PcCursor or {}
        for i = 1, math.min(4, #src) do rows[i] = src[i] end
        drawRows(T, rows, X, Y, mode, 0)
        if pc.held and src[5] then
          local img = M.mini(game, T, pc.held.mon, true)
          if img then
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(img, (X + src[5].x) % 256 - 8, (Y + src[5].y) % 256 - 16)
          end
        end
      end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

return M
