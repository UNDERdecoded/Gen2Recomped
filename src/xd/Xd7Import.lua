-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: ROUND 7'S LAYERS AT IMPORT (cacheVersion 9). No love.* here.
--
-- Read from the player's disc (docs/xd/FORMATS.md "Round 7"):
--   * THE HEART TABLES that start.dol's heart action 0x8013ED18 (mon, item,
--     action) reads through common_rel's slots:
--       NATURES  slot 0x804E8884 (count at - 4): 0x28-byte rows by nature;
--                +0x00..+0x04 s8 = the PAIR pick for actions 0..4
--                (0x80144390 / 0x80144374 / 0x80144358 / 0x8014433C / 0x80144320)
--       ACTIONS  slot 0x804E8894: 1-byte rows, s8 = the action's base change
--                (0x801441E4 -> 0x801441C8)
--       PAIRS    slot 0x804E887C: 2-byte rows { u8 numerator, u8 denominator }
--                (0x801442F4 -> 0x801442DC / 0x801442C4)
--   * THE REVERSE MODE CHANCES: the 25 bytes (5 x 5) 0x8013EAD4 copies to its
--     stack; their address is read from its own lis / addi (REV_LIS / REV_ADDI),
--     not stored here.
--   * THE GAME'S FONTS: start.dol's two bitmap fonts (UiAssets.findFonts: the
--     Colosseum layout), with the menu fonts' symbols appended (Ui17Import:
--     pda_menu's font holds the star of P*DA); atlases as UiAssets writes them.
--   * the field's window art: common / field_common's GTX pictures uv_common*,
--     uv_cmn*, uv_str_root*, uv_panel*, uv_icn_player*, uv_savedata* (kept as read).
-- Written: xd_r7.lua = { ui = { [name] = path }, heart = { natures = {[n] = {p0..p4}}, actions = {[a] = s8},
--   pairs = {[k] = {num, den}} }, reverse = { 25 bytes }, fonts = { UiAssets rows } }

local X = {}

