-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GAME'S SPRITE TABLE (round 10, cacheVersion 9): the menu pieces'
-- real rectangles, read from the main executable at import.
--
-- No love.* here. The menu code does not cut its atlases by hand: start.dol
-- holds one table of 24-byte SPRITE rows (FORMATS.md "Sprites"):
--   +0x00 u32 the texture: file id << 16 | 0x12 << 8 | 0 (the fsys entry
--         id of a type-0x12 menu texture; 0 = a sprite with no picture)
--   +0x04 u16 the SPRITE ID (unique; what the menu code passes around)
--   +0x06 u16 0
--   +0x08 u32 flags (high byte 0x90 on most rows, 0xA0 / 0x80 / 0x10 on
--         some, the next byte set on a few: **unknown**; low half 0)
--   +0x0C u16 0, u16 an alpha / mode byte (0xFF, 0x80 or 0)
--   +0x10 u16 x, u16 y, u16 w, u16 h: the piece on its atlas (pixels)
-- About a thousand rows on the USA disc, ~100 textures. Found by shape:
-- the longest run of 24-byte rows whose texture words carry type 0x12.
--
-- Written to data/generated/colosseum_sprites.lua:
--   { [sprite id] = { t = texture name, x, y, w, h, f = flags >> 24, a = alpha } }
-- (only rows whose texture the disc names; the names come from the
-- archives' entries at import). The runtime (field/FieldSprites) snaps
-- round 9's found pieces to these rectangles.

local S = {}

S.PATH = "data/generated/colosseum_sprites.lua"
S.ROW = 24
S.TEX_TYPE = 0x12
S.GAP = 2

local function u32(s, o)
  local a, b, c, d = s:byte(o + 1, o + 4)
  if not d then return nil end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return b and a * 256 + b or nil end

-- a sprite row at offset o, or nil
function S.row(s, o)
  local tex, sid, z, flags = u32(s, o), u16(s, o + 4), u16(s, o + 6), u32(s, o + 8)
  if not (tex and flags) then return nil end
  if z ~= 0 or flags % 0x10000 ~= 0 then return nil end
  local hi = math.floor(flags / 0x1000000)
  local ty, lo = math.floor(tex / 256) % 256, tex % 256
  -- (texture words below 0x20000: pictures made at run time)
  if tex ~= 0 and not (ty == S.TEX_TYPE and lo == 0) and tex >= 0x20000 then return nil end
  return { tex = tex, file = tex >= 0x10000 and math.floor(tex / 65536) or nil, id = sid, f = hi,
    a = u16(s, o + 14), x = u16(s, o + 16), y = u16(s, o + 18), w = u16(s, o + 20), h = u16(s, o + 22) }
end

-- the table: the longest run of rows (one every 24 bytes) holding at least
-- `min` textured rows. Returns { rows = {...}, at = offset } or nil
function S.find(s, min)
  if type(s) ~= "string" then return nil end
  min = min or 32
  local best
  local o, n = 0, #s - S.ROW
  local byte = string.byte
  while o <= n do
    -- (quick test first: a texture word's type byte and low byte)
    local r = byte(s, o + 3) == S.TEX_TYPE and byte(s, o + 4) == 0 and S.row(s, o) or nil
    if r and r.file then
      -- walk this run forwards (rows with no picture allowed inside it;
      -- up to S.GAP rows that do not read as sprites)
      local rows, p, tex, miss = {}, o, 0, 0
      while p <= n do
        local q = S.row(s, p)
        if q then
          q.o = p -- front: the row's offset (its texture is the NEXT row's +0x00 word, S.texAfter)
          rows[#rows + 1] = q
          miss = 0
          if q.file then tex = tex + 1 end
        else
          miss = miss + 1
          if miss > S.GAP then break end
        end
        p = p + S.ROW
      end
      if tex >= min and (not best or tex > best.tex) then best = { rows = rows, at = o, tex = tex } end
      o = p
    else
      o = o + 4
    end
  end
  return best
end

-- front round 2: a row's texture word is the one AFTER its rectangle (+0x14 when the row is taken to start
-- at the sprite id), i.e. the next 24-byte row's +0x00 word - the rows above pair every sprite with the
-- previous row's texture. Checked on the USA DOL against every menu texture's size: with the next word 955
-- rectangles fit their texture (7 do not), with the row's own word 881 (74 do not); the title's "vs"
-- pictures, menu001's purple / grey face frames and HP bars only match this way. Sets r.tex / r.file.
function S.texAfter(dol, r)
  if not (r and r.o) then return r end
  local tex = u32(dol, r.o + S.ROW) or 0
  local ty, lo = math.floor(tex / 256) % 256, tex % 256
  r.tex = tex
  r.file = (tex >= 0x20000 and ty == S.TEX_TYPE and lo == 0) and math.floor(tex / 65536) or nil
  return r
end

-- import: note every menu texture's file id -> name (all archives)
function S.collect(imp, fs, archive)
  imp.spriteNames = imp.spriteNames or {}
  for _, e in ipairs(fs.entries) do
    if e.fileType == S.TEX_TYPE and e.id and e.name and not imp.spriteNames[e.id] then imp.spriteNames[e.id] = e.name end
  end
end

function S.finish(imp, dol)
  local names = imp.spriteNames or {}
  imp.spriteNames = nil
  local t = S.find(dol)
  if not t then return false end
  local out, n, named = {}, 0, 0
  for _, r in ipairs(t.rows) do
    S.texAfter(dol, r) -- front
    if r.file and r.w > 0 and r.h > 0 and not out[r.id] then
      local name = names[r.file]
      n = n + 1
      if name then
        named = named + 1
        out[r.id] = { t = name, x = r.x, y = r.y, w = r.w, h = r.h, f = r.f, a = r.a }
      end
    end
  end
  imp:_write(S.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(out) .. "\n")
  imp.stats.sprites, imp.stats.spritesNamed = n, named
  return true
end

return S
