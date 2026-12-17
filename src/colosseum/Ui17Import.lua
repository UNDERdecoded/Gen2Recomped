-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 17'S MENU DATA AT IMPORT (cacheVersion 16). No love.* here.
--
-- Read from the disc (FORMATS.md "Menu fonts", "The P*DA's card", "The
-- bag's tab strip"):
--   * THE MENU ARCHIVES' OWN FONTS (type 0x0C, the same layout as common_rel's
--     fonts: 0x18-byte header, 8-byte glyph rows, 4-bit coverage). They hold
--     the kanji a menu's Japanese text needs AND the symbols the Latin fonts
--     lack: pda_menu's 22 px font has the STAR of "P*DA" (U+2605), the ring
--     and the ellipsis. Their symbol glyphs (U+2000..U+2FFF) are appended to
--     every common font that lacks them (UiAssets.finish calls extend), so the
--     text draws them like any glyph.
--   * THE COUPON RANK ICON on the trainer card (window 0x97 element 0x6E1,
--     drawn by the shared callback 0x800499BC): four sprite ids (u16 x 4 in
--     the r2 small-data area at -0x7930) picked by the coupon count against
--     a table of thresholds (start.dol 0x802E61D8, its count at r13 - 0x7F30).
--   * THE BAG'S TAB TABLE (start.dol 0x80266918, read by window 0x59's
--     callbacks 0x80017790 / 0x80017990 / 0x80016348): six 0x4C-byte rows,
--     +0x00 u8 x 3 the tab's colour, +0x04 i32 the pocket (-1 = none: the tab
--     is not drawn), +0x0C u32 the tab element, +0x10 u32 the chosen-tab
--     element, +0x20 u32 the pocket name's message id.
-- Written: colosseum_ui17.lua = { coupon = { sprites = {...}, at = {...} },
-- tabs = { { rgb, pocket, el, chosen, msg } x 6 }, fontExtras = n }.

local I = {}