X.PATH = "data/generated/xd_r7.lua"
X.FONT_DIR = "data/generated/xd_font7/"
X.SLOTS = { natures = 0x804E8884, actions = 0x804E8894, pairs = 0x804E887C }
X.ROWS = { natures = 0x28, actions = 1, pairs = 2 }
X.REV_LIS, X.REV_ADDI = 0x8013EADC, 0x8013EAE4 -- lis r4, hi / addi r4, r4, lo (0x8013EAD4's table)
X.REV_N = 25

local byte = string.byte
local function s8(v) return v >= 128 and v - 256 or v end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end

local function slot(commonRel, at)
  local Rel = require("src.colosseum.RelModule")
  local m = type(commonRel) == "string" and Rel.parse(commonRel)
  if not m then return nil end
  local off, n = Rel.table(m, Rel.prologTables(m), at)
  if not off or not n or n <= 0 or n > 4096 then return nil end
  return off, n
end

-- the three heart tables (pure on the rows)
function X.heartRows(s, offN, nN, offA, nA, offP, nP)
  local h = { natures = {}, actions = {}, pairs = {} }
  for i = 0, (nN or 0) - 1 do
    local o = offN + i * X.ROWS.natures
    if o + 5 <= #s then h.natures[i] = { s8(byte(s, o + 1)), s8(byte(s, o + 2)), s8(byte(s, o + 3)), s8(byte(s, o + 4)), s8(byte(s, o + 5)) } end
  end
  for i = 0, (nA or 0) - 1 do if offA + i < #s then h.actions[i] = s8(byte(s, offA + i + 1)) end end
  for i = 0, (nP or 0) - 1 do
    local o = offP + i * 2
    if o + 2 <= #s then h.pairs[i] = { byte(s, o + 1), byte(s, o + 2) } end
  end
  return h
end

function X.heart(commonRel)
  local oN, nN = slot(commonRel, X.SLOTS.natures)
  local oA, nA = slot(commonRel, X.SLOTS.actions)
  local oP, nP = slot(commonRel, X.SLOTS.pairs)
  if not (oN and oA and oP) then return nil end
  return X.heartRows(commonRel, oN, nN, oA, nA, oP, nP)
end

-- a DOL address -> file offset
local function dolAt(dol, addr)
  for i = 0, 17 do
    local off, a, size = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if size and size > 0 and addr >= a and addr < a + size then return off + addr - a end
  end
  return nil
end

-- the Reverse Mode chances: the address from the code's own lis / addi (pure)
function X.reverse(dol)
  if type(dol) ~= "string" then return nil end
  local oL, oA = dolAt(dol, X.REV_LIS), dolAt(dol, X.REV_ADDI)
  local wl, wa = oL and u32(dol, oL), oA and u32(dol, oA)
  if not (wl and wa) or math.floor(wl / 0x10000) ~= 0x3C80 or math.floor(wa / 0x10000) ~= 0x3884 then return nil end
  local lo = wa % 0x10000
  if lo >= 0x8000 then lo = lo - 0x10000 end
  local addr = (wl % 0x10000) * 0x10000 + lo
  local o = dolAt(dol, addr)
  if not o or o + X.REV_N > #dol then return nil end
  local t = {}
  for i = 1, X.REV_N do t[i] = byte(dol, o + i) end
  return t
end

-- the chance (pure): the heart level row (0..4, clamped) x the Shadow row's column (0..4)
function X.reverseChance(t, level, column)
  if type(t) ~= "table" then return 0 end
  local r = math.min(4, math.max(0, level or 0))
  local c = math.min(4, math.max(0, column or 0))
  return t[r * 5 + c + 1] or 0
end

-- xdnat11 (NEXT CACHE candidate, switch XDNAT11F3 / X.MORE_FONTS, default OFF until the re-import round): start.dol
-- also holds the fonts 3 (cell 18, at 0x355630 in the USA dol), 2 and 4 (cell 13): the same 0x18-byte header and 8-byte
-- rows, but their first row is '!' (0x21; no space row), so UiAssets.findFonts' "space first" shape skips them. The
-- money window (0xD8 / 0x102, message 0x434E = 0xFFFF 07 03 ..) prints in font 3 - a thinner, narrower digit face
-- ("21,964" 56 px of glyph widths vs font 0's 65; ink 3 px higher). Only ids not found by findFonts, first block of each
-- id (a later id-3 block at 0x3AEA94 is the Japanese table: codes 0x20, 0x3001, 0x4E00..). XD only (UiAssets untouched).
X.MORE_FONTS = not (os.getenv and os.getenv("XDNAT11F3") == "0") -- xdnat11; xdre40: ON in XD cache v40 (was == "1", default off); XDNAT11F3=0 = off
X.MORE_IDS = { [2] = true, [3] = true, [4] = true } -- xdnat11
function X.moreFonts(dol, have) -- xdnat11: (pure) { id, cellW, cellH, count, glyphs = { [code] = { w, h, top, off } }, at }
  local out = {}
  if type(dol) ~= "string" then return out end
  have = have or {}
  local function u16(o) local a, b = byte(dol, o + 1, o + 2); return a * 256 + b end
  for o = 0, #dol - 0x40, 4 do
    if byte(dol, o + 1) == 0 then
      local id, cw, ch = byte(dol, o + 2), byte(dol, o + 3), byte(dol, o + 4)
      local count = u16(o + 8)
      if X.MORE_IDS[id] and not have[id] and cw == ch and cw >= 8 and cw <= 40 and count >= 32 and count < 4096
        and o + 0x18 + count * 8 < #dol then
        local rows = o + 0x18
        local data = rows + count * 8
        local glyphs, ok, prev = {}, true, -1
        for i = 0, count - 1 do
          local r = rows + i * 8
          local code, gw, gh, top, off = u16(r), byte(dol, r + 3), byte(dol, r + 4), byte(dol, r + 5), u16(r + 6)
          if code <= prev or gw > cw + 2 or gh ~= ch or data + off + math.floor((gw + 1) / 2) * gh > #dol then ok = false; break end
          prev = code
          glyphs[code] = { w = gw, h = gh, top = top, off = data + off }
        end
        if ok and glyphs[0x41] and glyphs[0x30] then -- the English face: has 'A' and '0'
          out[#out + 1] = { id = id, cellW = cw, cellH = ch, count = count, glyphs = glyphs, at = o }
          have[id] = true
        end
      end
    end
  end
  return out
end

-- the fonts: start.dol's, with the menu fonts' symbols (UiAssets / Ui17Import)
function X.fonts(imp, dol)
  local U = require("src.colosseum.UiAssets")
  local TexCodec = require("src.colosseum.TexCodec")
  local out = {}
  local found = U.findFonts(dol) -- xdnat11
  if X.MORE_FONTS then -- xdnat11: + fonts 2 / 3 / 4 (see X.moreFonts)
    local have = {}; for _, f in ipairs(found) do have[f.id] = true end
    for _, f in ipairs(X.moreFonts(dol, have)) do found[#found + 1] = f end
  end
  for _, f in ipairs(found) do -- xdnat11: was U.findFonts(dol)
    local src = dol
    pcall(function() src = require("src.colosseum.Ui17Import").extend(imp, f, dol) end)
    local rgba, W, H, boxes = U.fontAtlas(src, f)
    local file = ("%sfont%d_%d.crgb"):format(X.FONT_DIR, f.id, f.cellH)
    imp:_write(file, TexCodec.packRgba(rgba, W, H, true))
    local glyphs = {}
    for code, b in pairs(boxes) do glyphs[code] = b end
    out[#out + 1] = { id = f.id, cell = f.cellH, count = f.count, file = file, w = W, h = H, glyphs = glyphs }
  end
  return out
end

-- per archive: the menu archives' fonts (their symbols: the P*DA star)
X.FONT_ARCHIVES = { pda_menu = true, name_entry_menu = true, title = true, fight_common = true }
X.UI_DIR = "data/generated/xd_ui7/"
X.UI_ARCHIVES = { common = true, field_common = true }
X.UI_PREFIX = { "uv_common", "uv_cmn", "uv_str_root", "uv_panel", "uv_icn_player", "uv_savedata" }
function X.collect(imp, fs, archive)
  if X.UI_ARCHIVES[archive] then -- the field's own window art (the talk box, the menus' pieces): kept as read
    imp.ui7 = imp.ui7 or {}
    for _, e in ipairs(fs.entries) do
      local nm = e.name or ""
      local want = false
      for _, pfx in ipairs(X.UI_PREFIX) do if nm:sub(1, #pfx) == pfx then want = true end end
      if e.fileType == 0x12 and want and not imp.ui7[nm] then
        local ok, b = pcall(fs.read, fs, e)
        if ok and type(b) == "string" then
          local rel = X.UI_DIR .. nm:gsub("[^%w_%-]", "_") .. ".gtx"
          imp:_write(rel, b)
          imp.ui7[nm] = rel
        end
      end
    end
  end
  if not X.FONT_ARCHIVES[archive] then return end
  local I = require("src.colosseum.Ui17Import")
  for _, e in ipairs(fs.entries) do
    if e.fileType == I.FONT_TYPE then
      local ok, s = pcall(fs.read, fs, e)
      local f = ok and I.parseFont(s)
      if f then
        local keep, n = {}, 0
        for code, g in pairs(f.glyphs) do if code >= I.SYMBOLS_LO and code <= I.SYMBOLS_HI then keep[code] = g; n = n + 1 end end
        if n > 0 then
          imp.menuFonts17 = imp.menuFonts17 or {}
          table.insert(imp.menuFonts17, { id = f.id, cell = f.cell, glyphs = keep, raw = s, archive = archive })
        end
      end
    end
  end
end

function X.finish(imp, commonRel, dol)
  local doc = { heart = X.heart(commonRel), reverse = X.reverse(dol), ui = imp.ui7 or {} }
  imp.ui7 = nil
  local okF, fonts = pcall(X.fonts, imp, dol)
  doc.fonts = okF and fonts or {}
  if not okF then imp.log[#imp.log + 1] = "round 7 fonts: " .. tostring(fonts) end
  imp.menuFonts17 = nil
  imp:_write(X.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  return doc
end

function X.load(cache)
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

return X
