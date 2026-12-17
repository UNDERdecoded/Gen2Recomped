-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S MENU ART AND FONTS, AT IMPORT (round 9, cacheVersion 8).
--
-- Nothing here ships: the importer reads the player's disc and writes the
-- results into the user's cache (FORMATS.md "Menu textures and fonts").
--
--   * MENU TEXTURES (fsys type 0x12, "GS textures"): a 0x80-byte header
--     (u16 width, u16 height, u8 bits per pixel, ..., u8 at +0x0B the
--     format, u32 at +0x28 the pixel data's offset) then GX tiles. The
--     menus' textures are ATLASES: many window pieces, icons and labels on
--     one image, their rectangles are in the game's code (not data). The
--     importer finds each piece as an island of non-transparent pixels
--     (parts(): flood fill, touching boxes merged) and stores the boxes, so
--     the runtime (field/GameUi) picks a piece by a point inside it.
--   * FONTS: the game's bitmap fonts sit in common_rel (and the DOL): a
--     0x18-byte header (u16 font id, u8 cell width, u8 cell height, u32 the
--     glyph data size, u16 the glyph count, ...) then 8-byte glyph rows
--     (u16 UTF-16 code, u8 width, u8 height, u8 the ink's top row in the
--     cell, u8 0, u16 the glyph's offset into the data; the bitmap starts
--     at the ink, so it is drawn that many rows down) then 4-bit coverage
--     bitmaps (high nibble first, rows of ceil(width / 2) bytes). Found by
--     shape (findFonts). Written as a white atlas (alpha = coverage) + the
--     glyph boxes.
--
-- Cache: data/generated/colosseum_ui.lua (the index) and
-- data/generated/colosseum_ui/<name>.crgb (TexCodec.packRgba containers).

local Gx = require("src.colosseum.GxTexture")
local TexCodec = require("src.colosseum.TexCodec")

local U = {}

U.PATH = "data/generated/colosseum_ui.lua"
U.DIR = "data/generated/colosseum_ui/"
U.TYPE = 0x12
-- the archives whose textures the ported menus use (the field's own two,
-- the bag / mart, the PC box, the world map, the title menu's shared atlas)
U.ARCHIVES = { common = true, field_common = true, pocket_menu = true, pcbox_menu = true,
  world_map = true, topmenu = true }
-- round 10 (cacheVersion 9): the P*DA's pages and the name entry
U.ARCHIVES.pda_menu, U.ARCHIVES.name_entry_menu = true, true
-- round 13 (cacheVersion 12): menu_037 (46 sprite rows from 444: the PC box's art) is
-- held only by pcbox_poke_box
U.ARCHIVES.pcbox_poke_box = true
-- round 18 (cacheVersion 17): the battle windows' atlas (menu001: the HP boxes' frames, the
-- command window's pieces) and menu_048 are held by fight_common
U.ARCHIVES.fight_common = true
-- the header's format byte -> GXTexFmt (seen on the USA disc: RGBA8, RGB5A3,
-- RGB565, CMPR; anything else is skipped and counted)
U.FORMATS = { [0x45] = 6, [0x90] = 5, [0x44] = 4, [0xB0] = 14 }
U.ALPHA_MIN = 16      -- a pixel belongs to a piece from this alpha up
U.MAX_PARTS = 400     -- per texture (a photo-like image is one piece)
U.MIN_PART = 9        -- pixels; smaller islands are specks of a bigger piece

local floor, byte = math.floor, string.byte

local function u16(s, o) local a, b = byte(s, o + 1, o + 2); return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); return ((a * 256 + b) * 256 + c) * 256 + d end

-- header of a GS texture: w, h, gx format, data offset (or nil, why)
function U.header(s)
  if type(s) ~= "string" or #s < 0x80 then return nil, "too short" end
  local w, h = u16(s, 0), u16(s, 2)
  local fmtByte = byte(s, 0x0C)
  local gx = U.FORMATS[fmtByte]
  local off = u32(s, 0x28)
  if w == 0 or h == 0 or w > 2048 or h > 2048 then return nil, "bad size" end
  if not gx then return nil, ("format 0x%02X"):format(fmtByte) end
  if off < 0x20 or off + Gx.size(w, h, gx) > #s then return nil, "data outside the file" end
  return { w = w, h = h, gx = gx, fmt = fmtByte, offset = off }
end

-- decode: rgba string, header (or nil, why)
function U.decode(s)
  local hd, why = U.header(s)
  if not hd then return nil, why end
  local rgba, err = Gx.decode(s, hd.offset, hd.w, hd.h, hd.gx)
  if not rgba then return nil, err end
  return rgba, hd
end

-- The pieces of an atlas: boxes { x, y, w, h } of 4-connected islands of
-- alpha >= ALPHA_MIN, boxes that touch or overlap merged, sorted top to
-- bottom then left to right. Returns the list (at most MAX_PARTS; more =
-- one box of the whole image).
function U.parts(rgba, w, h)
  local n = w * h
  local seen = {}
  local alpha = {}
  for i = 0, n - 1 do alpha[i] = byte(rgba, i * 4 + 4) >= U.ALPHA_MIN end
  local boxes = {}
  local stack = {}
  for start = 0, n - 1 do
    if alpha[start] and not seen[start] then
      local x0, y0, x1, y1, cnt = w, h, -1, -1, 0
      local sp = 1
      stack[1] = start
      seen[start] = true
      while sp > 0 do
        local i = stack[sp]; sp = sp - 1
        local x, y = i % w, floor(i / w)
        cnt = cnt + 1
        if x < x0 then x0 = x end
        if x > x1 then x1 = x end
        if y < y0 then y0 = y end
        if y > y1 then y1 = y end
        if x > 0 and alpha[i - 1] and not seen[i - 1] then seen[i - 1] = true; sp = sp + 1; stack[sp] = i - 1 end
        if x < w - 1 and alpha[i + 1] and not seen[i + 1] then seen[i + 1] = true; sp = sp + 1; stack[sp] = i + 1 end
        if y > 0 and alpha[i - w] and not seen[i - w] then seen[i - w] = true; sp = sp + 1; stack[sp] = i - w end
        if y < h - 1 and alpha[i + w] and not seen[i + w] then seen[i + w] = true; sp = sp + 1; stack[sp] = i + w end
      end
      if cnt >= U.MIN_PART then
        boxes[#boxes + 1] = { x0, y0, x1, y1 }
        if #boxes > U.MAX_PARTS * 4 then return { { x = 0, y = 0, w = w, h = h } } end
      end
    end
  end
  -- merge boxes that touch (a label's letters, an icon's specks), a few passes
  local merged = true
  local guard = 0
  while merged and guard < 50 do
    merged, guard = false, guard + 1
    local out = {}
    for _, b in ipairs(boxes) do
      local hit
      for _, o in ipairs(out) do
        if b[1] <= o[3] + 1 and b[3] >= o[1] - 1 and b[2] <= o[4] + 1 and b[4] >= o[2] - 1 then hit = o; break end
      end
      if hit then
        hit[1], hit[2] = math.min(hit[1], b[1]), math.min(hit[2], b[2])
        hit[3], hit[4] = math.max(hit[3], b[3]), math.max(hit[4], b[4])
        merged = true
      else out[#out + 1] = { b[1], b[2], b[3], b[4] } end
    end
    boxes = out
  end
  if #boxes > U.MAX_PARTS then return { { x = 0, y = 0, w = w, h = h } } end
  table.sort(boxes, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
  local list = {}
  for i, b in ipairs(boxes) do list[i] = { x = b[1], y = b[2], w = b[3] - b[1] + 1, h = b[4] - b[2] + 1 } end
  return list
end

-- each piece's average colour of its solid pixels (alpha >= 128), so the
-- runtime can tell a green bar from a red one without a table: c = { r, g, b }
function U.partColours(rgba, w, parts)
  for _, p in ipairs(parts) do
    local r, g, b, n = 0, 0, 0, 0
    local step = math.max(1, floor(math.sqrt(p.w * p.h / 4096)))
    for y = p.y, p.y + p.h - 1, step do
      for x = p.x, p.x + p.w - 1, step do
        local i = (y * w + x) * 4
        local pr, pg, pb, pa = byte(rgba, i + 1, i + 4)
        if pa >= 128 then r, g, b, n = r + pr, g + pg, b + pb, n + 1 end
      end
    end
    if n > 0 then p.c = { floor(r / n), floor(g / n), floor(b / n) } end
  end
  return parts
end

-- ---- fonts ----------------------------------------------------------------------------
-- Every font block in s (common_rel): { id, cellW, cellH, count, rows, data } with
-- glyphs { [code] = { w, h, top, off } }.
function U.findFonts(s)
  local fonts = {}
  if type(s) ~= "string" then return fonts end
  local o = 0
  local last = #s - 0x20
  while o <= last do
    -- the first glyph row is the space (0x0020) and its height is the cell's
    if byte(s, o + 1) == 0 and byte(s, o + 0x19) == 0 and byte(s, o + 0x1A) == 0x20 then
      local id, cw, ch = byte(s, o + 2), byte(s, o + 3), byte(s, o + 4)
      local count = u16(s, o + 8)
      if id < 64 and cw >= 8 and cw <= 40 and ch == cw and count >= 32 and count < 4096
        and byte(s, o + 0x1C) == ch and o + 0x18 + count * 8 < #s then
        local rows = o + 0x18
        local data = rows + count * 8
        local glyphs, ok, maxEnd, prev = {}, true, 0, -1
        for i = 0, count - 1 do
          local r = rows + i * 8
          local code, gw, gh, top, off = u16(s, r), byte(s, r + 3), byte(s, r + 4), byte(s, r + 5), u16(s, r + 6)
          if code <= prev or gw > cw + 2 or gh ~= ch then ok = false; break end
          prev = code
          local e = data + off + floor((gw + 1) / 2) * gh
          if e > #s then ok = false; break end
          if e > maxEnd then maxEnd = e end
          glyphs[code] = { w = gw, h = gh, top = top, off = data + off }
        end
        -- a font whose coverage is all blank (a stub table) is skipped
        local inked = false
        if ok then
          local g = glyphs[0x41]
          if g then
            for k = 0, floor((g.w + 1) / 2) * g.h - 1 do if byte(s, g.off + k + 1) ~= 0 then inked = true; break end end
          end
        end
        if ok and inked then
          fonts[#fonts + 1] = { id = id, cellW = cw, cellH = ch, count = count, glyphs = glyphs, at = o }
          o = math.max(o, maxEnd - (maxEnd % 4) - 4) -- never backwards (fonts can share data)
        end
      end
    end
    o = o + 4
  end
  return fonts
end

-- A font's atlas: rgba (white, alpha = coverage), w, h, and the glyph boxes
-- { [code] = { x, y, w, h } } for the runtime.
function U.fontAtlas(s, font)
  local codes = {}
  for c in pairs(font.glyphs) do codes[#codes + 1] = c end
  table.sort(codes)
  local cw, ch = font.cellW, font.cellH
  local W = 512
  local perRow = floor(W / (cw + 1))
  local rowsN = math.ceil(#codes / perRow)
  local H = 1
  while H < rowsN * (ch + 1) do H = H * 2 end
  local px = {}
  local white = string.char(255, 255, 255)
  local blank = string.char(255, 255, 255, 0)
  for i = 1, W * H do px[i] = blank end
  local boxes = {}
  local alphaChar = {}
  for v = 0, 15 do alphaChar[v] = white .. string.char(v * 17) end
  for k, code in ipairs(codes) do
    local g = font.glyphs[code]
    local gx, gy = ((k - 1) % perRow) * (cw + 1), floor((k - 1) / perRow) * (ch + 1)
    local stride = floor((g.w + 1) / 2)
    for y = 0, g.h - 1 do
      for x = 0, g.w - 1 do
        local b = byte(s, g.off + y * stride + floor(x / 2) + 1)
        local v = (x % 2 == 0) and floor(b / 16) or (b % 16)
        if v > 0 then px[(gy + y) * W + gx + x + 1] = alphaChar[v] end
      end
    end
    boxes[code] = { gx, gy, g.w, g.h, g.top } -- the ink is stored from the bitmap's first row: drawn top rows down
  end
  return table.concat(px), W, H, boxes
end

-- ---- import hooks (FieldImport.collect / finish) --------------------------------------
-- one archive: its menu textures (each file id once)
function U.collect(imp, fs, archive)
  if not U.ARCHIVES[archive] then return end
  imp.ui = imp.ui or { textures = {}, done = {}, skipped = 0, bytes = 0 }
  local ui = imp.ui
  for _, e in ipairs(fs.entries) do
    if e.fileType == U.TYPE and not ui.done[e.id or e.name] then
      ui.done[e.id or e.name] = true
      local ok, s = pcall(fs.read, fs, e)
      local rgba, hd
      if ok and s then rgba, hd = U.decode(s) end
      if rgba then
        local file = U.DIR .. e.name .. ".crgb"
        local packed = TexCodec.packRgba(rgba, hd.w, hd.h, true)
        imp:_write(file, packed)
        ui.bytes = ui.bytes + #packed
        ui.textures[e.name] = { w = hd.w, h = hd.h, file = file, archive = archive, parts = U.partColours(rgba, hd.w, U.parts(rgba, hd.w, hd.h)) }
      else
        ui.skipped = ui.skipped + 1
      end
    end
  end
end

-- the fonts (common_rel) and the index
function U.finish(imp, commonRel)
  local ui = imp.ui or { textures = {}, skipped = 0, bytes = 0 }
  local fonts = {}
  for _, f in ipairs(U.findFonts(commonRel)) do
    -- round 17: the menu fonts' symbols (the P*DA star) appended to the font of the same id (Ui17Import)
    local src = commonRel
    pcall(function() src = require("src.colosseum.Ui17Import").extend(imp, f, commonRel) end)
    local rgba, W, H, boxes = U.fontAtlas(src, f)
    local file = ("%sfont%d_%d.crgb"):format(U.DIR, f.id, f.cellH)
    local packed = TexCodec.packRgba(rgba, W, H, true)
    imp:_write(file, packed)
    ui.bytes = ui.bytes + #packed
    local glyphs = {}
    for code, b in pairs(boxes) do glyphs[code] = b end
    fonts[#fonts + 1] = { id = f.id, cell = f.cellH, count = f.count, file = file, w = W, h = H, glyphs = glyphs }
  end
  local doc = { version = 1, textures = ui.textures, fonts = fonts, skipped = ui.skipped }
  imp:_write(U.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  local n = 0
  for _ in pairs(ui.textures) do n = n + 1 end
  imp.stats.uiTextures, imp.stats.uiFonts, imp.stats.uiSkipped, imp.stats.uiBytes = n, #fonts, ui.skipped, ui.bytes
  imp.ui = nil
end

return U