I.PATH = "data/generated/colosseum_ui17.lua"
I.FONT_TYPE = 0x0C
I.SYMBOLS_LO, I.SYMBOLS_HI = 0x2000, 0x2FFF
I.COUPON_SPRITES_R2, I.COUPON_N = -0x7930, 4
I.COUPON_TABLE, I.COUPON_COUNT_R13 = 0x802E61D8, -0x7F30
I.TAB_TABLE, I.TAB_ROW, I.TABS = 0x80266918, 0x4C, 6

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return nil end; return a * 256 + b end
local function u32(s, o) local a, b, c, d = byte(s, o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end
local function i32(s, o) local v = u32(s, o); if v and v >= 0x80000000 then v = v - 0x100000000 end; return v end

-- ---- menu fonts -------------------------------------------------------------------------
-- a menu font (the whole type-0x0C file): { id, cell, glyphs = {[code] = {w, h, top, off}} }
-- (off = absolute offset of the coverage in s) or nil
function I.parseFont(s)
  if type(s) ~= "string" or #s < 0x20 then return nil end
  local id, cw, ch, count = byte(s, 2), byte(s, 3), byte(s, 4), u16(s, 8)
  if not (count and cw == ch and cw >= 8 and cw <= 40 and count >= 1 and count < 4096) then return nil end
  local rows = 0x18
  local data = rows + count * 8
  if data > #s then return nil end
  local glyphs, prev = {}, -1
  for i = 0, count - 1 do
    local r = rows + i * 8
    local code, gw, gh, top, off = u16(s, r), byte(s, r + 3), byte(s, r + 4), byte(s, r + 5), u16(s, r + 6)
    if not code or code <= prev or gh ~= ch then return nil end
    prev = code
    if data + off + math.floor((gw + 1) / 2) * gh > #s then return nil end
    glyphs[code] = { w = gw, h = gh, top = top, off = data + off }
  end
  return { id = id, cell = ch, glyphs = glyphs }
end

function I.collect(imp, fs, archive)
  local UA = require("src.colosseum.UiAssets")
  if not (UA.ARCHIVES and UA.ARCHIVES[archive]) then return end
  for _, e in ipairs(fs.entries) do
    if e.fileType == I.FONT_TYPE then
      local ok, s = pcall(fs.read, fs, e)
      local f = ok and I.parseFont(s)
      if f then
        local keep, n = {}, 0
        for code, g in pairs(f.glyphs) do
          if code >= I.SYMBOLS_LO and code <= I.SYMBOLS_HI then keep[code] = g; n = n + 1 end
        end
        if n > 0 then
          imp.menuFonts17 = imp.menuFonts17 or {}
          table.insert(imp.menuFonts17, { id = f.id, cell = f.cell, glyphs = keep, raw = s, archive = archive })
        end
      end
    end
  end
end

-- the source string for UiAssets.fontAtlas: common_rel with the menu fonts' symbols
-- appended (their glyph rows added to f.glyphs, offsets moved past common_rel). A font of
-- the same id and cell is preferred; another menu font's glyph is taken otherwise, its
-- rows cut to the font's cell (the bitmaps start at the ink's top row, so only blank
-- rows go: the P*DA title is drawn in the 18 px font, the star is in pda_menu's 22 px
-- one). Returns s unchanged without extras.
function I.extend(imp, f, s)
  local list = imp and imp.menuFonts17
  if not (list and f and f.glyphs) then return s end
  local cell = f.cellH or f.cell
  local ordered = {}
  for _, m in ipairs(list) do if m.id == f.id and m.cell == cell then ordered[#ordered + 1] = m end end
  for _, m in ipairs(list) do if not (m.id == f.id and m.cell == cell) then ordered[#ordered + 1] = m end end
  local parts, base, added = { s }, #s, 0
  for _, m in ipairs(ordered) do
    local used = false
    for code, g in pairs(m.glyphs) do
      if not f.glyphs[code] and g.w <= 40 then
        f.glyphs[code] = { w = g.w, h = math.min(g.h, cell), top = math.min(g.top, cell - 1), off = base + g.off }
        -- the atlas grid's column width (UiAssets.fontAtlas; not stored in the index)
        if f.cellW and g.w > f.cellW then f.cellW = g.w end
        used = true
        added = added + 1
      end
    end
    if used then parts[#parts + 1] = m.raw; base = base + #m.raw end
  end
  if imp.stats then imp.stats.fontExtras17 = (imp.stats.fontExtras17 or 0) + added end
  return added > 0 and table.concat(parts) or s
end

-- ---- start.dol tables -------------------------------------------------------------------------
function I.build(dol)
  local doc = { version = 1, tabs = {} }
  if type(dol) ~= "string" then return doc end
  local UL = require("src.colosseum.UiLayout")
  local secs = UL.sections(dol)
  local function at(a) return UL.offsetOf(secs, a) end
  local r13 = UL.findR13 and UL.findR13(dol, secs)
  local r2 = require("src.colosseum.PkxImport").findR2(dol, secs)
  -- the coupon rank icons
  if r2 and r13 then
    local so, co = at(r2 + I.COUPON_SPRITES_R2), at(r13 + I.COUPON_COUNT_R13)
    local n = co and u32(dol, co)
    local to = at(I.COUPON_TABLE)
    if so and to and n and n >= 1 and n <= 8 then
      local c = { sprites = {}, at = {} }
      for k = 0, I.COUPON_N - 1 do c.sprites[k + 1] = u16(dol, so + k * 2) end
      for k = 0, n - 1 do c.at[k + 1] = u32(dol, to + k * 4) end
      doc.coupon = c
    end
  end
  -- the bag's tabs
  local o = at(I.TAB_TABLE)
  if o then
    for k = 0, I.TABS - 1 do
      local r = o + k * I.TAB_ROW
      local el, chosen, msg = u32(dol, r + 0x0C), u32(dol, r + 0x10), u32(dol, r + 0x20)
      if not (el and el < 0x10000 and chosen and chosen < 0x10000 and msg and msg < 0x100000) then doc.tabs = {}; break end
      doc.tabs[k + 1] = { rgb = { byte(dol, r + 1, r + 3) }, pocket = i32(dol, r + 4), el = el, chosen = chosen, msg = msg }
    end
  end
  return doc
end

function I.write(imp, dol)
  local doc = I.build(dol)
  doc.fontExtras = imp.stats and imp.stats.fontExtras17 or 0
  imp:_write(I.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.menuFonts17 = nil
  return doc
end

return I
